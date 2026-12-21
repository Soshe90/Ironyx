import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ironyx/features/backup/data/supabase_cloud_backup_service.dart';
import 'package:ironyx/features/backup/domain/cloud_backup_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

/// What the backup service makes of a server that cannot answer.
void main() {
  CloudBackupFailureKind kindOf(sb.AuthException error) =>
      SupabaseCloudBackupService.authFailureKind(error);

  test('a token refresh the server failed is not "signed out"', () {
    // Seen on a phone, 2026-12-17: error 526 for four minutes, and a user
    // who was signed in all along.
    expect(
      kindOf(sb.AuthRetryableFetchException(statusCode: '526')),
      CloudBackupFailureKind.serverUnavailable,
    );
    // No status: the request never got there.
    expect(
      kindOf(sb.AuthRetryableFetchException(message: 'Failed host lookup')),
      CloudBackupFailureKind.offline,
    );
    // A session that is really gone still asks for a sign-in.
    expect(
      kindOf(const sb.AuthApiException(
        'Invalid Refresh Token',
        statusCode: '400',
        code: 'refresh_token_not_found',
      )),
      CloudBackupFailureKind.notSignedIn,
    );
  });

  test('a 5xx from the database is a server fault, not "unknown"', () async {
    final HttpServer server =
        await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((HttpRequest request) async {
      await request.drain<void>();
      // Plain text, as the proxy in front of the server answers.
      request.response
        ..statusCode = 526
        ..write('error code: 526');
      await request.response.close();
    });
    final sb.SupabaseClient client = sb.SupabaseClient(
      'http://${server.address.host}:${server.port}',
      'anon-key',
      authOptions: const sb.AuthClientOptions(autoRefreshToken: false),
    );
    addTearDown(client.dispose);
    await client.auth.recoverSession(_session);

    await expectLater(
      SupabaseCloudBackupService(client).head(),
      throwsA(
        isA<CloudBackupFailure>().having(
          (CloudBackupFailure f) => f.kind,
          'kind',
          CloudBackupFailureKind.serverUnavailable,
        ),
      ),
    );
  });

  test('a refusal read through maybeSingle keeps its database code', () async {
    // The client rebuilds such errors with the HTTP status as their code;
    // the status line read "unknown" where it should say the setup SQL has
    // not been run (found 2026-12-21).
    final HttpServer server =
        await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((HttpRequest request) async {
      await request.drain<void>();
      request.response
        ..statusCode = 401
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(<String, Object?>{
          'code': '42501',
          'message': 'permission denied for table backups',
        }));
      await request.response.close();
    });
    final sb.SupabaseClient client = sb.SupabaseClient(
      'http://${server.address.host}:${server.port}',
      'anon-key',
      authOptions: const sb.AuthClientOptions(autoRefreshToken: false),
    );
    addTearDown(client.dispose);
    await client.auth.recoverSession(_session);

    await expectLater(
      SupabaseCloudBackupService(client).head(),
      throwsA(
        isA<CloudBackupFailure>().having(
          (CloudBackupFailure f) => f.kind,
          'kind',
          CloudBackupFailureKind.notProvisioned,
        ),
      ),
    );
    expect(
      SupabaseCloudBackupService.databaseCode(
        const sb.PostgrestException(message: 'plain text', code: '503'),
      ),
      '503',
    );
  });

  group('the previous backup', () {
    /// A PostgREST stand-in holding one row. [oldServer] has no previous
    /// columns and answers a select that names one as PostgREST does.
    Future<(SupabaseCloudBackupService, List<String>)> serve(
      Map<String, Object?> row, {
      bool oldServer = false,
    }) async {
      final List<String> selects = <String>[];
      final HttpServer server =
          await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((HttpRequest request) async {
        await request.drain<void>();
        final String select = request.uri.queryParameters['select'] ?? '';
        selects.add(select);
        request.response.headers.contentType = ContentType.json;
        if (oldServer && select.contains('previous_')) {
          request.response
            ..statusCode = 400
            ..write(jsonEncode(<String, Object?>{
              'code': '42703',
              'message': 'column backups.previous_updated_at does not exist',
            }));
        } else {
          final List<String> wanted =
              select.split(',').map((String c) => c.trim()).toList();
          request.response.write(jsonEncode(<String, Object?>{
            for (final String c in wanted) c: row[c],
          }));
        }
        await request.response.close();
      });
      final sb.SupabaseClient client = sb.SupabaseClient(
        'http://${server.address.host}:${server.port}',
        'anon-key',
        authOptions: const sb.AuthClientOptions(autoRefreshToken: false),
      );
      addTearDown(client.dispose);
      await client.auth.recoverSession(_session);
      return (SupabaseCloudBackupService(client), selects);
    }

    final Map<String, Object?> row = <String, Object?>{
      'updated_at': '2026-12-21T09:00:00Z',
      'size_bytes': 2048,
      'app_version': '1.0.13',
      'db_schema_version': 13,
      'previous_updated_at': '2026-12-14T09:00:00Z',
      'previous_size_bytes': 1900,
      'previous_app_version': '1.0.12',
      'previous_db_schema_version': 13,
      'payload': encodeBackupPayload('{"latest": true}'),
      'previous_payload': encodeBackupPayload('{"latest": false}'),
    };

    test('its details come with the latest one', () async {
      final (SupabaseCloudBackupService service, _) = await serve(row);
      final CloudBackupInfo info = (await service.head())!;
      expect(info.appVersion, '1.0.13');
      expect(info.previous!.updatedAt.toUtc(), DateTime.utc(2026, 12, 14, 9));
      expect(info.previous!.appVersion, '1.0.12');
      expect(info.previous!.previous, isNull);
    });

    test('a server without its columns still answers, with none', () async {
      final (SupabaseCloudBackupService service, List<String> selects) =
          await serve(row, oldServer: true);
      final CloudBackupInfo info = (await service.head())!;
      expect(info.appVersion, '1.0.13');
      expect(info.previous, isNull);
      expect(selects, hasLength(2), reason: 'asked once with, once without');
    });

    test('it downloads on its own', () async {
      final (SupabaseCloudBackupService service, _) = await serve(row);
      expect(await service.download(forUserId: 'user-1'), '{"latest": true}');
      expect(
        await service.download(forUserId: 'user-1', previous: true),
        '{"latest": false}',
      );
    });

    test('none kept yet is "no backup", not a crash', () async {
      final (SupabaseCloudBackupService service, _) = await serve(
        <String, Object?>{...row, 'previous_payload': null},
      );
      await expectLater(
        service.download(forUserId: 'user-1', previous: true),
        throwsA(
          isA<CloudBackupFailure>().having(
            (CloudBackupFailure f) => f.kind,
            'kind',
            CloudBackupFailureKind.noBackupYet,
          ),
        ),
      );
    });
  });
}

/// A signed-in session whose token is valid until 2100.
const String _session = '{"access_token":"eyJhbGciOiJIUzI1NiJ9.'
    'eyJzdWIiOiJ1c2VyLTEiLCJleHAiOjQxMDI0NDQ4MDB9.signature",'
    '"token_type":"bearer","expires_in":3600,"expires_at":4102444800,'
    '"refresh_token":"refresh","user":{"id":"user-1","aud":"authenticated",'
    '"email":"tester@example.com","app_metadata":{},"user_metadata":{},'
    '"created_at":"2026-09-01T00:00:00Z"}}';
