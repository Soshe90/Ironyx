import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/exercises.dart';
import '../tables/programs.dart';
import '../tables/templates.dart';

part 'program_dao.g.dart';

@DriftAccessor(
  tables: [
    ProgramsTable,
    ProgramTemplatesTable,
    TemplatesTable,
    TemplateExercisesTable,
    ExercisesTable,
  ],
)
class ProgramDao extends DatabaseAccessor<AppDatabase> with _$ProgramDaoMixin {
  ProgramDao(super.db);

  /// Watch all programs, ordered by name, each with its day count.
  Stream<List<ProgramSummary>> watchAll() {
    return customSelect(
      '''
      SELECT
        p.id AS id,
        p.name AS name,
        p.description AS description,
        p.split_type AS split_type,
        p.created_at AS created_at,
        p.updated_at AS updated_at,
        p.is_built_in AS is_built_in,
        (SELECT COUNT(*) FROM program_templates_table pt
          WHERE pt.program_id = p.id) AS day_count
      FROM programs_table p
      ORDER BY p.name ASC
      ''',
      readsFrom: {programsTable, programTemplatesTable},
    ).watch().map((rows) => rows.map((row) {
          return ProgramSummary(
            program: Program(
              id: row.read<String>('id'),
              name: row.read<String>('name'),
              description: row.readNullable<String>('description'),
              splitType: row.readNullable<String>('split_type'),
              createdAt: row.read<DateTime>('created_at'),
              updatedAt: row.read<DateTime>('updated_at'),
              isBuiltIn: row.read<bool>('is_built_in'),
            ),
            dayCount: row.read<int>('day_count'),
          );
        }).toList());
  }

  /// Watch all programs, ordered by name (full rows).
  Stream<List<Program>> watchPrograms() =>
      (select(programsTable)..orderBy([(t) => OrderingTerm.asc(t.name)]))
          .watch()
          .map((rows) => rows.map<Program>(Program.fromDrift).toList());

  /// Load one program with its ordered day-templates and each day's
  /// exercises (exercise id + name + targets).
  Future<ProgramDetail?> getDetail(String programId) async {
    final program = await (select(programsTable)
          ..where((t) => t.id.equals(programId)))
        .getSingleOrNull();
    if (program == null) return null;

    final linkRows = await (select(programTemplatesTable).join([
      innerJoin(
        templatesTable,
        templatesTable.id.equalsExp(programTemplatesTable.templateId),
      ),
    ])
          ..where(programTemplatesTable.programId.equals(programId))
          ..orderBy([OrderingTerm.asc(programTemplatesTable.orderIndex)]))
        .get();

    final days = <ProgramDay>[];
    for (final link in linkRows) {
      final linkRow = link.readTable(programTemplatesTable);
      final templateRow = link.readTable(templatesTable);

      final exerciseRows = await (select(templateExercisesTable).join([
        innerJoin(
          exercisesTable,
          exercisesTable.id.equalsExp(templateExercisesTable.exerciseId),
        ),
      ])
            ..where(templateExercisesTable.templateId.equals(templateRow.id))
            ..orderBy([OrderingTerm.asc(templateExercisesTable.orderIndex)]))
          .get();

      days.add(
        ProgramDay(
          programId: programId,
          dayName: linkRow.dayName,
          templateId: templateRow.id,
          templateName: templateRow.name,
          exercises: [
            for (final ex in exerciseRows)
              ProgramDayExercise(
                exerciseId: ex.readTable(templateExercisesTable).exerciseId,
                exerciseSlug: ex.readTable(exercisesTable).slug,
                exerciseName: ex.readTable(exercisesTable).name,
                targetSets: ex.readTable(templateExercisesTable).targetSets,
                targetReps: ex.readTable(templateExercisesTable).targetReps,
                targetRpeTimes10:
                    ex.readTable(templateExercisesTable).targetRpeTimes10,
                note: ex.readTable(templateExercisesTable).note,
                isTimeBased: ex.readTable(exercisesTable).isTimeBased,
                supersetGroupId:
                    ex.readTable(templateExercisesTable).supersetGroupId,
              ),
          ],
        ),
      );
    }

    return ProgramDetail(
      program: Program.fromDrift(program),
      days: days,
    );
  }

  /// Insert a program with its day-templates (each a template + its
  /// exercises) in a single transaction.
  Future<String> insertProgram(
    ProgramsTableCompanion program,
    List<ProgramDayInsert> days,
  ) {
    return transaction(() async {
      await into(programsTable).insert(program);
      await _insertDays(program.id.value, days);
      return program.id.value;
    });
  }

  /// Renames/updates a program's metadata and replaces its day-templates
  /// entirely with [days], in one transaction. Used by the program editor —
  /// simpler and safer than diffing individual day/exercise rows against
  /// whatever the user rearranged in the UI.
  ///
  /// Editing a built-in program converts it to a custom one. Without that,
  /// [deleteBuiltInPrograms] would silently discard the user's edits the
  /// next time the built-in seed version advances — the edit would look
  /// saved and then vanish on a later launch.
  Future<void> updateProgramWithDays(
    String programId, {
    required String name,
    String? description,
    String? splitType,
    required List<ProgramDayInsert> days,
  }) {
    return transaction(() async {
      await (update(programsTable)..where((t) => t.id.equals(programId))).write(
        ProgramsTableCompanion(
          name: Value(name),
          description: Value(description),
          splitType: Value(splitType),
          updatedAt: Value(DateTime.now().toUtc()),
          isBuiltIn: const Value(false),
        ),
      );

      final existingLinks = await (select(programTemplatesTable)
            ..where((t) => t.programId.equals(programId)))
          .get();
      for (final link in existingLinks) {
        await (delete(templatesTable)
              ..where((t) => t.id.equals(link.templateId)))
            .go();
      }

      await _insertDays(programId, days);
    });
  }

  /// Shared by [insertProgram] and [updateProgramWithDays]: inserts each
  /// day's template, its exercises, and the program↔template link.
  Future<void> _insertDays(
      String programId, List<ProgramDayInsert> days) async {
    for (final day in days) {
      final template = day.template;
      await into(templatesTable).insert(template);
      await batch(
        (b) => b.insertAll(templateExercisesTable, day.exercises),
      );
      await into(programTemplatesTable).insert(
        ProgramTemplatesTableCompanion.insert(
          id: day.id,
          programId: programId,
          templateId: template.id.value,
          dayName: day.dayName,
          orderIndex: day.orderIndex,
        ),
      );
    }
  }

  /// The names of every program currently stored. `programs_table.name` is
  /// UNIQUE, so the seeder checks this before re-inserting a built-in whose
  /// name a user-owned program may have taken over.
  Future<Set<String>> allProgramNames() async {
    final rows = await (selectOnly(programsTable)
          ..addColumns([
            programsTable.name,
          ]))
        .get();
    return rows.map((r) => r.read(programsTable.name)!).toSet();
  }

  /// Whether a program other than [exceptId] is already called [name], which
  /// the UNIQUE `programs_table.name` would refuse.
  Future<bool> isNameTaken(String name, {String? exceptId}) async {
    final query = selectOnly(programsTable)
      ..addColumns([programsTable.id])
      ..where(programsTable.name.equals(name));
    final ids = (await query.get()).map((r) => r.read(programsTable.id));
    return ids.any((String? id) => id != exceptId);
  }

  /// Deletes a program, its day links, and the day templates (with their
  /// exercises) that no other program links to, in one transaction.
  ///
  /// It said it cascaded to the templates, but the cascade runs the other
  /// way (deleting a template removes its link): every delete left the
  /// days' templates and exercise rows behind, unreachable, carried in
  /// every export. A template another program still links to stays, and
  /// so does one no program links to, which this did not create.
  Future<void> deleteProgram(String programId) {
    return transaction(() async {
      final Set<String> templateIds = (await (select(programTemplatesTable)
                ..where((t) => t.programId.equals(programId)))
              .get())
          .map((link) => link.templateId)
          .toSet();
      await (delete(programsTable)..where((t) => t.id.equals(programId))).go();
      if (templateIds.isEmpty) return;
      // The program's own links went with it, so a link left now is
      // another program's.
      await (delete(templatesTable)
            ..where(
              (t) =>
                  t.id.isIn(templateIds) &
                  t.id.isNotInQuery(
                    selectOnly(programTemplatesTable)
                      ..addColumns([programTemplatesTable.templateId]),
                  ),
            ))
          .go();
    });
  }

  /// Swaps one exercise of a built-in day for another, keeping its place and
  /// its sets. Does nothing if the user deleted the program, or edited it:
  /// an edit gives the days new template ids.
  Future<void> replaceBuiltInExercise({
    required String templateId,
    required String fromExerciseId,
    required String toExerciseId,
    required String targetReps,
  }) =>
      (update(templateExercisesTable)
            ..where(
              (t) =>
                  t.templateId.equals(templateId) &
                  t.exerciseId.equals(fromExerciseId),
            ))
          .write(
        TemplateExercisesTableCompanion(
          exerciseId: Value(toExerciseId),
          targetReps: Value(targetReps),
        ),
      );

  /// Deletes all built-in programs and their day-templates, leaving
  /// user-created programs untouched. Used by the seeder when the built-in
  /// seed version advances.
  Future<void> deleteBuiltInPrograms() {
    return transaction(() async {
      final templateIds = await (select(programTemplatesTable).join([
        innerJoin(
          programsTable,
          programsTable.id.equalsExp(programTemplatesTable.programId),
        ),
      ])
            ..where(programsTable.isBuiltIn.equals(true)))
          .get()
          .then(
            (rows) => rows
                .map((r) => r.readTable(programTemplatesTable).templateId)
                .toSet(),
          );

      for (final templateId in templateIds) {
        await (delete(templatesTable)..where((t) => t.id.equals(templateId)))
            .go();
      }
      await (delete(programsTable)..where((t) => t.isBuiltIn.equals(true)))
          .go();
    });
  }
}

/// A program plus its day count, for the list view.
class ProgramSummary {
  const ProgramSummary({required this.program, required this.dayCount});

  final Program program;
  final int dayCount;
}

/// One day (template) within a program.
class ProgramDay {
  const ProgramDay({
    required this.programId,
    required this.dayName,
    required this.templateId,
    required this.templateName,
    required this.exercises,
  });

  final String programId;
  final String dayName;
  final String templateId;
  final String templateName;
  final List<ProgramDayExercise> exercises;
}

/// One exercise row within a program day, with display fields resolved.
class ProgramDayExercise {
  const ProgramDayExercise({
    required this.exerciseId,
    required this.exerciseSlug,
    required this.exerciseName,
    required this.targetSets,
    this.targetReps,
    this.targetRpeTimes10,
    this.note,
    this.isTimeBased = false,
    this.supersetGroupId,
  });

  final String exerciseId;

  /// `ExercisesTable.slug` — the key `kExerciseNamesAr` translates by, so a
  /// display site can localize [exerciseName] without a second query.
  final String exerciseSlug;
  final String exerciseName;
  final int targetSets;
  final String? targetReps;
  final int? targetRpeTimes10;
  final String? note;

  /// Whether this exercise logs a held duration instead of reps.
  final bool isTimeBased;

  /// Superset grouping key, or null when standalone.
  final String? supersetGroupId;
}

/// The fully assembled view of one program.
class ProgramDetail {
  const ProgramDetail({required this.program, required this.days});

  final Program program;
  final List<ProgramDay> days;
}

/// Input for inserting one day of a program.
class ProgramDayInsert {
  const ProgramDayInsert({
    required this.id,
    required this.dayName,
    required this.orderIndex,
    required this.template,
    required this.exercises,
  });

  final String id;
  final String dayName;
  final int orderIndex;
  final TemplatesTableCompanion template;
  final List<TemplateExercisesTableCompanion> exercises;
}
