import 'package:drift/drift.dart';

part 'record_database.g.dart';

/// konsou.db: the user's list, the file sync keeps.
@DriftDatabase(include: {'record.drift'})
class RecordDatabase extends _$RecordDatabase {
  RecordDatabase(super.executor);

  @override
  int get schemaVersion => 4;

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
      // 4: Not interested is gone. The check still allows the word, since
      // changing it means rebuilding the table that holds the whole list
      if (from < 4) {
        await customStatement(
          "UPDATE entry SET status = 'dropped' WHERE status = 'not_interested'",
        );
      }
    },
  );

  Future<Entry?> readEntry(String entryId) => (select(
    entry,
  )..where((entry) => entry.entryId.equals(entryId))).getSingleOrNull();

  /// The MAL page [entryId] is linked to, or null.
  Future<int?> readMalId(String entryId) async {
    final row =
        await (select(entryReference)..where(
              (row) => row.entryId.equals(entryId) & row.provider.equals('mal'),
            ))
            .getSingleOrNull();
    return row?.providerId;
  }

  Future<String?> readSetting(String key) async {
    final row = await (select(
      setting,
    )..where((setting) => setting.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  /// Saves [value] under [key], changed at [time].
  Future<void> writeSetting(String key, String value, int time) => into(setting)
      .insertOnConflictUpdate(
        SettingCompanion.insert(key: key, value: value, updatedAt: Value(time)),
      );

  /// Forgets [key]. Only for one that stays on this device: a synced one would
  /// come back.
  Future<void> removeSetting(String key) =>
      (delete(setting)..where((setting) => setting.key.equals(key))).go();
}
