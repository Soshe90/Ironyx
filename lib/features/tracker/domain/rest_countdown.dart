import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/l10n/l10n_provider.dart';
import '../../../core/providers.dart';
import '../../../core/services/clock.dart';
import '../../../core/services/haptics_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../l10n/app_localizations.dart';
import '../../timer/domain/timer_settings_controller.dart';

part 'rest_countdown.g.dart';

/// The rest running in the open workout: whole [seconds] left, 0 once it is
/// over, and whether it is counting or paused.
typedef RestCountdown = ({int seconds, bool running});

/// The one rest countdown of the open workout. Null when none was started.
///
/// Each exercise card used to own its countdown. The list drops a card that
/// scrolls out of view, and the countdown went with it, so a rest started
/// on one exercise vanished while looking at the next. It is kept here
/// instead, and drawn by `RestTimerBar` above the list. Being outside the
/// page, it also goes on while the workout is minimised.
///
/// On screen, the end is marked by a vibration (unless haptics are off in
/// Settings). Off screen that is not enough: Android drops a touch
/// vibration while the screen is off, and may stop the app's clock
/// altogether, so a rest ended on a locked phone in silence (seen on the
/// SM N970F, 2026-12-20). So when the app leaves the screen during a rest,
/// a system notification is scheduled for its end, and cancelled when the
/// app comes back, as the Timer tab does for its phases (ADR-4).
///
/// Permission is asked for in context, on the first rest of each run of
/// the app that finds it missing. When it is refused, [RestAlertsOff] says
/// so under the countdown: a refused permission must not fail silently
/// (ADR-4).
///
/// Known limit: the Timer tab clears every pending alert when it
/// reschedules, so an interval timer running at the same time as a rest
/// takes the rest's alert with it.
@Riverpod(keepAlive: true)
class RestCountdownController extends _$RestCountdownController
    with WidgetsBindingObserver {
  static const String _prefsKey = 'workout_rest_seconds';
  static const int _defaultSeconds = 60;

  /// What one press of "less" or "more" changes, and the shortest rest.
  static const int stepSeconds = 15;
  static const int _maxSeconds = 600;

  /// Finer than a second, so a second never shows for two.
  static const Duration _tickEvery = Duration(milliseconds: 200);

  static const Duration _betweenBeats = Duration(milliseconds: 300);

  Timer? _ticker;
  late DateTime _endsAt;

  /// Whether the app is in front of the user. Unknown counts as on screen:
  /// the first change away from it schedules the alert either way.
  bool _onScreen = true;

  /// Whether a rest alert is with the system right now.
  bool _alertScheduled = false;

  /// Set when the scheduled alert has already announced the end, so the
  /// app does not vibrate a second time when it is opened again.
  bool _endAnnounced = false;

  /// The permission check started with the latest rest, awaited before
  /// scheduling so a phone locked straight away still gets its alert.
  Future<bool>? _permission;
  bool _askedThisRun = false;

  @override
  RestCountdown? build() {
    final WidgetsBinding binding = WidgetsBinding.instance;
    binding.addObserver(this);
    final AppLifecycleState? lifecycle = binding.lifecycleState;
    _onScreen = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    ref.onDispose(() {
      binding.removeObserver(this);
      _ticker?.cancel();
      if (_alertScheduled) unawaited(_notifications.cancelRestEnd());
    });
    return null;
  }

  NotificationService get _notifications =>
      ref.read(notificationServiceProvider);

  /// How long the next rest is: the last length chosen.
  int get restSeconds =>
      (ref.read(sharedPreferencesProvider).getInt(_prefsKey) ?? _defaultSeconds)
          .clamp(stepSeconds, _maxSeconds);

  void start() {
    _permission = _checkPermission();
    _run(Duration(seconds: restSeconds));
  }

  void pause() {
    if (!(state?.running ?? false)) return;
    _ticker?.cancel();
    _cancelAlert();
    state = (seconds: state!.seconds, running: false);
  }

  void resume() {
    final RestCountdown? rest = state;
    if (rest == null || rest.running || rest.seconds == 0) return;
    _run(Duration(seconds: rest.seconds));
  }

  void stop() {
    _ticker?.cancel();
    _cancelAlert();
    state = null;
  }

  /// Makes this rest [deltaSeconds] longer (shorter when negative), and
  /// every rest after it: the length someone settles on is the one they
  /// want next time.
  void adjust(int deltaSeconds) {
    final RestCountdown? rest = state;
    if (rest == null || rest.seconds + deltaSeconds <= 0) return;
    unawaited(
      ref.read(sharedPreferencesProvider).setInt(
            _prefsKey,
            (restSeconds + deltaSeconds).clamp(stepSeconds, _maxSeconds),
          ),
    );
    if (rest.running) _endsAt = _endsAt.add(Duration(seconds: deltaSeconds));
    state = (seconds: rest.seconds + deltaSeconds, running: rest.running);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // `state` here is the app's lifecycle; the countdown is `this.state`.
    final bool onScreen = state == AppLifecycleState.resumed;
    if (onScreen == _onScreen) return;
    _onScreen = onScreen;
    if (!onScreen) {
      // Leaving the screen (lock, home, another app). The first state
      // that is not `resumed` arrives before the app is suspended.
      unawaited(_scheduleAlert());
      return;
    }
    // Back: the bar and the vibration take over. Cancelling also clears an
    // alert already shown, which the bar now says in its place.
    final bool running = this.state?.running ?? false;
    if (_alertScheduled &&
        running &&
        !_endsAt.isAfter(ref.read(clockProvider)())) {
      _endAnnounced = true;
    }
    _cancelAlert();
    if (running) _tick();
  }

  void _run(Duration length) {
    _ticker?.cancel();
    _cancelAlert();
    _endAnnounced = false;
    _endsAt = ref.read(clockProvider)().add(length);
    state = (seconds: length.inSeconds, running: true);
    _ticker = Timer.periodic(_tickEvery, (_) => _tick());
  }

  void _tick() {
    final int millis =
        _endsAt.difference(ref.read(clockProvider)()).inMilliseconds;
    final int seconds = millis <= 0 ? 0 : (millis + 999) ~/ 1000;
    if (seconds > 0) {
      state = (seconds: seconds, running: true);
      return;
    }
    _ticker?.cancel();
    state = (seconds: 0, running: false);
    // Off screen with an alert scheduled, the alert is the signal; the
    // vibration would come on top of it, or be dropped with the screen off.
    final bool announced = _endAnnounced || (!_onScreen && _alertScheduled);
    _endAnnounced = false;
    if (!announced &&
        ref.read(timerSettingsControllerProvider).hapticsEnabled) {
      unawaited(_buzz());
    }
  }

  /// Whether rest alerts may be posted, asking once per run of the app.
  /// The answer is also published for the bar.
  Future<bool> _checkPermission() async {
    final NotificationService notifications = _notifications;
    bool granted = await notifications.isPermissionGranted;
    if (!granted && !_askedThisRun) {
      _askedThisRun = true;
      granted = await notifications.requestPermission();
    }
    if (ref.mounted) ref.read(restAlertsOffProvider.notifier).set(!granted);
    return granted;
  }

  Future<void> _scheduleAlert() async {
    final RestCountdown? rest = state;
    if (rest == null || !rest.running) return;
    final DateTime endsAt = _endsAt;
    final bool granted = await (_permission ?? _checkPermission());
    if (!granted || !ref.mounted || _onScreen) return;
    // The rest may have been stopped or restarted while permission was
    // being checked.
    if (!(state?.running ?? false) || _endsAt != endsAt) return;
    if (!endsAt.isAfter(ref.read(clockProvider)())) return;
    final AppLocalizations l10n =
        await ref.read(appLocalizationsProvider.future);
    if (!ref.mounted || _onScreen) return;
    // Marked before the call: a return to the screen while it is on its
    // way must still cancel it. The plugin handles calls in order, so the
    // cancel lands after the schedule.
    _alertScheduled = true;
    await _notifications.scheduleRestEnd(
      at: endsAt,
      title: l10n.restOver,
      body: l10n.restAlertBody,
    );
  }

  void _cancelAlert() {
    if (!_alertScheduled) return;
    _alertScheduled = false;
    unawaited(_notifications.cancelRestEnd());
  }

  /// Three beats. One is the length of a key press, and is missed with the
  /// phone on a bench.
  Future<void> _buzz() async {
    final HapticsService haptics = ref.read(hapticsServiceProvider);
    for (int beat = 0; beat < 3; beat++) {
      if (beat > 0) await Future<void>.delayed(_betweenBeats);
      // Dismissed, or the next rest begun.
      if (!ref.mounted || state?.seconds != 0) return;
      await haptics.heavy();
    }
  }
}

/// True once the latest rest found notifications refused, so its end will
/// not reach a locked phone. `RestTimerBar` shows a line saying so, which
/// can be closed for the rest of the run of the app.
@Riverpod(keepAlive: true)
class RestAlertsOff extends _$RestAlertsOff {
  bool _dismissed = false;

  @override
  bool build() => false;

  void set(bool off) => state = off && !_dismissed;

  void dismiss() {
    _dismissed = true;
    state = false;
  }
}
