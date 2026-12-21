import 'package:flutter_test/flutter_test.dart';
import 'package:ironyx/core/diagnostics/error_log.dart';
import 'package:ironyx/core/error_reporting.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The on-device error log behind Settings, About, "Copy diagnostics":
/// what it keeps, what it must never keep, and that it survives a restart.
void main() {
  late SharedPreferences prefs;
  DateTime now = DateTime.utc(2026, 12, 21, 9);

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    prefs = await SharedPreferences.getInstance();
    now = DateTime.utc(2026, 12, 21, 9);
  });
  tearDown(() => ErrorLog.instance = null);

  ErrorLog open() => ErrorLog(prefs, clock: () => now);

  test('reportError records into the log in every build', () async {
    final ErrorLog log = open();
    ErrorLog.instance = log;
    reportError(StateError('boom'), StackTrace.current, context: 'Test.x');
    expect(log.entries.single.type, 'StateError');
    expect(log.entries.single.context, 'Test.x');
    expect(log.entries.single.message, contains('boom'));
  });

  test('an email address never reaches the log, and messages are cut short',
      () {
    final ErrorLog log = open()
      ..record(
        Exception('Invalid login for some.one+tag@example.co.uk\nsecond line'),
        null,
      )
      ..record(Exception('x' * 2000), null);
    expect(log.entries.first.message, isNot(contains('example')));
    expect(log.entries.first.message, contains('<email>'));
    expect(log.entries.first.message, isNot(contains('second line')));
    expect(log.entries.last.message.length,
        lessThanOrEqualTo(ErrorLog.maxMessageLength + 1));
  });

  test('keeps the newest entries up to its capacity', () {
    final ErrorLog log = open();
    for (int i = 0; i < ErrorLog.capacity + 25; i++) {
      log.record(Exception('error $i'), null);
    }
    expect(log.entries, hasLength(ErrorLog.capacity));
    expect(
        log.entries.last.message, contains('error ${ErrorLog.capacity + 24}'));
    expect(log.entries.first.message, contains('error 25'));
  });

  test('survives a restart, and a damaged log is dropped, not fatal', () async {
    final ErrorLog log = open()..record(Exception('before the crash'), null);
    await log.flush();
    expect(open().entries.single.message, contains('before the crash'));

    await prefs.setString(ErrorLog.prefsKey, '{not json');
    expect(open().entries, isEmpty);
  });

  test(
      'recording never throws, even for an error that cannot describe '
      'itself', () {
    final ErrorLog log = open();
    expect(() => log.record(_Unprintable(), null), returnsNormally);
    expect(log.entries.single.message, '(message could not be read)');
  });

  test('names the first frame in the app, not in a package', () {
    final ErrorLog log = open()
      ..record(
        Exception('x'),
        StackTrace.fromString(
          '#0      List.[] (dart:core-patch/growable_array.dart:264:36)\n'
          '#1      WorkoutDao.save (package:ironyx/core/database/daos/'
          'workout_dao.dart:120:5)\n'
          '#2      _rootRun (dart:async/zone.dart:1399:13)\n',
        ),
      );
    expect(log.entries.single.frame,
        'package:ironyx/core/database/daos/workout_dao.dart:120:5');
  });

  test('the copied report has the header, then the errors newest first', () {
    final ErrorLog log = open();
    expect(log.report(header: 'Liftanium 1.0.13'),
        'Liftanium 1.0.13\nNo errors recorded.\n');

    log.record(Exception('first'), null, context: 'A');
    now = now.add(const Duration(minutes: 5));
    log.record(Exception('second'), null, context: 'B');
    final String report = log.report(header: 'Liftanium 1.0.13');
    expect(report, startsWith('Liftanium 1.0.13\n2 error(s), newest first:'));
    expect(report.indexOf('Exception: second'),
        lessThan(report.indexOf('Exception: first')));
    expect(report, contains('2026-12-21T09:05:00.000Z [B] _Exception'));
  });

  test('clear empties it, on the phone too', () async {
    final ErrorLog log = open()..record(Exception('x'), null);
    await log.flush();
    await log.clear();
    expect(log.entries, isEmpty);
    expect(open().entries, isEmpty);
  });
}

class _Unprintable {
  @override
  String toString() => throw StateError('no');
}
