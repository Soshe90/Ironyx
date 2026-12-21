import 'dart:async';
import 'dart:convert';
import 'dart:io' show gzip;
import 'dart:typed_data' show BytesBuilder;

import 'package:flutter/foundation.dart' show compute, visibleForTesting;
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/server_status.dart';
import '../domain/cloud_backup_service.dart';

/// Compresses and encodes [payload] for upload, refusing a result larger
/// than [kMaxBackupPayloadBytes] (the server would reject it anyway).
///
/// Run via [compute] rather than called directly — gzipping a
/// multi-hundred-KB JSON payload on every backup is real, non-yielding CPU
/// work. `compute`, not `Isolate.run`: browsers have no real isolate
/// primitive to spawn, so `compute` is Flutter's own cross-platform-safe
/// wrapper for exactly this — a true background isolate on native
/// platforms, running inline in place on web rather than failing there.
@visibleForTesting
String encodeBackupPayload(String payload) {
  final String encoded = base64Encode(gzip.encode(utf8.encode(payload)));
  if (encoded.length > kMaxBackupPayloadBytes) {
    throw CloudBackupFailure(
      CloudBackupFailureKind.tooLarge,
      detail: '${encoded.length} bytes',
    );
  }
  return encoded;
}

/// Reverses [encodeBackupPayload]. Throws [CloudBackupFailure] with
/// [CloudBackupFailureKind.corrupt] for anything that is not a valid,
/// in-bounds payload.
///
/// The downloaded row is treated as untrusted input. Both sizes are bounded:
/// the encoded length before any work is done, and the decompressed length
/// *while* decompressing, so a small payload that inflates to gigabytes is
/// stopped after at most one extra chunk instead of after exhausting memory.
@visibleForTesting
String decodeBackupPayload(String encoded) {
  if (encoded.length > kMaxBackupPayloadBytes) {
    throw CloudBackupFailure(
      CloudBackupFailureKind.corrupt,
      detail: 'encoded payload is ${encoded.length} bytes',
    );
  }
  try {
    final BytesBuilder output = BytesBuilder(copy: false);
    final ByteConversionSink sink = gzip.decoder.startChunkedConversion(
      _CappedByteSink(output, kMaxBackupDecodedBytes),
    );
    sink
      ..add(base64Decode(encoded))
      ..close();
    return utf8.decode(output.takeBytes());
  } on Object catch (error) {
    throw CloudBackupFailure(
      CloudBackupFailureKind.corrupt,
      detail: '$error',
    );
  }
}

/// Collects decompressed chunks, throwing as soon as their total passes
/// [_limit].
class _CappedByteSink implements Sink<List<int>> {
  _CappedByteSink(this._output, this._limit);

  final BytesBuilder _output;
  final int _limit;

  @override
  void add(List<int> chunk) {
    if (_output.length + chunk.length > _limit) {
      throw StateError('backup decompresses past $_limit bytes');
    }
    _output.add(chunk);
  }

  @override
  void close() {}
}

/// Supabase-backed implementation of [CloudBackupService].
///
/// The second file permitted to reference `supabase_flutter` (ADR-8's
/// binding rule names both). Its job is the same as
/// `SupabaseAuthService`'s: translate the SDK's surface into the app's own
/// types so nothing downstream knows which backend is behind the seam.
///
/// One row per user in `public.backups`, guarded by row-level security so a
/// user can only ever read or write their own. See
/// `docs/cloud_backup_setup.sql`.
class SupabaseCloudBackupService implements CloudBackupService {
  SupabaseCloudBackupService(this._client);

  final sb.SupabaseClient _client;

  static const String _table = 'backups';
  static const Duration _operationTimeout = Duration(seconds: 45);

  static const String _columns =
      'updated_at, size_bytes, app_version, db_schema_version';

  /// With the previous backup's details. Its columns come from the trigger
  /// added to `docs/cloud_backup_setup.sql` on 2026-12-21.
  static const String _columnsWithPrevious = '$_columns, previous_updated_at, '
      'previous_size_bytes, previous_app_version, previous_db_schema_version';

  /// "Undefined column": the server has not been given the previous-backup
  /// columns yet. Everything else works as before, without a previous one.
  static bool _lacksPreviousColumns(sb.PostgrestException error) =>
      <String?>{'42703', 'PGRST204'}.contains(databaseCode(error));

  /// [query] with the previous backup's columns, or without them when the
  /// server does not have them yet.
  Future<T> _withPrevious<T>(Future<T> Function(String columns) query) async {
    try {
      return await query(_columnsWithPrevious);
    } on sb.PostgrestException catch (error) {
      if (!_lacksPreviousColumns(error)) rethrow;
      return query(_columns);
    }
  }

  @override
  bool get isAvailable => true;

  String get _userId {
    final String? id = _client.auth.currentUser?.id;
    if (id == null) {
      throw const CloudBackupFailure(CloudBackupFailureKind.notSignedIn);
    }
    return id;
  }

  @override
  Future<CloudBackupInfo?> head() => _guard(() async {
        final String userId = _userId;
        final Map<String, dynamic>? row = await _withPrevious(
          (String columns) => _client
              .from(_table)
              .select(columns)
              .eq('user_id', userId)
              .maybeSingle()
              .timeout(_operationTimeout),
        );
        return row == null ? null : _toInfo(row);
      });

  @override
  Future<CloudBackupInfo> upload({
    required String forUserId,
    required String payload,
    required String appVersion,
    required int dbSchemaVersion,
  }) =>
      _guard(() async {
        // Compressed before it leaves the device. A year of hard training
        // exports to ~1.4MB of JSON but gzips to ~40KB, because the
        // envelope repeats the same keys on every one of several thousand
        // rows. That is the difference between a backup a tester will run
        // on mobile data and one they won't.
        final String encoded = await compute(encodeBackupPayload, payload);
        // Checked after the compression, the last await before the request.
        // The row is written under [forUserId], never the live session's id:
        // if the session changes after this check, row-level security
        // refuses the write rather than it landing in the new account's slot.
        ensureSameAccount(
          currentUserId: _client.auth.currentUser?.id,
          expectedUserId: forUserId,
        );
        final Map<String, dynamic> written = <String, dynamic>{
          'user_id': forUserId,
          'payload': encoded,
          'size_bytes': encoded.length,
          'app_version': appVersion,
          'db_schema_version': dbSchemaVersion,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        };
        // The write and the read-back are one request, so a server without
        // the previous columns refuses the read-back before writing: the
        // retry without them is a first write, not a second.
        final Map<String, dynamic> row = await _withPrevious(
          (String columns) => _client
              .from(_table)
              .upsert(written)
              .select(columns)
              .single()
              .timeout(_operationTimeout),
        );
        return _toInfo(row);
      });

  @override
  Future<String> download({
    required String forUserId,
    bool previous = false,
  }) =>
      _guard(() async {
        ensureSameAccount(
          currentUserId: _client.auth.currentUser?.id,
          expectedUserId: forUserId,
        );
        final String column = previous ? 'previous_payload' : 'payload';
        final Map<String, dynamic>? row = await _client
            .from(_table)
            .select(column)
            .eq('user_id', forUserId)
            .maybeSingle()
            .timeout(_operationTimeout);
        if (row == null) {
          throw const CloudBackupFailure(CloudBackupFailureKind.noBackupYet);
        }
        final String? encoded = row[column] as String?;
        if (encoded == null || encoded.isEmpty) {
          throw const CloudBackupFailure(CloudBackupFailureKind.noBackupYet);
        }
        // Off the UI isolate for the same reason the upload's encode is.
        return compute(decodeBackupPayload, encoded);
      });

  CloudBackupInfo _toInfo(Map<String, dynamic> row) {
    final String? previousAt = row['previous_updated_at'] as String?;
    return CloudBackupInfo(
      updatedAt: DateTime.parse(row['updated_at'] as String).toLocal(),
      sizeBytes: (row['size_bytes'] as num?)?.toInt() ?? 0,
      appVersion: row['app_version'] as String? ?? 'unknown',
      dbSchemaVersion: (row['db_schema_version'] as num?)?.toInt() ?? 0,
      previous: previousAt == null
          ? null
          : CloudBackupInfo(
              updatedAt: DateTime.parse(previousAt).toLocal(),
              sizeBytes: (row['previous_size_bytes'] as num?)?.toInt() ?? 0,
              appVersion: row['previous_app_version'] as String? ?? 'unknown',
              dbSchemaVersion:
                  (row['previous_db_schema_version'] as num?)?.toInt() ?? 0,
            ),
    );
  }

  /// Translates every vendor and transport error into [CloudBackupFailure].
  /// An unmapped exception reaching the UI is a bug, same rule as ADR-8
  /// already applies to auth.
  Future<T> _guard<T>(Future<T> Function() body) async {
    try {
      return await body();
    } on CloudBackupFailure {
      rethrow;
    } on sb.PostgrestException catch (error) {
      throw CloudBackupFailure(_kindOf(error), detail: error.message);
    } on sb.AuthException catch (error) {
      throw CloudBackupFailure(authFailureKind(error), detail: error.message);
    } on TimeoutException catch (error) {
      throw CloudBackupFailure(
        CloudBackupFailureKind.offline,
        detail: '$error',
      );
    } on Object catch (error) {
      // Socket and DNS failures arrive as plain exceptions through the
      // Postgrest HTTP client rather than as a typed error.
      final String text = error.toString().toLowerCase();
      final bool looksOffline = text.contains('socket') ||
          text.contains('failed host lookup') ||
          text.contains('connection') ||
          text.contains('network');
      throw CloudBackupFailure(
        looksOffline
            ? CloudBackupFailureKind.offline
            : CloudBackupFailureKind.unknown,
        detail: '$error',
      );
    }
  }

  /// `42P01` is "relation does not exist" and `42501` is "insufficient
  /// privilege"; PostgREST also reports an RLS refusal as `PGRST301`. All
  /// three mean the same thing in practice here — the one-time setup SQL
  /// has not been run — so they get a message that says so instead of
  /// "something went wrong". `23514` is a check-constraint violation, and the
  /// only check on `backups` is the payload size limit.
  /// Why the client could not get a valid access token for the request.
  ///
  /// The SDK refreshes an expired token first and aborts the request when
  /// that fails. A refresh that failed because the server was down, or the
  /// phone offline, leaves the user signed in; "Sign in first" was shown for
  /// both, and signing in would have failed the same way.
  @visibleForTesting
  static CloudBackupFailureKind authFailureKind(sb.AuthException error) {
    if (error is! sb.AuthRetryableFetchException) {
      return CloudBackupFailureKind.notSignedIn;
    }
    return isServerFault(error.statusCode)
        ? CloudBackupFailureKind.serverUnavailable
        : CloudBackupFailureKind.offline;
  }

  /// The database's own error code. Under `.maybeSingle()` the client
  /// rebuilds every error other than "no rows" from scratch: its code is
  /// then the HTTP status ("400") and the database's code survives only in
  /// the message, which is the response body. So `head()` and `download()`
  /// read a refused or missing table as "unknown" (found 2026-12-21 by
  /// supabase_cloud_backup_service_test). The body is read back here.
  @visibleForTesting
  static String? databaseCode(sb.PostgrestException error) {
    final String? code = error.code;
    if (code != null && int.tryParse(code) == null) return code;
    try {
      final Object? body = jsonDecode(error.message);
      if (body is Map<String, dynamic> && body['code'] is String) {
        return body['code'] as String;
      }
    } on FormatException {
      // Not a JSON body: the status is all there is.
    }
    return code;
  }

  CloudBackupFailureKind _kindOf(sb.PostgrestException error) {
    return switch (databaseCode(error)) {
      '23514' => CloudBackupFailureKind.tooLarge,
      '42P01' ||
      '42501' ||
      'PGRST301' ||
      'PGRST205' =>
        CloudBackupFailureKind.notProvisioned,
      'PGRST116' => CloudBackupFailureKind.noBackupYet,
      final String? code when isServerFault(code) =>
        CloudBackupFailureKind.serverUnavailable,
      _ => CloudBackupFailureKind.unknown,
    };
  }
}
