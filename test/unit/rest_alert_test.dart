import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ironyx/core/l10n/l10n_provider.dart';
import 'package:ironyx/core/providers.dart';
import 'package:ironyx/core/services/clock.dart';
import 'package:ironyx/core/services/haptics_service.dart';
import 'package:ironyx/core/services/notification_service.dart';
import 'package:ironyx/features/tracker/domain/rest_countdown.dart';
import 'package:ironyx/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The workout rest's alert for a phone that is locked or in another app
/// (seen silent on the SM N970F, 2026-12-20).
void main() {
  final TestWidgetsFlutterBinding binding =
      TestWidgetsFlutterBinding.ensureInitialized();

  late AppLocalizations en;
  late AppLocalizations ar;
  late DateTime now;
  late _Notifications notifications;
  late _Haptics haptics;

  setUp(() async {
    en = await AppLocalizations.delegate.load(const Locale('en'));
    ar = await AppLocalizations.delegate.load(const Locale('ar'));
    now = DateTime(2026, 12, 20, 18);
    notifications = _Notifications();
    haptics = _Haptics();
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });
  tearDown(
    () => binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed),
  );

  Future<(ProviderContainer, RestCountdownController)> rest({
    AppLocalizations? l10n,
    Map<String, Object> prefs = const <String, Object>{},
  }) async {
    SharedPreferences.setMockInitialValues(prefs);
    final SharedPreferences store = await SharedPreferences.getInstance();
    final ProviderContainer c = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(store),
        clockProvider.overrideWithValue(() => now),
        hapticsServiceProvider.overrideWithValue(haptics),
        notificationServiceProvider.overrideWithValue(notifications),
        appLocalizationsProvider.overrideWith((ref) async => l10n ?? en),
      ],
    );
    addTearDown(c.dispose);
    c.listen(restCountdownControllerProvider, (_, __) {});
    c.listen(restAlertsOffProvider, (_, __) {});
    return (c, c.read(restCountdownControllerProvider.notifier));
  }

  /// Lets the permission check and the scheduling, both async, finish.
  Future<void> settle() async {
    for (int i = 0; i < 10; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  Future<void> tick() =>
      Future<void>.delayed(const Duration(milliseconds: 300));

  void leave() {
    binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.paused);
  }

  void comeBack() =>
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

  test('leaving the screen schedules one alert for the end of the rest',
      () async {
    final (_, RestCountdownController r) = await rest();
    r.start();
    await settle();
    expect(notifications.scheduled, isEmpty, reason: 'on screen: no alert');
    now = now.add(const Duration(seconds: 20));
    leave();
    await settle();
    expect(notifications.scheduled, hasLength(1));
    final _Scheduled alert = notifications.scheduled.single;
    expect(alert.at, DateTime(2026, 12, 20, 18, 1), reason: 'start + 60 s');
    expect(alert.title, en.restOver);
    expect(alert.body, en.restAlertBody);
    r.stop();
  });

  test('is written in the app language', () async {
    final (_, RestCountdownController r) = await rest(l10n: ar);
    r.start();
    leave();
    await settle();
    expect(notifications.scheduled.single.title, 'انتهت الراحة');
    expect(notifications.scheduled.single.body, ar.restAlertBody);
    r.stop();
  });

  test('coming back before the end cancels it, and the end vibrates there',
      () async {
    final (ProviderContainer c, RestCountdownController r) = await rest();
    r.start();
    leave();
    await settle();
    comeBack();
    await settle();
    expect(notifications.cancels, 1);
    now = now.add(const Duration(minutes: 2));
    await tick();
    expect(c.read(restCountdownControllerProvider)!.seconds, 0);
    await Future<void>.delayed(const Duration(milliseconds: 900));
    expect(haptics.heavies, 3);
  });

  test('an end the alert already announced does not vibrate again', () async {
    final (ProviderContainer c, RestCountdownController r) = await rest();
    r.start();
    leave();
    await settle();
    // Past the end while away; the clock of the app may not have run.
    now = now.add(const Duration(minutes: 5));
    await tick();
    comeBack();
    await settle();
    expect(c.read(restCountdownControllerProvider), (
      seconds: 0,
      running: false,
    ));
    expect(notifications.cancels, greaterThanOrEqualTo(1),
        reason: 'the shown alert is cleared; the bar says it instead');
    await Future<void>.delayed(const Duration(milliseconds: 900));
    expect(haptics.heavies, 0);
  });

  test('nothing is scheduled for a paused, stopped or finished rest', () async {
    final (_, RestCountdownController r) = await rest();
    r
      ..start()
      ..pause();
    leave();
    await settle();
    comeBack();
    r.stop();
    leave();
    await settle();
    comeBack();
    r.start();
    now = now.add(const Duration(minutes: 2));
    await tick();
    leave();
    await settle();
    expect(notifications.scheduled, isEmpty);
  });

  test('a phone locked before the permission answer still gets its alert',
      () async {
    notifications
      ..granted = false
      ..answer = Completer<bool>();
    final (_, RestCountdownController r) = await rest();
    r.start();
    leave();
    await settle();
    expect(notifications.scheduled, isEmpty);
    notifications.answer!.complete(true);
    await settle();
    expect(notifications.scheduled, hasLength(1));
    r.stop();
  });

  test('a refused permission is asked once per run and then said in the bar',
      () async {
    notifications
      ..granted = false
      ..answer = Completer<bool>()
      ..answer!.complete(false);
    final (ProviderContainer c, RestCountdownController r) = await rest();
    r.start();
    await settle();
    expect(notifications.requests, 1);
    expect(c.read(restAlertsOffProvider), isTrue);
    leave();
    await settle();
    expect(notifications.scheduled, isEmpty);
    comeBack();
    r
      ..stop()
      ..start();
    await settle();
    expect(notifications.requests, 1, reason: 'not asked again this run');
    c.read(restAlertsOffProvider.notifier).dismiss();
    expect(c.read(restAlertsOffProvider), isFalse);
    r
      ..stop()
      ..start();
    await settle();
    expect(c.read(restAlertsOffProvider), isFalse, reason: 'closed stays');
    // With no alert to rely on, the vibration is the signal, as before.
    now = now.add(const Duration(minutes: 2));
    await tick();
    await Future<void>.delayed(const Duration(milliseconds: 900));
    expect(haptics.heavies, 3);
  });

  test('permission granted later in settings is picked up by the next rest',
      () async {
    notifications
      ..granted = false
      ..answer = Completer<bool>()
      ..answer!.complete(false);
    final (ProviderContainer c, RestCountdownController r) = await rest();
    r.start();
    await settle();
    expect(c.read(restAlertsOffProvider), isTrue);
    r.stop();
    notifications.granted = true;
    r.start();
    await settle();
    expect(c.read(restAlertsOffProvider), isFalse);
    leave();
    await settle();
    expect(notifications.scheduled, hasLength(1));
    r.stop();
  });
}

typedef _Scheduled = ({DateTime at, String title, String body});

class _Notifications implements NotificationService {
  bool granted = true;
  Completer<bool>? answer;
  int requests = 0;
  int cancels = 0;
  final List<_Scheduled> scheduled = <_Scheduled>[];

  @override
  Future<bool> get isPermissionGranted async => granted;

  @override
  Future<bool> requestPermission() {
    requests++;
    return answer?.future ?? Future<bool>.value(granted);
  }

  @override
  Future<void> scheduleRestEnd({
    required DateTime at,
    required String title,
    required String body,
  }) async =>
      scheduled.add((at: at, title: title, body: body));

  @override
  Future<void> cancelRestEnd() async => cancels++;

  @override
  Future<void> showCompletion({required String title, required String body}) =>
      throw UnimplementedError();

  @override
  Future<void> scheduleBoundary({
    required int id,
    required DateTime at,
    required String title,
    required String body,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> scheduleCompletion({
    required DateTime at,
    required String title,
    required String body,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> cancelTimerAlerts() => throw UnimplementedError();
}

class _Haptics implements HapticsService {
  int heavies = 0;

  @override
  bool get isSupported => true;

  @override
  Future<void> selection() async {}

  @override
  Future<void> impact() async {}

  @override
  Future<void> heavy() async => heavies++;
}
