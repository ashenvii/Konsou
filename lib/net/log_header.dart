/// The lines that open every log file: the app, the system it ran on and when
/// the run started.
List<String> logHeader({
  required String version,
  required String system,
  required DateTime start,
}) => [
  'Konsou $version',
  'system: $system',
  'started: ${start.toIso8601String()}',
  '',
];
