import 'dart:async';
import 'dart:collection';
import 'dart:io';

import 'package:logging/logging.dart';

/// How many runs keep a file: the current one and the runs before it.
const int logRunsKept = 5;

/// The area name the user's actions are logged under.
const String actionTag = 'action';

/// How many of the user's latest actions are written under an error.
const int actionsUnderError = 10;

IOSink? _sink;
File? _latest;
StreamSubscription<LogRecord>? _subscription;
final Queue<String> _recentActions = Queue<String>();

String _fileName(int age) => switch (age) {
  0 => 'latest.log',
  1 => 'previous.log',
  _ => 'previous-$age.log',
};

/// Starts `logs/latest.log` in [folder] with [header] on top. The runs before
/// it move up one name (`previous.log`, `previous-2.log`, ...) and the oldest
/// beyond [logRunsKept] is deleted. Until this runs, nothing is written.
Future<void> openLog(Directory folder, {List<String> header = const []}) async {
  final separator = Platform.pathSeparator;
  try {
    final logs = Directory('${folder.path}${separator}logs');
    await logs.create(recursive: true);
    File named(int age) => File('${logs.path}$separator${_fileName(age)}');
    final oldest = named(logRunsKept - 1);
    if (await oldest.exists()) await oldest.delete();
    for (var age = logRunsKept - 2; age >= 0; age--) {
      final file = named(age);
      if (await file.exists()) await file.rename(named(age + 1).path);
    }
    final sink = named(0).openWrite();
    // a full disk must never take the app down with it
    sink.done.catchError((Object _) {
      _sink = null;
    });
    _sink = sink;
    _latest = named(0);
  } on FileSystemException {
    // a second window holding the file, or a read-only folder: run without
    _sink = null;
    return;
  }
  header.forEach(_sink!.writeln);
  _recentActions.clear();
  Logger.root.level = Level.ALL;
  recordStackTraceAtLevel = Level.WARNING;
  await _subscription?.cancel();
  _subscription = Logger.root.onRecord.listen(_write);
}

void _write(LogRecord record) {
  final sink = _sink;
  if (sink == null) return;
  final text = StringBuffer(_line(record));
  final error = record.error;
  if (error != null) {
    text.write(_indented(scrubLogText('${error.runtimeType}: $error')));
  }
  final stack = record.stackTrace;
  if (stack != null) text.write(_indented(scrubLogText('$stack')));
  if (record.level >= Level.SEVERE && _recentActions.isNotEmpty) {
    text.write('\n  last actions:');
    for (final action in _recentActions) {
      text.write('\n    $action');
    }
  }
  sink.writeln(text);
  if (record.loggerName == actionTag) {
    _recentActions.add(_line(record));
    while (_recentActions.length > actionsUnderError) {
      _recentActions.removeFirst();
    }
  }
}

String _line(LogRecord record) {
  final time = record.time;
  String pad(int number, [int width = 2]) =>
      number.toString().padLeft(width, '0');
  final clock =
      '${pad(time.hour)}:${pad(time.minute)}:${pad(time.second)}.'
      '${pad(time.millisecond, 3)}';
  final level = record.level.name.padRight(7);
  return '$clock $level ${record.loggerName} ${record.message}';
}

const int _lineCap = 300;

final RegExp _statementTail = RegExp(
  r'(Causing statement|parameters:).*',
  dotAll: true,
  caseSensitive: false,
);
final RegExp _quoted = RegExp(r'''(['"`]).*?\1''');
final RegExp _urlTail = RegExp(r'(https?://[^\s?#]*)[?#]\S*');
final RegExp _credential = RegExp(
  r'\b(bearer|basic)\s+\S+|\b(token|key|secret|code|password|authorization)\s*[=:]\s*\S+',
  caseSensitive: false,
);
final RegExp _homeFolder = RegExp(
  // a name can hold spaces, so it runs to the next slash
  r'''(?<=Users[\\/]|home[\\/])[^\\/\r\n:"'<>|]+''',
  caseSensitive: false,
);

/// Makes error text safe to leave in a log the user may post: the SQL that
/// failed and its values are cut, quoted text (a title can sit in it) and
/// credentials are hidden, a link keeps its address but not its query, the
/// user's folder name is hidden, and each line is cut to a fixed length.
String scrubLogText(String text) {
  final scrubbed = text
      .replaceAll(_statementTail, '')
      .replaceAllMapped(_urlTail, (match) => match[1]!)
      .replaceAll(_credential, '<hidden>')
      .replaceAll(_quoted, '<text>')
      .replaceAll(_homeFolder, '<user>');
  return scrubbed
      .split('\n')
      .map(
        (line) => line.length > _lineCap ? line.substring(0, _lineCap) : line,
      )
      .join('\n');
}

String _indented(String text) =>
    text.trimRight().split('\n').map((line) => '\n  $line').join();

/// One line: time, level, [tag] (the area), [message]. Never put a title, a
/// token or anything from the user's Drive in a message; a MAL or Konsou id is
/// fine.
void log(String tag, String message) => Logger(tag).info(message);

/// A line for something that went wrong and was handled.
void logWarning(String tag, String message) => Logger(tag).warning(message);

/// A line for something that went wrong and was not handled, with the [error]
/// and its [stack] under it and the user's latest actions under that. All but
/// the actions go through [scrubLogText], [message] too, since it can be the
/// framework's own text.
void logError(String tag, String message, [Object? error, StackTrace? stack]) =>
    Logger(tag).severe(scrubLogText(message), error, stack);

/// What this run has written so far, or null when there is no log.
Future<String?> readLog() async {
  try {
    await _sink?.flush();
    return await _latest?.readAsString();
  } on FileSystemException {
    return null;
  }
}

/// Closes the log file.
Future<void> closeLog() async {
  final sink = _sink;
  _sink = null;
  await _subscription?.cancel();
  _subscription = null;
  await sink?.close();
}
