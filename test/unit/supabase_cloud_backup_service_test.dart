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
}

/// A signed-in session whose token is valid until 2100.
const String _session = '{"access_token":"eyJhbGciOiJIUzI1NiJ9.'
    'eyJzdWIiOiJ1c2VyLTEiLCJleHAiOjQxMDI0NDQ4MDB9.signature",'
    '"token_type":"bearer","expires_in":3600,"expires_at":4102444800,'
    '"refresh_token":"refresh","user":{"id":"user-1","aud":"authenticated",'
    '"email":"tester@example.com","app_metadata":{},"user_metadata":{},'
    '"created_at":"2026-09-01T00:00:00Z"}}';
