import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/mal/franchise_members.dart';

import '../support/detail_rows.dart';
import '../support/temp_databases.dart';

void main() {
  late Databases databases;

  setUp(() async {
    databases = await openTempDatabases();
  });

  test('a title known only from a search is in no franchise until its '
      'related titles are fetched', () async {
    await addTitle(
      databases,
      1,
      '2019-01-01',
      relations: [relate(2, 'sequel')],
    );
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
}
