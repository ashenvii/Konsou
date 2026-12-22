import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/detail/missing_info.dart';
import 'package:konsou/detail/title_details.dart';

TitleDetails _title({
  String airing = 'finished_airing',
  String type = 'tv',
  int? scoredBy = 12,
  double? score,
  String? rating,
  int? listUsers = 40,
  ListCounts? counts,
  bool isFull = true,
}) => TitleDetails(
  malId: 1,
  name: 'A',
  isFull: isFull,
  fetchedAt: 0,
  airingStatus: airing,
  mediaType: type,
  scoredBy: scoredBy,
  score: score,
  rating: rating,
  listUsers: listUsers,
  listCounts: counts,
);

const _nobodyDone = ListCounts(
  watching: 3,
  completed: 0,
  onHold: 0,
  dropped: 0,
  planned: 9,
);

void main() {
  const loaded = DetailsLoad.loaded;

  test('no score says few votes only when MAL counted them', () {
    expect(explainNoScore(_title(), loaded).reason, 'Too few votes');
    expect(
      explainNoScore(_title(scoredBy: null), loaded).reason,
      'MyAnimeList has none yet',
    );
    expect(
      explainNoScore(_title(airing: 'not_yet_aired'), loaded).reason,
      'Not aired yet',
    );
    expect(explainNoScore(_title(scoredBy: null), DetailsLoad.offline), (
      word: 'Not loaded',
      reason: 'You are offline',
    ));
  });

  test('no rank tells the titles MAL never ranks from the rest', () {
    String why(TitleDetails title, [DetailsLoad load = loaded]) =>
        explainNoRank(title, load).reason;
    expect(why(_title(score: 6.4, rating: 'rx')), 'Adult titles are left out');
    expect(why(_title(score: 7, type: 'music')), 'Music videos are left out');
    expect(why(_title()), 'Too few votes');
    expect(why(_title(score: 7)), 'MyAnimeList has none yet');
    expect(
      why(_title(score: 7, isFull: false), DetailsLoad.unreachable),
      "Can't reach MyAnimeList",
    );
  });

  test('nobody finished it is told apart from no counts', () {
    expect(
      explainNoFinish(
        _title(airing: 'currently_airing', counts: _nobodyDone),
        loaded,
      ),
      (word: 'Nobody yet', reason: 'Still airing'),
    );
    expect(
      explainNoFinish(_title(counts: _nobodyDone), loaded).reason,
      'None on MyAnimeList',
    );
    expect(
      explainNoFinish(_title(), loaded).reason,
      'MyAnimeList has none yet',
    );
  });

  test('one line names the missing facts, none while they load', () {
    final title = _title();
    const names =
        'episodes, air dates, season, duration, studios, source, rating and '
        'genres.';
    expect(
      describeMissingFacts(title, loaded),
      'Not on MyAnimeList yet: $names',
    );
    expect(
      describeMissingFacts(title, DetailsLoad.offline),
      'Not loaded, you are offline: $names',
    );
    expect(describeMissingFacts(title, DetailsLoad.loading), isNull);
  });

  test('one line names the empty sections, never Manga', () {
    final title = _title(counts: _nobodyDone);
    expect(
      describeEmptySections(title, loaded, hidden: false),
      'MyAnimeList has no synopsis, trailers, pictures, music or '
      'recommendations for this title.',
    );
    expect(
      describeEmptySections(title, loaded, hidden: true),
      isNot(contains('pictures')),
    );
    expect(
      describeEmptySections(title, DetailsLoad.offline, hidden: false),
      startsWith('You are offline. Still to come: synopsis'),
    );
    expect(
      describeEmptySections(title, DetailsLoad.loading, hidden: false),
      isNull,
    );
  });
}
