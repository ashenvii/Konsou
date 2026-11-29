import 'package:drift/drift.dart';

part 'record_database.g.dart';

/// konsou.db: the user's list, the file sync keeps.
@DriftDatabase(include: {'record.drift'})
class RecordDatabase extends _$RecordDatabase {
  RecordDatabase(super.executor);

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (migrator, from, to) async {
      // 2: the alert type check gained earlier_unmarked
      if (from < 2) await migrator.alterTable(TableMigration(alert));
      // 3: finished watches and alerts taken back are kept for sync
      if (from < 3) {
        await migrator.createTable(completionRemoval);
        await migrator.createTable(alertRemoval);
      }
    },
  );

  Future<String?> readSetting(String key) async {
    final row = await (select(
      setting,
    )..where((setting) => setting.key.equals(key))).getSingleOrNull();
    return row?.value;
  }
}
