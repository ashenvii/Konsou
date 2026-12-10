import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/data/details_database.dart';
import 'package:konsou/mal/save_details.dart';

final _earlier = DateTime.utc(2026, 11, 1);
final _now = DateTime.utc(2026, 12, 10);

// what a search asks for, less the fields a search cannot carry
const _searchFields = 'id,title,main_picture,status,mean,end_date,synopsis';
const _shortFields =
    'id,title,main_picture,status,mean,end_date,'
    'related_anime{media_type,status,start_date,num_episodes}';
const _fullFields = '$_shortFields,synopsis,pictures';

void main() {
  late Directory folder;
  late Databases databases;

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('konsou_save_details');
    databases = await openDatabases(folder);
  });

  tearDown(() async {
    await databases.close();
    folder.deleteSync(recursive: true);
  });

  Future<Detail> readRow(int malId) {
    final details = databases.details;
    return (details.select(
      details.detail,
    )..where((row) => row.providerId.equals(malId))).getSingle();
  }

  Map<String, dynamic> readJson(Detail row) =>
      jsonDecode(row.json) as Map<String, dynamic>;

  Future<void> saveFull() => saveDetails(
    databases.details,
    [
      {
        'id': 1,
        'title': 'Old title',
        'status': 'currently_airing',
        'mean': 8.1,
        'end_date': '2026-03-27',
        'synopsis': 'Old synopsis.',
        'pictures': [
          {'medium': 'p.jpg'},
        ],
        'related_anime': [
          {
            'node': {'id': 2},
            'relation_type': 'sequel',
          },
        ],
      },
    ],
    fields: _fullFields,
    savedAt: _earlier,
    isFull: true,
  );

  test('a new title is saved as answered, at the time given', () async {
    await saveDetails(
      databases.details,
      [
        {'id': 1, 'title': 'A title', 'related_anime': <Object>[]},
      ],
      fields: _shortFields,
      savedAt: _now,
    );

    final row = await readRow(1);
    expect(readJson(row), {
      'id': 1,
      'title': 'A title',
      'related_anime': <Object>[],
    });
    expect(row.fetchedAt, _now.millisecondsSinceEpoch);
    expect(row.isFull, isFalse);
  });

  test('a search over a full row refreshes what it carries and keeps the '
      'rest, the related titles included', () async {
    await saveFull();

    await saveDetails(
      databases.details,
      [
        {
          'id': 1,
          'title': 'Old title',
          'status': 'finished_airing',
          'mean': 8.9,
          'end_date': '2026-03-27',
          'synopsis': 'New synopsis.',
        },
      ],
      fields: _searchFields,
      savedAt: _now,
      keepFetchedAt: true,
    );

    final row = await readRow(1);
    final json = readJson(row);
    expect(json['status'], 'finished_airing');
    expect(json['mean'], 8.9);
    expect(json['synopsis'], 'New synopsis.');
    expect(json['related_anime'], hasLength(1));
    expect(json['pictures'], hasLength(1));
    expect(row.isFull, isTrue);
    expect(row.hasRelations, isTrue);
    // the time stays the last fetch, so the page still knows what is old
    expect(row.fetchedAt, _earlier.millisecondsSinceEpoch);
  });

  test('a search on a title not saved yet is saved at the time given, '
      'without related titles', () async {
    await saveDetails(
      databases.details,
      [
        {'id': 3, 'title': 'Found', 'status': 'finished_airing'},
      ],
      fields: _searchFields,
      savedAt: _now,
      keepFetchedAt: true,
    );

    final row = await readRow(3);
    expect(row.fetchedAt, _now.millisecondsSinceEpoch);
    expect(row.isFull, isFalse);
    expect(row.hasRelations, isFalse);
  });

  test('a short fetch over a full row stays full and keeps what only the '
      'full list asks for', () async {
    await saveFull();

    await saveDetails(
      databases.details,
      [
        {
          'id': 1,
          'title': 'Old title',
          'status': 'finished_airing',
          'related_anime': <Object>[],
        },
      ],
      fields: _shortFields,
      savedAt: _now,
    );

    final row = await readRow(1);
    final json = readJson(row);
    expect(row.isFull, isTrue);
    expect(json['pictures'], hasLength(1));
    expect(json['synopsis'], 'Old synopsis.');
    expect(json['related_anime'], isEmpty);
    expect(row.fetchedAt, _now.millisecondsSinceEpoch);
  });

  test('a field asked for and left out of the answer is cleared, since MAL '
      'leaves a key out rather than sending null', () async {
    await saveFull();

    await saveDetails(
      databases.details,
      [
        {'id': 1, 'title': 'Old title', 'status': 'currently_airing'},
      ],
      fields: _searchFields,
      savedAt: _now,
      keepFetchedAt: true,
    );

    final json = readJson(await readRow(1));
    expect(json.containsKey('mean'), isFalse);
    expect(json.containsKey('end_date'), isFalse);
    expect(json.containsKey('synopsis'), isFalse);
    expect(json['related_anime'], hasLength(1));
  });

  test(
    'a field asked for with its own sub-fields counts as asked for',
    () async {
      await saveFull();

      await saveDetails(
        databases.details,
        [
          {'id': 1, 'title': 'Old title'},
        ],
        fields: _shortFields,
        savedAt: _now,
      );

      final row = await readRow(1);
      expect(readJson(row).containsKey('related_anime'), isFalse);
      expect(row.hasRelations, isFalse);
    },
  );

  test('a page that names a title twice saves one row', () async {
    await saveDetails(
      databases.details,
      [
        {'id': 4, 'title': 'Twice'},
        {'id': 4, 'title': 'Twice'},
      ],
      fields: _searchFields,
      savedAt: _now,
      keepFetchedAt: true,
    );

    final details = databases.details;
    expect(await details.select(details.detail).get(), hasLength(1));
  });

  test('a saved answer means the page is no longer gone', () async {
    final details = databases.details;
    await details
        .into(details.gonePage)
        .insert(
          GonePageCompanion.insert(
            provider: 'mal',
            providerId: 5,
            checkedAt: 1,
          ),
        );

    await saveDetails(
      details,
      [
        {'id': 5, 'title': 'Back again'},
      ],
      fields: _searchFields,
      savedAt: _now,
      keepFetchedAt: true,
    );

    expect(await details.select(details.gonePage).get(), isEmpty);
    expect(
      await (details.select(
        details.detail,
      )..where((row) => row.providerId.equals(5))).get(),
      hasLength(1),
    );
  });
}
