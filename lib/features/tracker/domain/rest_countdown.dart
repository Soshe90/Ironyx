import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/providers.dart';
import '../../../core/services/clock.dart';
import '../../../core/services/haptics_service.dart';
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
/// It counts only while the app runs: nothing is scheduled with the system,
/// so there is no notification and no sound. The Timer tab does both. When
/// it ends, the phone vibrates, unless haptics are off in Settings.
@Riverpod(keepAlive: true)
class RestCountdownController extends _$RestCountdownController {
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

  @override
  RestCountdown? build() {
    ref.onDispose(() => _ticker?.cancel());
    return null;
  }

  /// How long the next rest is: the last length chosen.
  int get restSeconds =>
      (ref.read(sharedPreferencesProvider).getInt(_prefsKey) ?? _defaultSeconds)
          .clamp(stepSeconds, _maxSeconds);

  void start() => _run(Duration(seconds: restSeconds));

  void pause() {
    if (!(state?.running ?? false)) return;
    _ticker?.cancel();
    state = (seconds: state!.seconds, running: false);
  }

  void resume() {
    final RestCountdown? rest = state;
    if (rest == null || rest.running || rest.seconds == 0) return;
    _run(Duration(seconds: rest.seconds));
  }

  void stop() {
    _ticker?.cancel();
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

  void _run(Duration length) {
    _ticker?.cancel();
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
    if (ref.read(timerSettingsControllerProvider).hapticsEnabled) {
      unawaited(_buzz());
    }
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
