import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ironyx/core/diagnostics/error_log.dart';
import 'package:ironyx/features/settings/presentation/widgets/about_section.dart';
import 'package:ironyx/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Settings, About, "Copy diagnostics": the recent errors go to the
/// clipboard, with the app version, and the user is told what to do next.
void main() {
  testWidgets('copies the report and says what to do with it',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final ErrorLog log = ErrorLog(await SharedPreferences.getInstance())
      ..record(StateError('a save failed'), null, context: 'WorkoutDao.save');
    ErrorLog.instance = log;
    addTearDown(() => ErrorLog.instance = null);

    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (MethodCall call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map<Object?, Object?>)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SingleChildScrollView(child: AboutSection())),
      ),
    );
    await tester.tap(find.text('Copy diagnostics'));
    await tester.pump();

    expect(copied, startsWith('Liftanium '));
    expect(copied, contains('Language: en'));
    expect(copied, contains('[WorkoutDao.save] StateError'));
    expect(copied, contains('a save failed'));
    expect(
        find.text('Copied. Paste it into your email to us.'), findsOneWidget);
  });
}
