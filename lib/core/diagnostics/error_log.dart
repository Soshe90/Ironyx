import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// One error, as the log keeps it: enough to tell what failed and where,
/// and nothing that identifies the person.
class ErrorLogEntry {
  const ErrorLogEntry({
    required this.at,
    required this.context,
    required this.type,
    required this.message,
    this.frame,
  });

  factory ErrorLogEntry.fromJson(Map<String, Object?> json) => ErrorLogEntry(
        at: DateTime.parse(json['at']! as String),
        context: json['context'] as String?,
        type: json['type']! as String,
        message: json['message']! as String,
        frame: json['frame'] as String?,
      );

  final DateTime at;
  final String? context;
  final String type;
  final String message;

  /// The first stack frame in the app's own code, if there was one.
  final String? frame;

  Map<String, Object?> toJson() => <String, Object?>{
        'at': at.toIso8601String(),
        'context': context,
        'type': type,
        'message': message,
        'frame': frame,
      };
}

/// The last [capacity] errors on this phone, kept so that a release build
/// is not blind: until 2026-12-21 `reportError` printed in debug builds and
/// dropped everything otherwise, so a failure on a user's phone left no
/// trace at all.
///
/// Nothing here leaves the phone by itself. Settings, About, "Copy
/// diagnostics" puts [report] on the clipboard, for the user to paste into
/// an email if they choose (decided 2026-12-21 over a crash-reporting
/// service, which would be a new flow of data to a third party).
///
/// What is stored is scrubbed: the error's type, the first line of its
/// message cut to [maxMessageLength] with email addresses masked (an auth
/// error can carry one), the context it was reported under, and the first
/// frame in the app's own code. Never workout data.
///
/// Kept in the preferences the app already has, so it survives the crash
/// that ends a run. Writes are queued and never throw: the log of errors
/// must not become a source of them.
class ErrorLog {
  ErrorLog(this._prefs, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now {
    final String? stored = _prefs.getString(prefsKey);
    if (stored == null) return;
    try {
      for (final Object? item in jsonDecode(stored) as List<Object?>) {
        _entries.add(ErrorLogEntry.fromJson(item! as Map<String, Object?>));
      }
    } on Object {
      // A damaged log is dropped, not repaired.
      _entries.clear();
    }
  }

  static const String prefsKey = 'diagnostics_error_log';
  static const int capacity = 200;
  static const int maxMessageLength = 300;

  /// The log `reportError` writes to, set once in `main`. Null in tests
  /// and before start-up, when recording is skipped.
  static ErrorLog? instance;

  final SharedPreferences _prefs;
  final DateTime Function() _clock;
  final List<ErrorLogEntry> _entries = <ErrorLogEntry>[];
  Future<void> _writing = Future<void>.value();

  List<ErrorLogEntry> get entries => List<ErrorLogEntry>.unmodifiable(_entries);

  void record(Object error, StackTrace? stackTrace, {String? context}) {
    try {
      _entries.add(
        ErrorLogEntry(
          at: _clock().toUtc(),
          context: context,
          type: error.runtimeType.toString(),
          message: scrub(_firstLine(error)),
          frame: _appFrame(stackTrace),
        ),
      );
      if (_entries.length > capacity) {
        _entries.removeRange(0, _entries.length - capacity);
      }
      final String json = jsonEncode(
          <Object?>[for (final ErrorLogEntry e in _entries) e.toJson()]);
      _writing = _writing
          .then((_) => _prefs.setString(prefsKey, json))
          .then((_) {}, onError: (Object _) {});
    } on Object {
      // Recording must never throw into the code that was reporting.
    }
  }

  /// Waits for queued writes; for tests.
  Future<void> flush() => _writing;

  Future<void> clear() async {
    _entries.clear();
    await _prefs.remove(prefsKey);
  }

  /// The text "Copy diagnostics" copies: a header the caller writes (app
  /// and system versions), then the errors, newest first.
  String report({required String header}) {
    final StringBuffer out = StringBuffer(header.trimRight())..writeln();
    if (_entries.isEmpty) {
      out.writeln('No errors recorded.');
      return out.toString();
    }
    out.writeln('${_entries.length} error(s), newest first:');
    for (final ErrorLogEntry e in _entries.reversed) {
      out
        ..writeln()
        ..writeln('${e.at.toIso8601String()}'
            '${e.context == null ? '' : ' [${e.context}]'} ${e.type}')
        ..writeln('  ${e.message}');
      if (e.frame != null) out.writeln('  at ${e.frame}');
    }
    return out.toString();
  }

  static final RegExp _email =
      RegExp(r'[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}');

  /// One line, email addresses masked, cut to [maxMessageLength].
  static String scrub(String text) {
    final String masked = text.replaceAll(_email, '<email>');
    return masked.length <= maxMessageLength
        ? masked
        : '${masked.substring(0, maxMessageLength)}…';
  }

  static String _firstLine(Object error) {
    String text;
    try {
      text = error.toString();
    } on Object {
      text = '(message could not be read)';
    }
    final int newline = text.indexOf('\n');
    return newline < 0 ? text : text.substring(0, newline);
  }

  static String? _appFrame(StackTrace? stackTrace) {
    if (stackTrace == null) return null;
    for (final String line in stackTrace.toString().split('\n')) {
      if (line.contains('package:ironyx/')) {
        final int at = line.indexOf('package:ironyx/');
        final String frame = line.substring(at).trim();
        return frame.endsWith(')')
            ? frame.substring(0, frame.length - 1)
            : frame;
      }
    }
    return null;
  }
}
