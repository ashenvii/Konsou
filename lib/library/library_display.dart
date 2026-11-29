import 'dart:math';

/// What a list row or a grid card can show beside the name, as Display's
/// Properties chips turn on and off.
enum TitleProperty { status, episodes, malScore, yourScore, type, year }

/// The list's Properties, in the order its chips and columns run.
const listProperties = [
  TitleProperty.status,
  TitleProperty.episodes,
  TitleProperty.malScore,
  TitleProperty.yourScore,
  TitleProperty.type,
  TitleProperty.year,
];

/// The grid's Properties, in the order its chips run.
const cardProperties = [
  TitleProperty.status,
  TitleProperty.episodes,
  TitleProperty.type,
  TitleProperty.year,
  TitleProperty.malScore,
  TitleProperty.yourScore,
];

/// A property's name, as its chip reads.
String formatProperty(TitleProperty property) => switch (property) {
  TitleProperty.status => 'Status',
  TitleProperty.episodes => 'Episodes',
  TitleProperty.malScore => 'MAL',
  TitleProperty.yourScore => 'Your score',
  TitleProperty.type => 'Type',
  TitleProperty.year => 'Year',
};

/// The list's Row height in Display.
enum RowHeight { short, medium, tall }

/// A row height's name, as its key reads.
String formatRowHeight(RowHeight height) => switch (height) {
  RowHeight.short => 'Short',
  RowHeight.medium => 'Medium',
  RowHeight.tall => 'Tall',
};

/// How the list looks: which columns show, whether the header bar names
/// them, how tall a row is.
class ListDisplay {
  const ListDisplay({
    this.shown = const {
      TitleProperty.status,
      TitleProperty.episodes,
      TitleProperty.malScore,
      TitleProperty.yourScore,
    },
    this.columnNames = true,
    this.rowHeight = RowHeight.medium,
  });

  final Set<TitleProperty> shown;

  /// The header bar over the rows, which is also the list's sort.
  final bool columnNames;
  final RowHeight rowHeight;

  bool shows(TitleProperty property) => shown.contains(property);

  ListDisplay copyWith({
    Set<TitleProperty>? shown,
    bool? columnNames,
    RowHeight? rowHeight,
  }) => ListDisplay(
    shown: shown ?? this.shown,
    columnNames: columnNames ?? this.columnNames,
    rowHeight: rowHeight ?? this.rowHeight,
  );
}

/// How the grid looks: what a card shows under its cover, and how many
/// cards go across.
class GridDisplay {
  const GridDisplay({
    this.shown = const {TitleProperty.status, TitleProperty.episodes},
    this.cardsPerRow,
  });

  final Set<TitleProperty> shown;

  /// Null for as many as fit, the default.
  final int? cardsPerRow;

  /// The fewest and most cards a row can be set to.
  static const fewestCards = 3;
  static const mostCards = 8;

  bool shows(TitleProperty property) => shown.contains(property);

  /// The footer under the cover: the status icon and the count.
  bool get showsFoot =>
      shows(TitleProperty.status) || shows(TitleProperty.episodes);

  /// The line under the name: year, MAL's score, your score.
  bool get showsFacts =>
      shows(TitleProperty.year) ||
      shows(TitleProperty.malScore) ||
      shows(TitleProperty.yourScore);

  /// How many cards go across: as many as fit at [fit], or the set number,
  /// never more than fit.
  int columnsFor(int fit) =>
      cardsPerRow == null ? fit : max(1, min(cardsPerRow!, fit));

  GridDisplay withShown(Set<TitleProperty> shown) =>
      GridDisplay(shown: shown, cardsPerRow: cardsPerRow);

  GridDisplay withCardsPerRow(int? cards) =>
      GridDisplay(shown: shown, cardsPerRow: cards);
}

/// [shown] with [property] turned on or off.
Set<TitleProperty> toggleProperty(
  Set<TitleProperty> shown,
  TitleProperty property,
) => shown.contains(property)
    ? ({...shown}..remove(property))
    : {...shown, property};
