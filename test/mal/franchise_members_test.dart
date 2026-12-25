import 'package:drift/drift.dart' hide isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/data/record_database.dart';
import 'package:konsou/mal/franchise_members.dart';

import '../support/detail_rows.dart';
import '../support/temp_databases.dart';

/// Counts the reads made on the test's own isolate.
class _WatchedRecord extends RecordDatabase {
  _WatchedRecord(super.executor);

  var reads = 0;

  @override
  Selectable<QueryRow> customSelect(
    String query, {
    List<Variable> variables = const [],
    Set<ResultSetImplementation> readsFrom = const {},
  }) {
    if (query.contains('details.detail')) reads++;
    return super.customSelect(
      query,
      variables: variables,
      readsFrom: readsFrom,
    );
  }
}

void main() {
  late Databases databases;

  setUp(() async {
    databases = await openTempDatabases();
  });

  test('a title known only from a search is in no franchise until its '
      'related titles are fetched', () async {
    await addStory(databases, sequel: Sequel.unsaved);
    await addTitle(
      databases,
      2,
      '2020-01-01',
      relations: [relate(1, 'prequel'), relate(3, 'sequel')],
    );
    await addSearchRow(databases, 3, '2021-01-01');

    final franchise = await readFranchiseMembers(databases.record, 1);

    expect([for (final title in franchise!.members) title.id], [1, 2]);
    expect(await readFranchiseMembers(databases.record, 3), isNull);
  });

  test('the saved titles are not read on the screen\'s isolate', () async {
    await addStory(databases, sequel: Sequel.unsaved);
    final record = _WatchedRecord(databases.record.executor);

    expect((await readSavedFranchises(record)).saved, hasLength(1));

    expect(record.reads, 0);
  });
}
