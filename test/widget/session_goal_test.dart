import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ironyx/core/database/app_database.dart';
import 'package:ironyx/core/database/daos/profile_dao.dart';
import 'package:ironyx/core/database/database_providers.dart';

import '../helpers/pump_app.dart';

/// Changing the weekly session goal from Home.
void main() {
  late AppDatabase database;

  const Map<String, Object> seededPrefs = <String, Object>{
    'exercise_seed_version': 999999,
    'program_seed_version': 999999,
  };
  final Finder goal = find.byKey(const ValueKey<String>('session-goal'));

  setUp(() => database = AppDatabase.forTesting());

  Future<void> disposeApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await database.close();
  }

  Future<void> openHome(
    WidgetTester tester, {
    ProfileDao? profiles,
    Map<String, Object> prefs = const <String, Object>{},
    Size size = const Size(400, 1200),
  }) async {
    await pumpApp(
      tester,
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        if (profiles != null) profileDaoProvider.overrideWithValue(profiles),
      ],
      prefs: <String, Object>{...seededPrefs, ...prefs},
      surfaceSize: size,
    );
    await tester.pumpAndSettle();
  }

  Future<void> openSheet(WidgetTester tester) async {
    await tester.ensureVisible(goal);
    await tester.pumpAndSettle();
    await tester.tap(goal);
    await tester.pumpAndSettle();
  }

  testWidgets('a chosen goal is saved and shown at once', (tester) async {
    await openHome(tester);
    expect(find.text('0 / 3'), findsOneWidget);

    await openSheet(tester);
    // Home stays put: the tap is the goal's, not the card's.
    expect(find.byType(RadioListTile<int>), findsNWidgets(7));
    await tester.tap(find.text('5 sessions'));
    await tester.pumpAndSettle();

    expect(find.byType(RadioListTile<int>), findsNothing);
    expect(find.text('0 / 5'), findsOneWidget);
    expect((await ProfileDao(database).get())!.weeklySessionTarget, 5);

    await disposeApp(tester);
  });

  testWidgets('changing it leaves the personal details alone', (tester) async {
    await ProfileDao(database).upsert(
      const ProfilesTableCompanion(
        displayName: Value('Sam'),
        heightCm: Value(172),
      ),
    );
    await openHome(tester);

    await openSheet(tester);
    await tester.tap(find.text('1 session'));
    await tester.pumpAndSettle();

    final profile = (await ProfileDao(database).get())!;
    expect(profile.weeklySessionTarget, 1);
    expect(profile.displayName, 'Sam');
    expect(profile.heightCm, 172);

    await disposeApp(tester);
  });

  testWidgets('dismissing the sheet changes nothing', (tester) async {
    await openHome(tester);

    await openSheet(tester);
    await tester.tapAt(const Offset(200, 20));
    await tester.pumpAndSettle();

    expect(find.text('0 / 3'), findsOneWidget);
    expect(await ProfileDao(database).get(), isNull);

    await disposeApp(tester);
  });

  testWidgets('a failed save says so and keeps the old goal', (tester) async {
    await openHome(tester, profiles: _FailingProfileDao(database));

    await openSheet(tester);
    await tester.tap(find.text('5 sessions'));
    await tester.pumpAndSettle();

    expect(
      find.text("Couldn't save your goal. Please try again."),
      findsOneWidget,
    );
    expect(find.textContaining('disk I/O'), findsNothing);
    expect(find.text('0 / 3'), findsOneWidget);

    await disposeApp(tester);
  });

  testWidgets('is a full-size button of its own to a screen reader',
      (tester) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    await openHome(tester);
    await tester.ensureVisible(goal);

    expect(tester.getSize(goal).height, greaterThanOrEqualTo(48));
    expect(
      tester.getSemantics(
        find.bySemanticsLabel('Weekly session goal, 0 of 3'),
      ),
      isSemantics(isButton: true, hasTapAction: true, hint: 'Change goal'),
    );

    semantics.dispose();
    await disposeApp(tester);
  });

  testWidgets('works in Arabic, on a phone held sideways', (tester) async {
    await openHome(
      tester,
      prefs: const <String, Object>{'app_locale': 'ar'},
      size: const Size(800, 360),
    );

    await openSheet(tester);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('7 جلسات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('7 جلسات'));
    await tester.pumpAndSettle();
    expect((await ProfileDao(database).get())!.weeklySessionTarget, 7);

    await disposeApp(tester);
  });
}

class _FailingProfileDao extends ProfileDao {
  _FailingProfileDao(super.db);

  @override
  Future<void> upsert(ProfilesTableCompanion changes) async =>
      throw StateError('disk I/O error');
}
