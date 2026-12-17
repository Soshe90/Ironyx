import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ironyx/core/database/app_database.dart';
import 'package:ironyx/core/database/daos/program_dao.dart';
import 'package:ironyx/core/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;
  late ProgramDao programDao;

  Future<ProviderContainer> containerWith(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(values);
    final prefs = await SharedPreferences.getInstance();
    return ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        sharedPreferencesProvider.overrideWithValue(prefs),
        // The catalogue is seeded by hand below; the real seeder reads an
        // asset bundle this test has no reason to exercise.
        exerciseSeederProvider.overrideWith(ExerciseSeederStub.new),
      ],
    );
  }

  setUp(() async {
    database = AppDatabase.forTesting();
    programDao = ProgramDao(database);
    await database.batch((b) {
      b.insertAll(database.exercisesTable, [
        for (var i = 1; i <= 40; i++)
          ExercisesTableCompanion.insert(
            id: 'ex_${i.toString().padLeft(3, '0')}',
            slug: 'ex-$i',
            name: 'Exercise $i',
            category: 'strength',
            difficulty: 'intermediate',
            movementPattern: 'horizontalPush',
            seedVersion: 1,
          ),
      ]);
    });
  });

  tearDown(() async {
    await database.close();
  });

  test('seeds the three built-in programs on a fresh install', () async {
    final container = await containerWith(<String, Object>{});
    addTearDown(container.dispose);

    await container.read(programSeederProvider.future);

    expect(
      await programDao.allProgramNames(),
      {'Full Body', 'Upper / Lower', 'Push / Pull / Legs'},
    );
  });

  test(
      're-seeding skips a built-in whose name a user-edited program now owns, '
      'instead of failing on the UNIQUE name constraint', () async {
    final first = await containerWith(<String, Object>{});
    await first.read(programSeederProvider.future);
    first.dispose();

    // Simulate the user editing "Full Body": the program keeps its name but
    // is no longer built-in, so `deleteBuiltInPrograms` leaves it alone.
    await (database.update(database.programsTable)
          ..where((t) => t.id.equals('builtin_full_body')))
        .write(const ProgramsTableCompanion(isBuiltIn: Value(false)));

    // The marker is lost while the programs are still there, so the seeder
    // runs from the start.
    final second = await containerWith(<String, Object>{});
    addTearDown(second.dispose);
    await second.read(programSeederProvider.future);

    final surviving = await programDao.getDetail('builtin_full_body');
    expect(surviving, isNotNull);
    expect(surviving!.program.isBuiltIn, isFalse);
    expect(
      (await programDao.watchPrograms().first)
          .where((p) => p.name == 'Full Body'),
      hasLength(1),
    );
    // The other two were re-seeded normally.
    expect(
      await programDao.allProgramNames(),
      {'Full Body', 'Upper / Lower', 'Push / Pull / Legs'},
    );
  });

  Future<List<(String, int, String?)>> dayC() async =>
      (await programDao.getDetail('builtin_full_body'))!
          .days
          .last
          .exercises
          .map((e) => (e.exerciseId, e.targetSets, e.targetReps))
          .toList();

  /// The programs as version 1 left them.
  Future<void> seedVersion1() async {
    final container = await containerWith(<String, Object>{});
    await container.read(programSeederProvider.future);
    container.dispose();
    await programDao.replaceBuiltInExercise(
      templateId: 'builtin_fb_c',
      fromExerciseId: 'ex_027',
      toExerciseId: 'ex_026',
      targetReps: '6-8',
    );
  }

  Future<void> upgrade() async {
    final container =
        await containerWith(<String, Object>{'program_seed_version': 1});
    addTearDown(container.dispose);
    await container.read(programSeederProvider.future);
    expect(
      container.read(sharedPreferencesProvider).getInt('program_seed_version'),
      2,
    );
  }

  test('Full Body C starts with the Goblet Squat, not the Front Squat',
      () async {
    final container = await containerWith(<String, Object>{});
    addTearDown(container.dispose);
    await container.read(programSeederProvider.future);

    expect((await dayC()).first, ('ex_027', 3, '8-12'));
  });

  test('an install with version 1 gets the swap in place', () async {
    await seedVersion1();
    final before = await dayC();
    expect(before.first, ('ex_026', 3, '6-8'));

    await upgrade();

    final after = await dayC();
    expect(after.first, ('ex_027', 3, '8-12'));
    expect(after.skip(1), before.skip(1));
  });

  test('the version 2 upgrade leaves deleted and edited programs alone',
      () async {
    await seedVersion1();
    await programDao.deleteProgram('builtin_ppl');
    // Edited and renamed: it keeps the built-in id, with new day templates.
    final now = DateTime.utc(2026);
    await programDao.updateProgramWithDays(
      'builtin_full_body',
      name: 'My plan',
      days: [
        ProgramDayInsert(
          id: 'day-1',
          dayName: 'Day 1',
          orderIndex: 0,
          template: TemplatesTableCompanion.insert(
            id: 'mine',
            name: 'Mine',
            createdAt: now,
            updatedAt: now,
          ),
          exercises: [
            TemplateExercisesTableCompanion.insert(
              id: 'mine-1',
              templateId: 'mine',
              exerciseId: 'ex_026',
              orderIndex: 0,
              targetSets: 5,
              targetReps: const Value('3'),
            ),
          ],
        ),
      ],
    );

    await upgrade();

    expect(await programDao.allProgramNames(), {'My plan', 'Upper / Lower'});
    expect(await dayC(), [('ex_026', 5, '3')]);
  });
}

/// Stands in for the real exercise seeder, which loads a JSON asset.
class ExerciseSeederStub extends ExerciseSeeder {
  @override
  Future<void> build() async {}
}
