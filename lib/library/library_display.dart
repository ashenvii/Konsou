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

/// How the grid looks: what a card shows under its cover, and how wide a
/// card is.
class GridDisplay {
  const GridDisplay({
    this.shown = const {TitleProperty.status, TitleProperty.episodes},
    this.cardWidth,
  });

  final Set<TitleProperty> shown;

  /// The narrowest a card may be, set by Card size; null for Auto, the
  /// default, as many as fit at the narrowest card there is. Either way the
  /// cards in a row share what is left over, and a resized window keeps the
  /// size and changes how many fit.
  final double? cardWidth;

  /// The widest Card size reaches, and its steps.
  static const largestCard = 320.0;
  static const cardStep = 8.0;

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
      GridDisplay(shown: shown, cardWidth: cardWidth);

  GridDisplay withCardWidth(double? width) =>
      GridDisplay(shown: shown, cardWidth: width);
}

/// [shown] with [property] turned on or off.
Set<TitleProperty> toggleProperty(
  Set<TitleProperty> shown,
  TitleProperty property,
) => shown.contains(property)
    ? ({...shown}..remove(property))
    : {...shown, property};
