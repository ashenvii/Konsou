import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/mal/saved_titles.dart';

import '../support/detail_rows.dart';
import '../support/temp_databases.dart';

void main() {
  late Databases databases;

  setUp(() async {
    databases = await openTempDatabases();
  });

  test('a title with relations is read with them', () async {
    await addTitle(
      databases,
      1,
      '2019-01-01',
      relations: [relate(2, 'sequel')],
    );

    final saved = await readSavedTitles(databases.record);

    expect(saved.keys, [1]);
    expect(saved[1]!.title.relations.map((relation) => relation.id), [2]);
  });

  test('a title that really has no relations is still read', () async {
    await addTitle(databases, 1, '2019-01-01');

    final saved = await readSavedTitles(databases.record);

    expect(saved.keys, [1]);
    expect(saved[1]!.title.relations, isEmpty);
  });

  test('a search row is not read, since it would pass for a title with '
      'no relations', () async {
    await addTitle(
      databases,
      1,
      '2019-01-01',
      relations: [relate(2, 'sequel')],
    );
    await addSearchRow(databases, 2, '2020-01-01');

    final saved = await readSavedTitles(databases.record);
    final one = await readSavedTitles(databases.record, malId: 2);

    expect(saved.keys, [1]);
    expect(one, isEmpty);
  });
}
