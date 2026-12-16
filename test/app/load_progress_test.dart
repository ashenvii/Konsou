import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/load_progress.dart';
import 'package:konsou/data/databases.dart';

import '../support/detail_rows.dart';
import '../support/temp_databases.dart';

void main() {
  late Databases databases;

  setUp(() async {
    databases = await openTempDatabases();
  });

  test('a title only a search saved is not counted as loaded', () async {
    await addEntry(
      databases,
      'searched',
      malId: 1,
      status: 'plan_to_watch',
      changedAt: 5,
    );
    await addEntry(
      databases,
      'fetched',
      malId: 2,
      status: 'plan_to_watch',
      changedAt: 5,
    );
    await addSearchRow(databases, 1, '2020-01-01');
    await addTitle(databases, 2, '2021-01-01');

    final counts = await readLoadCounts(databases);

    expect(counts.details, (done: 1, total: 2));
  });
}
