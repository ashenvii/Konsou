import 'info_labels.dart';
import 'title_details.dart';

/// How far a title's full details have come in: all [loaded], on their way,
/// or not to be had for now or for good.
enum DetailsLoad {
  loaded,
  loading,
  offline,
  unreachable,
  gone;

  /// Why what is not loaded is missing, as a short phrase; null once loaded
  /// or on its way.
  String? get reason => switch (this) {
    loaded || loading => null,
    offline => 'You are offline',
    unreachable => "Can't reach MyAnimeList",
    gone => 'The page is gone',
  };
}

/// What stands in for a number that is missing, and the reason under it.
typedef MissingNumber = ({String word, String reason});

const _noneYet = 'MyAnimeList has none yet';

MissingNumber _notHeld(DetailsLoad load) => switch (load.reason) {
  final reason? => (word: 'Not loaded', reason: reason),
  null => (word: 'None', reason: _noneYet),
};

bool _isUnaired(TitleDetails details) =>
    details.airingStatus == 'not_yet_aired';

// how many scored it comes with the score, so a count and no score means MAL
// could not work one out
bool _hasTooFewVotes(TitleDetails details) =>
    details.score == null && details.scoredBy != null;

/// Why the title has no MAL score.
MissingNumber explainNoScore(TitleDetails details, DetailsLoad load) {
  if (_isUnaired(details)) return (word: 'No score', reason: 'Not aired yet');
  if (_hasTooFewVotes(details)) {
    return (word: 'No score', reason: 'Too few votes');
  }
  return _notHeld(load);
}

/// Why the title has no rank. MAL ranks no adult title and no music video.
MissingNumber explainNoRank(TitleDetails details, DetailsLoad load) {
  if (_isUnaired(details)) return (word: 'No rank', reason: 'Not aired yet');
  if (details.rating == 'rx') {
    return (word: 'Not ranked', reason: 'Adult titles are left out');
  }
  if (details.mediaType == 'music') {
    return (word: 'Not ranked', reason: 'Music videos are left out');
  }
  if (_hasTooFewVotes(details)) {
    return (word: 'No rank', reason: 'Too few votes');
  }
  return _notHeld(load);
}

/// Why the title has no popularity.
MissingNumber explainNoPopularity(DetailsLoad load) => _notHeld(load);

/// Why no share of the title's users has finished it.
MissingNumber explainNoFinish(TitleDetails details, DetailsLoad load) {
  if (_isUnaired(details)) return (word: 'Nobody yet', reason: 'Not aired yet');
  if (details.completedShare == null) return _notHeld(load);
  final airing = details.airingStatus == 'currently_airing';
  return (
    word: 'Nobody yet',
    reason: airing ? 'Still airing' : 'None on MyAnimeList',
  );
}

/// "a, b and c", with [last] before the final one.
String _join(List<String> words, String last) => words.length < 2
    ? words.join()
    : '${words.take(words.length - 1).join(', ')} $last ${words.last}';

/// One line naming the facts that are missing, or null when none are or the
/// rest is still on its way.
String? describeMissingFacts(TitleDetails details, DetailsLoad load) {
  if (load == DetailsLoad.loading) return null;
  final missing = [
    for (final (_, facts) in groupFacts(details))
      for (final (label, value) in facts)
        if (value == null)
          switch (label) {
            'Aired' => 'air dates',
            'Slot' => 'broadcast slot',
            _ => label.toLowerCase(),
          },
    if (details.genres.isEmpty) 'genres',
  ];
  if (missing.isEmpty) return null;
  final why = switch (load) {
    DetailsLoad.offline => 'Not loaded, you are offline',
    DetailsLoad.unreachable => "Not loaded, can't reach MyAnimeList",
    DetailsLoad.gone => 'Not loaded, the page is gone',
    DetailsLoad.loaded || DetailsLoad.loading => 'Not on MyAnimeList yet',
  };
  return '$why: ${_join(missing, 'and')}.';
}

/// The page's sections with nothing in them, in the page's order. Pictures
/// [hidden] by Streamer mode are not missing. Manga is never named: MAL's API
/// gives none even for a title made from one.
List<String> _listEmptySections(TitleDetails details, {required bool hidden}) =>
    [
      if (details.synopsis == null) 'synopsis',
      if (details.videos.isEmpty) 'trailers',
      if (details.pictures.isEmpty && !hidden) 'pictures',
      if (details.openings.isEmpty && details.endings.isEmpty) 'music',
      if (!details.hasNumbers) 'scores',
      if (details.recommendations.isEmpty) 'recommendations',
    ];

/// The one line for every section with nothing in it: which they are, and
/// why. Null when all have something or are still on their way.
String? describeEmptySections(
  TitleDetails details,
  DetailsLoad load, {
  required bool hidden,
}) {
  final empty = _listEmptySections(details, hidden: hidden);
  if (empty.isEmpty) return null;
  return switch (load) {
    DetailsLoad.loading => null,
    DetailsLoad.loaded =>
      'MyAnimeList has no ${_join(empty, 'or')} for this title.',
    DetailsLoad.gone =>
      'MyAnimeList no longer has this page, so there is no '
          '${_join(empty, 'or')}.',
    DetailsLoad.offline || DetailsLoad.unreachable =>
      '${load.reason}. Still to come: ${_join(empty, 'and')}.',
  };
}
