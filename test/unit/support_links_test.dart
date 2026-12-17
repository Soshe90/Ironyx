import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ironyx/core/config/support_links.dart';
import 'package:ironyx/core/server_status.dart';

void main() {
  test('the app and the published policy agree on its address and contact', () {
    final String policy = File('docs/PRIVACY_POLICY.md').readAsStringSync();
    final String path =
        RegExp(r'permalink: (\S+)').firstMatch(policy)!.group(1)!;

    expect(SupportLinks.privacyPolicy.scheme, 'https');
    expect(SupportLinks.privacyPolicy.path, endsWith(path));
    expect(policy, contains(SupportLinks.email));
  });

  test('a support mail names the version, with spaces as %20', () {
    expect(
      SupportLinks.mailto(appVersion: '1.2.3').toString(),
      'mailto:${SupportLinks.email}?subject=Liftanium%201.2.3',
    );
  });

  test('the version being built has a changelog entry', () {
    final Match version = RegExp(r'^version: (\S+)\+(\d+)', multiLine: true)
        .firstMatch(File('pubspec.yaml').readAsStringSync())!;

    expect(
      File('CHANGELOG.md').readAsStringSync(),
      contains('## ${version.group(1)} (${version.group(2)})'),
    );
  });

  test('only an HTTP 5xx is a server fault', () {
    for (final String status in <String>['500', '526', '599']) {
      expect(isServerFault(status), isTrue, reason: status);
    }
    // The last three are database codes, which are longer numbers or text.
    for (final String? status in <String?>[
      null,
      '',
      '404',
      '600',
      '42501',
      '23514',
      'PGRST116',
    ]) {
      expect(isServerFault(status), isFalse, reason: '$status');
    }
  });
}
