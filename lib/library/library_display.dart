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
    this.rowHeight = RowHeight.medium,
  });

  final Set<TitleProperty> shown;
  final RowHeight rowHeight;

  bool shows(TitleProperty property) => shown.contains(property);

  ListDisplay copyWith({Set<TitleProperty>? shown, RowHeight? rowHeight}) =>
      ListDisplay(
        shown: shown ?? this.shown,
        rowHeight: rowHeight ?? this.rowHeight,
      );
}

/// How the grid looks: what a card shows under its cover, and how many cards
/// go across.
class GridDisplay {
  const GridDisplay({
    this.shown = const {TitleProperty.status, TitleProperty.episodes},
    this.perRow,
  });

  final Set<TitleProperty> shown;

  /// How many cards go across, set by Card size; null for Auto, the default,
  /// as many as fit at the narrowest card there is. A set count holds when
  /// the window is resized, and the cards grow or shrink to fill the row; a
  /// window too narrow for it at the narrowest card fits what it can.
  final int? perRow;

  /// Card size's ends.
  static const fewestPerRow = 3;
  static const mostPerRow = 8;

  bool shows(TitleProperty property) => shown.contains(property);

  /// The footer under the cover: the status icon and the count.
  bool get showsFoot =>
      shows(TitleProperty.status) || shows(TitleProperty.episodes);

  /// The line under the name: year, MAL's score, your score.
  bool get showsFacts =>
      shows(TitleProperty.year) ||
      shows(TitleProperty.malScore) ||
      shows(TitleProperty.yourScore);

  GridDisplay withShown(Set<TitleProperty> shown) =>
      GridDisplay(shown: shown, perRow: perRow);

  GridDisplay withPerRow(int? perRow) =>
      GridDisplay(shown: shown, perRow: perRow);
}

/// [shown] with [property] turned on or off.
Set<TitleProperty> toggleProperty(
  Set<TitleProperty> shown,
  TitleProperty property,
) => shown.contains(property)
    ? ({...shown}..remove(property))
    : {...shown, property};
