import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ironyx/core/services/notification_service.dart';
import 'package:ironyx/l10n/app_localizations.dart';

/// The Android notification channels, as the plugin is asked for them.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const MethodChannel channel =
      MethodChannel('dexterous.com/flutter/local_notifications');
  late List<MethodCall> calls;

  setUp(() {
    calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
      calls.add(call);
      return switch (call.method) {
        'initialize' || 'canScheduleExactNotifications' => true,
        _ => null,
      };
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  Future<void> schedule(PlatformNotificationService service) =>
      service.scheduleCompletion(
        at: DateTime.now().add(const Duration(minutes: 1)),
        title: 'title',
        body: 'body',
      );

  Map<Object?, Object?> argumentsOf(String method) =>
      calls.singleWhere((c) => c.method == method).arguments
          as Map<Object?, Object?>;

  test('are named in the app language, before the alert is scheduled',
      () async {
    final AppLocalizations ar = lookupAppLocalizations(const Locale('ar'));
    await schedule(
      PlatformNotificationService(localizations: () async => ar),
    );

    final Map<Object?, Object?> created =
        argumentsOf('createNotificationChannel');
    expect(created['id'], 'timer_complete');
    expect(created['name'], ar.notificationChannelComplete);

    final List<String> order = calls.map((c) => c.method).toList();
    expect(
      order.indexOf('createNotificationChannel'),
      lessThan(order.indexOf('zonedSchedule')),
    );
  });

  test('are registered once per language, not once per alert', () async {
    Locale locale = const Locale('en');
    final PlatformNotificationService service = PlatformNotificationService(
      localizations: () async => lookupAppLocalizations(locale),
    );
    await schedule(service);
    await schedule(service);
    locale = const Locale('ar');
    await schedule(service);

    expect(
      calls.where((c) => c.method == 'createNotificationChannel').length,
      2,
    );
    expect(calls.where((c) => c.method == 'zonedSchedule').length, 3);
  });

  test('a failure to name one never costs the alert', () async {
    await schedule(
      PlatformNotificationService(
        localizations: () async => throw StateError('no translations'),
      ),
    );

    final Map<Object?, Object?> platform =
        argumentsOf('zonedSchedule')['platformSpecifics']!
            as Map<Object?, Object?>;
    expect(platform['channelId'], 'timer_complete');
    expect(platform['channelName'], 'Timer finished');
  });
}
