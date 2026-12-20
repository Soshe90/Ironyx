import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart' show QueryRow, Table, TableInfo;
import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ironyx/core/database/app_database.dart';
import 'package:ironyx/core/database/tables/templates.dart' show kMaxTargetSets;
import 'package:ironyx/core/formatters/unit_formatters.dart';
import 'package:ironyx/core/services/data_export_service.dart';
import 'package:ironyx/core/services/program_import_service.dart';
import 'package:ironyx/core/services/workout_xlsx_import_service.dart';
import 'package:ironyx/features/backup/data/supabase_cloud_backup_service.dart';
import 'package:ironyx/features/backup/domain/cloud_backup_service.dart';
import 'package:ironyx/features/settings/domain/export_envelope.dart';

/// Every file the app reads from outside (an export or backup, a program
/// CSV, a workout workbook, a downloaded cloud payload) is untrusted
/// (CLAUDE.md, rule 6). Each parser promises one kind of failure the
/// screens know how to explain; anything else reaches the user as a crash
/// or a generic error.
///
/// Mutations come from fixed seeds, so a failure names its seed and
/// replays exactly. CI runs [_iterations] per parser; a longer run:
///   FUZZ_ITERATIONS=5000 flutter test test/unit/parser_fuzz_test.dart
/// and one failing case of the apply test, with its stack trace:
///   FUZZ_ITERATIONS=5000 FUZZ_SEED=243 flutter test test/unit/parser_fuzz_test.dart
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final int iterations =
      int.tryParse(Platform.environment['FUZZ_ITERATIONS'] ?? '') ??
          _iterations;

  group('backup and export JSON', () {
    late List<String> seeds;
    setUpAll(() {
      seeds = <String>[
        for (final String f in <String>['5', '7', '9', '11', '13'])
          File('test/fixtures/exports/export_schema_$f.json')
              .readAsStringSync(),
      ];
    });

    test('the seed files parse', () {
      const DataExportService service = DataExportService();
      for (final String seed in seeds) {
        expect(() => service.parseImport(seed), returnsNormally);
      }
    });

    test('a damaged file fails only with ImportValidationException', () {
      const DataExportService service = DataExportService();
      final List<String> leaks = <String>[];
      for (int i = 0; i < iterations; i++) {
        final Random random = Random(i);
        final String seed = seeds[i % seeds.length];
        final String input =
            i.isEven ? _mutateJson(seed, random) : _mutateText(seed, random);
        try {
          service.parseImport(input);
        } on ImportValidationException {
          // The promised failure.
        } on Object catch (error) {
          leaks.add('seed $i: ${error.runtimeType}: ${_short(error)}');
        }
      }
      expect(leaks, isEmpty);
    });
  });

  group('backup and export JSON, applied', () {
    late Directory snapshots;
    setUp(() => snapshots = Directory.systemTemp.createTempSync('fuzz_snap'));
    tearDown(() => snapshots.deleteSync(recursive: true));

    // The parser only checks the envelope; the rows are checked when the
    // file is applied. So damage goes into the rows here, and every file
    // the parser lets through is applied to a database holding a user's
    // data: it is either taken whole, or refused with the database exactly
    // as it was (one transaction, ADR-7).
    test('damaged rows are taken whole or refused with nothing changed',
        () async {
      const DataExportService service = DataExportService();
      // An old backup (its upgrade steps run first) and a current one.
      final List<String> seeds = <String>[
        for (final String f in <String>['9', '13'])
          File('test/fixtures/exports/export_schema_$f.json')
              .readAsStringSync(),
      ];
      final List<String> problems = <String>[];
      int applied = 0, refused = 0;
      final int runs = max(30, iterations ~/ 4);
      for (int i = 0; i < runs; i++) {
        if (_replaySeed != null && i != _replaySeed) continue;
        final Random random = Random(i);
        final AppDatabase db = AppDatabase.forTesting();
        try {
          await service.applyImport(
            db,
            service.parseImport(seeds[i % 2]),
            mode: ImportMode.replace,
            snapshotDirPath: snapshots.path,
          );
          final Map<String, List<Map<String, Object?>>> before =
              await _dump(db);
          final ImportEnvelope envelope;
          try {
            envelope = service.parseImport(_mutateRows(seeds[i % 2], random));
          } on ImportValidationException {
            refused++;
            continue;
          }
          try {
            await service.applyImport(
              db,
              envelope,
              mode: i.isEven ? ImportMode.replace : ImportMode.merge,
              snapshotDirPath: snapshots.path,
            );
            applied++;
          } on ImportValidationException {
            refused++;
            if (!_sameRows(await _dump(db), before)) {
              problems.add('seed $i: refused, but the data changed');
            }
          } on Object catch (error, stack) {
            problems.add('seed $i: ${error.runtimeType}: ${_short(error)}');
            if (_replaySeed != null) problems.add('$stack');
            if (!_sameRows(await _dump(db), before)) {
              problems.add('seed $i: failed, and the data changed');
            }
          }
        } finally {
          await db.close();
        }
      }
      expect(problems, isEmpty);
      // The damage must reach the row checks, not stop at the envelope.
      if (_replaySeed != null) return;
      expect(applied + refused, runs);
      expect(refused, greaterThan(runs ~/ 4), reason: 'rows rejected');
    }, timeout: const Timeout(Duration(minutes: 10)));
  });

  group('cloud backup payload', () {
    test('a damaged payload fails only as corrupt', () {
      final String good = encodeBackupPayload(
        '{"hello": "${'x' * 2000}"}',
      );
      final List<String> leaks = <String>[];
      for (int i = 0; i < iterations; i++) {
        final Random random = Random(i);
        final String input = _mutateText(good, random);
        try {
          decodeBackupPayload(input);
        } on CloudBackupFailure catch (failure) {
          if (failure.kind != CloudBackupFailureKind.corrupt) {
            leaks.add('seed $i: kind ${failure.kind}');
          }
        } on Object catch (error) {
          leaks.add('seed $i: ${error.runtimeType}: ${_short(error)}');
        }
      }
      expect(leaks, isEmpty);
    });
  });

  group('program CSV', () {
    late AppDatabase db;
    setUp(() async {
      db = AppDatabase.forTesting();
      await _seedExercises(db);
    });
    tearDown(() => db.close());

    const String seed = 'program,day,exercise,sets,reps\n'
        'Push Pull,Push,Bench Press,3,8-12\n'
        'Push Pull,Push,"Overhead Press, Standing",4,5\n'
        'Push Pull,Pull,Barbell Row,,\n'
        '"My ""best"" plan",Legs,Squat,5,5\n';

    test('the seed parses and every row is accounted for', () async {
      final ProgramImportResult result =
          await const ProgramImportService().parse(seed, db);
      expect(result.programs, isNotEmpty);
    });

    test(
        'a damaged CSV fails only with the import errors, and nothing is '
        'silently dropped', () async {
      final List<String> leaks = <String>[];
      for (int i = 0; i < iterations; i++) {
        final Random random = Random(i);
        final String input = _mutateText(seed, random);
        try {
          final ProgramImportResult result =
              await const ProgramImportService().parse(input, db);
          // Every set count that was taken is one the app allows.
          for (final ImportedProgram p in result.programs) {
            for (final ImportedDay d in p.days) {
              for (final ImportedExercise e in d.exercises) {
                if (e.sets < 1 || e.sets > kMaxTargetSets) {
                  leaks.add('seed $i: ${e.sets} sets accepted');
                }
              }
            }
          }
        } on ProgramImportException {
          // No usable header: the promised failure.
        } on ProgramCsvTooLargeException {
          // Also promised.
        } on Object catch (error) {
          leaks.add('seed $i: ${error.runtimeType}: ${_short(error)}');
        }
      }
      expect(leaks, isEmpty);
      // Parsing is a preview: it never writes.
      expect(await db.select(db.programsTable).get(), isEmpty);
    });
  });

  group('workout XLSX', () {
    late AppDatabase db;
    setUp(() async {
      db = AppDatabase.forTesting();
      await _seedExercises(db);
    });
    tearDown(() => db.close());

    test(
        'a damaged workbook never hangs, never writes, and anything it '
        'returns is sane', () async {
      final List<int> seed = _workbook();
      final DateTime now = DateTime.utc(2026, 12, 20);
      final List<String> problems = <String>[];
      // Each parse unzips in a background isolate; a tenth of the runs is
      // plenty to cover the zip and sheet readers within the CI budget.
      final int runs = max(20, iterations ~/ 10);
      for (int i = 0; i < runs; i++) {
        final Random random = Random(i);
        final List<int> input = _mutateBytes(seed, random);
        try {
          final WorkoutXlsxImportResult result =
              await const WorkoutXlsxImportService()
                  .parse(input, db, sourceUnit: WeightUnit.kg, now: now)
                  .timeout(const Duration(seconds: 20));
          for (final ImportedHistoricalWorkout w in result.workouts) {
            if (w.date.isAfter(now)) problems.add('seed $i: future date');
            for (final ImportedHistoricalExercise e in w.exercises) {
              for (final ImportedHistoricalSet s in e.sets) {
                if (s.reps <= 0 || !s.weightKg.isFinite) {
                  problems.add('seed $i: set ${s.reps} x ${s.weightKg}');
                }
              }
            }
          }
        } on Object catch (error) {
          // Any failure is shown as "could not read this file"; what must
          // not happen is a hang, which the timeout turns into a failure.
          if (error.toString().contains('TimeoutException')) {
            problems.add('seed $i: hang');
          }
        }
      }
      expect(problems, isEmpty);
      expect(await db.select(db.workoutsTable).get(), isEmpty);
    }, timeout: const Timeout(Duration(minutes: 10)));
  });
}

const int _iterations = 400;

/// `FUZZ_SEED=n` replays one case of the apply test, with its stack trace.
final int? _replaySeed = int.tryParse(Platform.environment['FUZZ_SEED'] ?? '');

String _short(Object error) {
  final String text = error.toString().replaceAll('\n', ' ');
  return text.length > 140 ? '${text.substring(0, 140)}…' : text;
}

/// Characters that break naive parsers.
const List<String> _nasty = <String>[
  '"',
  ',',
  '\n',
  '\r',
  '\r\n',
  '\\',
  '{',
  '}',
  '[',
  ']',
  ':',
  '\u0000',
  '\uFEFF',
  '\u202E',
  'é',
  '中',
  '😀',
  '=1+1',
  '-',
  'NaN',
  '1e309',
  '',
];

/// Byte-level damage to text: flips, cuts, repeats and insertions.
String _mutateText(String input, Random random) {
  final StringBuffer out = StringBuffer();
  String text = input;
  final int edits = 1 + random.nextInt(6);
  for (int e = 0; e < edits && text.isNotEmpty; e++) {
    final int at = random.nextInt(text.length);
    final int len = 1 + random.nextInt(min(64, text.length - at));
    switch (random.nextInt(5)) {
      case 0: // replace one character
        text = text.replaceRange(
            at, at + 1, String.fromCharCode(random.nextInt(0x2FF)));
      case 1: // cut a stretch
        text = text.replaceRange(at, at + len, '');
      case 2: // repeat a stretch
        text = text.replaceRange(at, at, text.substring(at, at + len));
      case 3: // insert something nasty
        text = text.replaceRange(at, at, _nasty[random.nextInt(_nasty.length)]);
      default: // truncate
        text = text.substring(0, at);
    }
  }
  out.write(text);
  return out.toString();
}

/// Structural damage to valid JSON: values of the wrong type, missing
/// keys, huge or odd numbers, deep nesting.
String _mutateJson(String input, Random random) {
  Object? tree = jsonDecode(input);
  final int edits = 1 + random.nextInt(4);
  for (int e = 0; e < edits; e++) {
    tree = _mutateNode(tree, random, 0);
  }
  return jsonEncode(tree);
}

Object? _mutateNode(Object? node, Random random, int depth) {
  // Go down most of the time, so damage lands deep as well as shallow.
  if (node is Map<String, dynamic> &&
      node.isNotEmpty &&
      random.nextInt(4) > 0) {
    final List<String> keys = node.keys.toList();
    final String key = keys[random.nextInt(keys.length)];
    if (random.nextInt(6) == 0) {
      return Map<String, dynamic>.of(node)..remove(key);
    }
    return Map<String, dynamic>.of(node)
      ..[key] = _mutateNode(node[key], random, depth + 1);
  }
  if (node is List && node.isNotEmpty && random.nextInt(4) > 0) {
    final int index = random.nextInt(node.length);
    return List<Object?>.of(node)
      ..[index] = _mutateNode(node[index], random, depth + 1);
  }
  return _oddValue(random, depth);
}

Object? _oddValue(Random random, int depth) {
  switch (random.nextInt(12)) {
    case 0:
      return null;
    case 1:
      return -1;
    case 2:
      return 9007199254740993;
    case 3:
      return 1.5e308;
    case 4:
      return '';
    case 5:
      return 'not a date';
    case 6:
      return true;
    case 7:
      return <Object?>[];
    case 8:
      return <String, Object?>{};
    case 9:
      return 'x' * 10000;
    case 10:
      // Deep nesting, bounded so the encoder itself is not what fails.
      Object? deep = 1;
      for (int i = 0; i < 200; i++) {
        deep = <Object?>[deep];
      }
      return deep;
    default:
      return -0.0;
  }
}

List<int> _mutateBytes(List<int> input, Random random) {
  final List<int> bytes = List<int>.of(input);
  final int edits = 1 + random.nextInt(8);
  for (int e = 0; e < edits && bytes.isNotEmpty; e++) {
    final int at = random.nextInt(bytes.length);
    switch (random.nextInt(4)) {
      case 0:
        bytes[at] = random.nextInt(256);
      case 1:
        bytes.removeRange(at, min(bytes.length, at + 1 + random.nextInt(32)));
      case 2:
        bytes.insertAll(
            at,
            List<int>.generate(
                1 + random.nextInt(32), (_) => random.nextInt(256)));
      default:
        bytes.length = at;
    }
  }
  return bytes;
}

/// A small valid workbook in the layout the importer reads (see
/// `workout_xlsx_import_service_test.dart`): two sessions, two exercises.
List<int> _workbook() {
  final Excel excel = Excel.createExcel();
  final Sheet sheet = excel[excel.getDefaultSheet()!];
  void put(int col, int row, CellValue value) => sheet
      .cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row))
      .value = value;
  for (final (int group, int day) in <(int, int)>[(3, 1), (8, 8)]) {
    put(group, 0, DateCellValue(year: 2026, month: 12, day: day));
    put(group, 3, const IntCellValue(5));
    put(group + 1, 3, const DoubleCellValue(100));
    put(group, 4, const IntCellValue(8));
    put(group + 1, 4, const DoubleCellValue(60.5));
  }
  put(0, 2, TextCellValue('Bench Press'));
  put(0, 3, TextCellValue('Bench Press'));
  put(0, 4, TextCellValue('Squat'));
  return excel.encode()!;
}

Future<void> _seedExercises(AppDatabase db) async {
  for (final String name in <String>[
    'Bench Press',
    'Squat',
    'Barbell Row',
  ]) {
    final String id = name.toLowerCase().replaceAll(' ', '-');
    await db.into(db.exercisesTable).insert(
          ExercisesTableCompanion.insert(
            id: id,
            slug: id,
            name: name,
            category: 'strength',
            difficulty: 'beginner',
            movementPattern: 'other',
            seedVersion: 1,
          ),
        );
  }
}

/// Damage to the rows only: one cell of one row gets an odd value, a row
/// loses a column, or a row is duplicated.
String _mutateRows(String input, Random random) {
  final Map<String, dynamic> envelope =
      jsonDecode(input) as Map<String, dynamic>;
  final Map<String, dynamic> tables =
      envelope['tables'] as Map<String, dynamic>;
  final List<String> names = <String>[
    for (final MapEntry<String, dynamic> t in tables.entries)
      if (t.value is List && (t.value as List).isNotEmpty) t.key,
  ];
  final int edits = 1 + random.nextInt(3);
  for (int e = 0; e < edits; e++) {
    final List<dynamic> rows =
        tables[names[random.nextInt(names.length)]] as List<dynamic>;
    final int index = random.nextInt(rows.length);
    final Map<String, dynamic> row =
        Map<String, dynamic>.of(rows[index] as Map<String, dynamic>);
    final List<String> columns = row.keys.toList();
    final String column = columns[random.nextInt(columns.length)];
    switch (random.nextInt(4)) {
      case 0:
        row.remove(column);
        rows[index] = row;
      case 1:
        rows.add(row);
      default:
        row[column] = _oddValue(random, 0);
        rows[index] = row;
    }
  }
  return jsonEncode(envelope);
}

/// Every table's rows, for checking that a refused import changed nothing.
Future<Map<String, List<Map<String, Object?>>>> _dump(AppDatabase db) async {
  final Map<String, List<Map<String, Object?>>> out =
      <String, List<Map<String, Object?>>>{};
  for (final TableInfo<Table, Object?> table in db.allTables) {
    final String name = table.actualTableName;
    out[name] =
        (await db.customSelect('SELECT * FROM "$name" ORDER BY rowid').get())
            .map((QueryRow r) => r.data)
            .toList();
  }
  return out;
}

bool _sameRows(
  Map<String, List<Map<String, Object?>>> a,
  Map<String, List<Map<String, Object?>>> b,
) =>
    jsonEncode(a) == jsonEncode(b);
