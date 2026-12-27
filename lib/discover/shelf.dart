import '../library/count_format.dart';
import '../library/library_row.dart';
import '../library/quick_search.dart';

/// A row of titles on Discover's For you, and why they are there.
sealed class Shelf {
  const Shelf(this.rows);

  final List<QuickRow> rows;

  /// The same shelf with its titles read again.
  Shelf withRows(List<QuickRow> rows);
}

/// What MAL's users recommend after [liked], a title the user likes.
class AfterShelf extends Shelf {
  const AfterShelf(super.rows, {required this.liked, required this.users});

  final LibraryEntry liked;

  /// How many recommend each, by its MAL id: "96 users".
  final Map<int, String> users;

  @override
  AfterShelf withRows(List<QuickRow> rows) =>
      AfterShelf(rows, liked: liked, users: users);
}

/// More by the [studios] the user rates high.
class StudioShelf extends Shelf {
  const StudioShelf(super.rows, {required this.studios});

  final Set<String> studios;

  @override
  StudioShelf withRows(List<QuickRow> rows) =>
      StudioShelf(rows, studios: studios);
}

/// What most people on MAL have on their list.
class PopularShelf extends Shelf {
  const PopularShelf(super.rows);

  @override
  PopularShelf withRows(List<QuickRow> rows) => PopularShelf(rows);
}

/// Why [row] of [shelf] leads the page: "96 users recommend this after
/// Mushishi, which you gave a 9." [likedName] is the liked title's name as it
/// may be shown.
String formatReason(Shelf shelf, QuickRow row, {String likedName = ''}) {
  switch (shelf) {
    case AfterShelf(:final liked, :final users):
      final said = switch (users[row.malId]) {
        '1 user' => '1 user recommends this',
        final count? => '$count recommend this',
        null => 'Recommended',
      };
      final yours = switch (liked.score) {
        8 => 'gave an 8',
        final score? => 'gave a $score',
        null => 'finished',
      };
      return '$said after $likedName, which you $yours.';
    case StudioShelf(:final studios):
      final studio = row.page?.studios.where(studios.contains).firstOrNull;
      return 'By ${studio ?? 'a studio'}, whose titles you rate high.';
    case PopularShelf():
      final members = row.page?.members;
      return members == null
          ? 'One of the most watched on MyAnimeList.'
          : '${formatCount(members)} people on MyAnimeList have it on their '
                'list.';
  }
}
