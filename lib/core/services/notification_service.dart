import 'package:flutter/foundation.dart'
    show TargetPlatform, debugPrint, defaultTargetPlatform, kDebugMode, kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../l10n/app_localizations.dart';
import '../error_reporting.dart';
import '../l10n/l10n_provider.dart';

/// Local notifications for timer completion and background alerts (ADR-4).
///
/// ADR-6: on web this is a safe no-op. The platform implementation also
/// degrades gracefully if the plugin has not been configured for a platform
/// (for example, before platform scaffolding is generated).
abstract interface class NotificationService {
  /// Requests notification permission in context (first timer start).
  Future<bool> requestPermission();

  /// Re-checks permission — users revoke it in system settings.
  Future<bool> get isPermissionGranted;

  /// Shows the session-complete notification.
  Future<void> showCompletion({required String title, required String body});

  /// Schedules a phase-boundary notification. Implementations must be
  /// best-effort and never throw.
  Future<void> scheduleBoundary({
    required int id,
    required DateTime at,
    required String title,
    required String body,
  });

  /// Schedules the session-complete notification for when the timer's final
  /// phase ends. [scheduleBoundary] announces the start of each following
  /// phase, so on its own the last phase's end would be silent: a locked
  /// phone would say nothing at exactly the moment the session finishes.
  /// Implementations must be best-effort and never throw.
  Future<void> scheduleCompletion({
    required DateTime at,
    required String title,
    required String body,
  });

  /// Schedules the "rest over" alert of the open workout's rest countdown,
  /// replacing any earlier one. Implementations must be best-effort and
  /// never throw.
  Future<void> scheduleRestEnd({
    required DateTime at,
    required String title,
    required String body,
  });

  /// Cancels the rest alert, pending or already shown, and nothing else:
  /// an interval timer may have its own alerts scheduled at the same time.
  Future<void> cancelRestEnd();

  /// Cancels the interval timer's alerts, pending or shown (called when a
  /// session ends or the app returns to the foreground), and leaves the
  /// workout's rest alert alone. It was `cancelAll`, which took the rest
  /// alert with it when both ran (architecture review, 2026-12-21).
  Future<void> cancelTimerAlerts();
}

/// No-op implementation for web and tests.
class NoopNotificationService implements NotificationService {
  const NoopNotificationService();

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<bool> get isPermissionGranted async => false;

  @override
  Future<void> showCompletion(
      {required String title, required String body}) async {}

  @override
  Future<void> scheduleBoundary({
    required int id,
    required DateTime at,
    required String title,
    required String body,
  }) async {}

  @override
  Future<void> scheduleCompletion({
    required DateTime at,
    required String title,
    required String body,
  }) async {}

  @override
  Future<void> scheduleRestEnd({
    required DateTime at,
    required String title,
    required String body,
  }) async {}

  @override
  Future<void> cancelRestEnd() async {}

  @override
  Future<void> cancelTimerAlerts() async {}
}

/// The two Android channels. The ids are permanent: a user's own settings
/// for a channel are stored under them. The English text is used only if the
/// translations cannot be loaded.
enum _TimerChannel {
  complete(
    'timer_complete',
    'Timer finished',
    'Shown when an interval timer finishes',
  ),
  boundaries(
    'timer_boundaries',
    'Timer phase changes',
    'Shown when an interval timer changes phase',
  );

  const _TimerChannel(this.id, this.fallbackName, this.fallbackDescription);

  final String id;
  final String fallbackName;
  final String fallbackDescription;
}

/// Platform implementation backed by `flutter_local_notifications`.
class PlatformNotificationService implements NotificationService {
  PlatformNotificationService({
    required Future<AppLocalizations> Function() localizations,
  }) : _localizations = localizations {
    _plugin = FlutterLocalNotificationsPlugin();
    _initialization = _initialize();
  }

  /// Fixed id for the session-complete notification. The controller numbers
  /// boundary notifications from 10000, so this stays clear of them, and a
  /// reschedule replaces the pending one instead of stacking a second.
  static const int _completionNotificationId = 20000;

  /// Fixed id for the workout's rest alert, clear of the timer's ids, so
  /// it can be cancelled on its own.
  static const int _restEndNotificationId = 30000;

  /// Read on each use, not held: the language can change while the app runs.
  final Future<AppLocalizations> Function() _localizations;

  /// The name each channel was last registered under by this instance.
  final Map<_TimerChannel, String> _channelNames = <_TimerChannel, String>{};

  late final FlutterLocalNotificationsPlugin _plugin;
  late final Future<void> _initialization;
  bool _initialized = false;

  Future<void> _initialize() async {
    if (!kIsWeb) tz_data.initializeTimeZones();
    if (kIsWeb) return;
    const InitializationSettings settings = InitializationSettings(
      android: AndroidInitializationSettings('@drawable/ic_notification'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    try {
      await _plugin.initialize(settings);
      _initialized = true;
    } on Object catch (error, stackTrace) {
      reportError(error, stackTrace,
          context: 'NotificationService._initialize');
      // A missing platform configuration (e.g. no Android drawable yet) must
      // not crash the timer. Permission and notifications simply stay off.
      _initialized = false;
    }
  }

  /// The Android channel to post on, named in the app's language.
  ///
  /// Android lists channels by name in its own settings, so an English name
  /// showed up there for Arabic users. The channel is registered explicitly
  /// rather than left to the notification: the plugin only creates a missing
  /// channel and never renames one, so phones that already have the English
  /// names would keep them. (Its `channelAction: update` is no substitute:
  /// that skips creating a missing channel, and Android drops a notification
  /// whose channel does not exist.)
  Future<AndroidNotificationDetails> _channel(_TimerChannel channel) async {
    String name = channel.fallbackName;
    String description = channel.fallbackDescription;
    try {
      final AppLocalizations l10n = await _localizations();
      (name, description) = switch (channel) {
        _TimerChannel.complete => (
            l10n.notificationChannelComplete,
            l10n.notificationChannelCompleteDescription,
          ),
        _TimerChannel.boundaries => (
            l10n.notificationChannelPhases,
            l10n.notificationChannelPhasesDescription,
          ),
      };
      // Once per name: a long timer schedules an alert for every phase, as
      // the app is leaving the screen.
      if (_channelNames[channel] != name) {
        await _plugin
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>()
            ?.createNotificationChannel(
              AndroidNotificationChannel(
                channel.id,
                name,
                description: description,
                importance: Importance.high,
              ),
            );
        _channelNames[channel] = name;
      }
    } on Object catch (error, stackTrace) {
      reportError(error, stackTrace, context: 'NotificationService._channel');
      // Only the name is at stake; the alert below still has to go out.
    }
    return AndroidNotificationDetails(
      channel.id,
      name,
      channelDescription: description,
      importance: Importance.high,
      priority: Priority.high,
    );
  }

  @override
  Future<bool> requestPermission() async {
    await _initialization;
    if (kIsWeb) return false;
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final AndroidFlutterLocalNotificationsPlugin? android =
            _plugin.resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();
        return await android?.requestNotificationsPermission() ?? false;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final IOSFlutterLocalNotificationsPlugin? ios =
            _plugin.resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin>();
        return await ios?.requestPermissions(alert: true, sound: true) ?? false;
      }
      return false;
    } on Object catch (error, stackTrace) {
      reportError(error, stackTrace,
          context: 'NotificationService.requestPermission');
      return false;
    }
  }

  @override
  Future<bool> get isPermissionGranted async {
    await _initialization;
    if (kIsWeb || !_initialized) return false;
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final AndroidFlutterLocalNotificationsPlugin? android =
            _plugin.resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();
        return await android?.areNotificationsEnabled() ?? false;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final IOSFlutterLocalNotificationsPlugin? ios =
            _plugin.resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin>();
        if (ios == null) return false;
        final NotificationsEnabledOptions? options =
            await ios.checkPermissions();
        return options?.isEnabled ?? false;
      }
      return false;
    } on Object catch (error, stackTrace) {
      reportError(error, stackTrace,
          context: 'NotificationService.isPermissionGranted');
      return false;
    }
  }

  @override
  Future<void> showCompletion({
    required String title,
    required String body,
  }) async {
    await _initialization;
    if (kIsWeb || !_initialized) return;
    final NotificationDetails details = NotificationDetails(
      android: await _channel(_TimerChannel.complete),
      // Explicit `present*: true`: iOS otherwise only shows a local
      // notification while the app is backgrounded — silently swallowing it
      // if fired while the timer screen is still open, which given a rest
      // timer someone is actively watching is the common case, not the edge
      // case. Android has no equivalent foreground/background distinction
      // for a shown notification.
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
    try {
      await _plugin.show(0, title, body, details);
    } on Object catch (error, stackTrace) {
      reportError(error, stackTrace,
          context: 'NotificationService.showCompletion');
      // Notifications are best-effort; a failure must not fail the timer.
    }
  }

  @override
  Future<void> scheduleBoundary({
    required int id,
    required DateTime at,
    required String title,
    required String body,
  }) async {
    await _initialization;
    if (kIsWeb || !_initialized) return;
    final NotificationDetails details = NotificationDetails(
      android: await _channel(_TimerChannel.boundaries),
      // See the matching comment in `showCompletion` — without this, a
      // boundary notification that fires while the timer screen is still
      // open on iOS is silently dropped rather than shown.
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
    await _scheduleAt(
      id: id,
      at: at,
      title: title,
      body: body,
      details: details,
    );
  }

  @override
  Future<void> scheduleCompletion({
    required DateTime at,
    required String title,
    required String body,
  }) async {
    await _initialization;
    if (kIsWeb || !_initialized) return;
    // Same channel as `showCompletion`, so the user sees one "Timer
    // completion" switch in system settings rather than two.
    final NotificationDetails details = NotificationDetails(
      android: await _channel(_TimerChannel.complete),
      // See the matching comment in `showCompletion`.
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
    await _scheduleAt(
      id: _completionNotificationId,
      at: at,
      title: title,
      body: body,
      details: details,
    );
  }

  @override
  Future<void> scheduleRestEnd({
    required DateTime at,
    required String title,
    required String body,
  }) async {
    await _initialization;
    if (kIsWeb || !_initialized) return;
    // The "Timer finished" channel: a rest ending is a timer finishing, and
    // one switch in system settings covers both.
    final NotificationDetails details = NotificationDetails(
      android: await _channel(_TimerChannel.complete),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
    await _scheduleAt(
      id: _restEndNotificationId,
      at: at,
      title: title,
      body: body,
      details: details,
    );
  }

  @override
  Future<void> cancelRestEnd() async {
    await _initialization;
    if (kIsWeb || !_initialized) return;
    try {
      await _plugin.cancel(_restEndNotificationId);
    } on Object catch (error, stackTrace) {
      reportError(error, stackTrace,
          context: 'NotificationService.cancelRestEnd');
      // Ignore.
    }
  }

  Future<void> _scheduleAt({
    required int id,
    required DateTime at,
    required String title,
    required String body,
    required NotificationDetails details,
  }) async {
    try {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        tz.TZDateTime.from(at, tz.local),
        details,
        androidScheduleMode: await _scheduleMode(),
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
      if (kDebugMode) debugPrint('[timer-trace] scheduled id=$id at=$at');
    } on Object catch (error, stackTrace) {
      reportError(error, stackTrace,
          context: 'NotificationService._scheduleAt');
      // Notifications are best-effort; a failure must not fail the timer.
    }
  }

  /// Exact when the OS lets this app schedule exact alarms, inexact otherwise.
  ///
  /// The difference is user-visible: an inexact alarm can be delivered tens of
  /// seconds late (measured at 14 s for a 20 s boundary), which is longer
  /// than a Tabata rest. Exact scheduling needs an exact-alarm permission in
  /// the manifest *and* the OS having granted it, so this asks the OS rather
  /// than assuming — and falls back rather than throwing, so a build without
  /// the permission behaves exactly as it did before.
  Future<AndroidScheduleMode> _scheduleMode() async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return AndroidScheduleMode.inexactAllowWhileIdle;
    }
    try {
      final AndroidFlutterLocalNotificationsPlugin? android =
          _plugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      final bool exact =
          await android?.canScheduleExactNotifications() ?? false;
      return exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle;
    } on Object catch (error, stackTrace) {
      reportError(error, stackTrace,
          context: 'NotificationService._scheduleMode');
      return AndroidScheduleMode.inexactAllowWhileIdle;
    }
  }

  @override
  Future<void> cancelTimerAlerts() async {
    await _initialization;
    if (kIsWeb || !_initialized) return;
    try {
      // What Android holds for this app, pending and shown, rather than a
      // guess at the ids: a boundary's id depends on the preset's length.
      final Set<int> ids = <int>{0, _completionNotificationId};
      for (final PendingNotificationRequest pending
          in await _plugin.pendingNotificationRequests()) {
        ids.add(pending.id);
      }
      final AndroidFlutterLocalNotificationsPlugin? android =
          _plugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        for (final ActiveNotification shown
            in await android.getActiveNotifications()) {
          final int? id = shown.id;
          if (id != null) ids.add(id);
        }
      }
      ids.remove(_restEndNotificationId);
      for (final int id in ids) {
        await _plugin.cancel(id);
      }
    } on Object catch (error, stackTrace) {
      reportError(
        error,
        stackTrace,
        context: 'NotificationService.cancelTimerAlerts',
      );
    }
  }
}

final Provider<NotificationService> notificationServiceProvider =
    Provider<NotificationService>(
  (ref) => kIsWeb
      ? const NoopNotificationService()
      : PlatformNotificationService(
          localizations: () => ref.read(appLocalizationsProvider.future),
        ),
);
