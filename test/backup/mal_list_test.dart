import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/backup/list_file_refused.dart';
import 'package:konsou/backup/mal_list.dart';
import 'package:konsou/library/entry_status.dart';

String buildFile(List<Map<String, Object>> titles, {String item = 'anime'}) {
  final items = [
    for (final fields in titles)
      '<$item>${[for (final MapEntry(:key, :value) in fields.entries) '<$key>$value</$key>'].join()}</$item>',
  ].join('\n');
  return '<?xml version="1.0" encoding="UTF-8" ?>\n'
      '<!-- <anime>not a title</anime> -->\n'
      '<myanimelist><myinfo><user_name>tester</user_name></myinfo>\n'
      '$items</myanimelist>';
}

MalTitle readOne(Map<String, Object> fields) =>
    readMalList(buildFile([fields])).titles.single;

Matcher refusedAs(RefusedFile reason) => throwsA(
  isA<ListFileRefused>().having((error) => error.reason, 'reason', reason),
);

void main() {
  test('a finished title comes in with every field', () {
    final title = readOne({
      'series_animedb_id': 1535,
      'series_title': '<![CDATA[Death Note & <more>]]>',
      'series_episodes': 37,
      'my_watched_episodes': 37,
      'my_start_date': '2023-04-02',
      'my_finish_date': '2023-05-11',
      'my_score': 9,
      'my_status': 'Completed',
      'my_comments': '<![CDATA[has </anime> in it]]>',
      'my_times_watched': 2,
      'my_rewatching': 0,
    });
    expect(title.malId, 1535);
    expect(title.name, 'Death Note & <more>');
    expect(title.status, EntryStatus.completed);
    expect(title.totalEpisodes, 37);
    expect(title.episodesWatched, 37);
    expect(title.score, 9);
    expect(title.startedAt, DateTime(2023, 4, 2, 12));
    expect(title.finishedAt, DateTime(2023, 5, 11, 12));
    expect(title.finishIsExact, isTrue);
    expect(title.rewatches, 2);
    expect(title.notes, 'has </anime> in it');
  });

  test("MAL's status words are read however they are spelled", () {
    const words = {
      'Watching': EntryStatus.watching,
      'Completed': EntryStatus.completed,
      'On-Hold': EntryStatus.onHold,
      'On Hold': EntryStatus.onHold,
      'Dropped': EntryStatus.dropped,
      'Plan to Watch': EntryStatus.planned,
      'plantowatch': EntryStatus.planned,
    };
    for (final MapEntry(key: word, value: status) in words.entries) {
      final title = readOne({'series_animedb_id': 1, 'my_status': word});
      expect(title.status, status, reason: word);
    }
  });

  test('zero and empty mean not known', () {
    final title = readOne({
      'series_animedb_id': 1,
      'series_title': '',
      'series_episodes': 0,
      'my_status': 'Watching',
      'my_score': 0,
      'my_start_date': '0000-00-00',
      'my_finish_date': '0000-00-00',
      'my_comments': '<![CDATA[]]>',
    });
    expect(title.name, 'MyAnimeList 1');
    expect(title.totalEpisodes, isNull);
    expect(title.score, isNull);
    expect(title.startedAt, isNull);
    expect(title.finishedAt, isNull);
    expect(title.notes, isNull);
  });

  test('a finish date without a day is not exact', () {
    final title = readOne({
      'series_animedb_id': 1,
      'my_status': 'Completed',
      'my_finish_date': '2012-07-00',
    });
    expect(title.finishedAt, DateTime(2012, 7, 1, 12));
    expect(title.finishIsExact, isFalse);
  });

  test('a rewatch counts the episodes of this run', () {
    MalTitle rewatch(int watched, int episode) => readOne({
      'series_animedb_id': 1,
      'series_episodes': 12,
      'my_status': 'Completed',
      'my_rewatching': 1,
      'my_watched_episodes': watched,
      'my_rewatching_ep': episode,
    });
    expect(rewatch(12, 4).status, EntryStatus.rewatching);
    expect(rewatch(12, 4).episodesWatched, 4);
    expect(rewatch(4, 0).episodesWatched, 4);
    expect(rewatch(12, 0).episodesWatched, 0);
  });

  test('a silly rewatch count stops at 999', () {
    final title = readOne({
      'series_animedb_id': 1,
      'my_status': 'Completed',
      'my_times_watched': 999999999,
    });
    expect(title.rewatches, 999);
  });

  test('titles it cannot use are counted, a repeated one is read once', () {
    final list = readMalList(
      buildFile([
        {'series_animedb_id': 0, 'my_status': 'Watching'},
        {'series_animedb_id': 2, 'my_status': 'Some New Bucket'},
        {'series_animedb_id': 3, 'my_status': 'Watching'},
        {'series_animedb_id': 3, 'my_status': 'Dropped'},
      ]),
    );
    expect(list.unread, 2);
    expect(list.titles.single.status, EntryStatus.watching);
  });

  test('an empty list is a list', () {
    expect(readMalList(buildFile([])).titles, isEmpty);
  });

  test('a file that is not an anime list is refused with the reason', () {
    expect(
      () => readMalList('<html><body>nope</body></html>'),
      refusedAs(RefusedFile.notAList),
    );
    expect(
      () => readMalList(
        buildFile([
          {'manga_mangadb_id': 1},
        ], item: 'manga'),
      ),
      refusedAs(RefusedFile.mangaList),
    );
    final whole = buildFile([
      {'series_animedb_id': 1, 'my_status': 'Watching'},
    ]);
    expect(
      () => readMalList(whole.substring(0, whole.length - 20)),
      refusedAs(RefusedFile.cutOff),
    );
  });

  test('a written list reads back the same', () {
    final titles = [
      MalTitle(
        malId: 1,
        name: 'A ]]> B & <C> \u{1F600}',
        status: EntryStatus.rewatching,
        totalEpisodes: 12,
        episodesWatched: 3,
        score: 10,
        startedAt: DateTime(2020, 2, 29, 12),
        finishedAt: DateTime(2020, 3, 1, 12),
        rewatches: 2,
        notes: 'line one\nline two\u0007',
      ),
      for (final (index, status) in EntryStatus.values.indexed)
        MalTitle(malId: 10 + index, name: status.label, status: status),
    ];
    final list = readMalList(writeMalList(titles));
    expect(list.unread, 0);
    expect(list.titles, hasLength(titles.length));
    for (final (index, title) in list.titles.indexed) {
      final wanted = titles[index];
      expect(title.malId, wanted.malId);
      expect(title.name, wanted.name);
      expect(title.status, wanted.status);
      expect(title.totalEpisodes, wanted.totalEpisodes);
      expect(title.episodesWatched, wanted.episodesWatched);
      expect(title.score, wanted.score);
      expect(title.startedAt, wanted.startedAt);
      expect(title.finishedAt, wanted.finishedAt);
      expect(title.rewatches, wanted.rewatches);
    }
    expect(list.titles.first.notes, 'line one\nline two');
  });
}
