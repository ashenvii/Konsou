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

  /// Whether it is as a new list starts, so Reset has nothing to do.
  bool get isDefault =>
      _sameShown(shown, const ListDisplay().shown) &&
      rowHeight == const ListDisplay().rowHeight;

  ListDisplay copyWith({Set<TitleProperty>? shown, RowHeight? rowHeight}) =>
      ListDisplay(
        shown: shown ?? this.shown,
        rowHeight: rowHeight ?? this.rowHeight,
      );
}

/// How the grid looks: what a card shows on and under its cover, and how many
/// cards go across.
class GridDisplay {
  const GridDisplay({
    this.shown = const {TitleProperty.status, TitleProperty.episodes},
    this.count,
    this.auto = true,
  });

  final Set<TitleProperty> shown;

  /// Card size's count across, as its slider shows it; null until it is
  /// first set. It stays put while [auto] is on.
  final int? count;

  /// Auto, the default: as many cards as fit at the narrowest card there is.
  final bool auto;

  /// How many cards go across: [count] at every window size, the cards
  /// growing or shrinking to fill the row; null for Auto.
  int? get perRow => auto ? null : count;

  /// Card size's ends.
  static const fewestPerRow = 3;
  static const mostPerRow = 8;

  bool shows(TitleProperty property) => shown.contains(property);

  /// Whether it is as a new grid starts (the slider's count aside), so Reset
  /// has nothing to do.
  bool get isDefault => auto && _sameShown(shown, const GridDisplay().shown);

  /// The row under the cover: the year, MAL's score and the count. Status
  /// and your score sit on the cover.
  bool get showsFoot =>
      shows(TitleProperty.episodes) ||
      shows(TitleProperty.year) ||
      shows(TitleProperty.malScore);

  GridDisplay withShown(Set<TitleProperty> shown) =>
      GridDisplay(shown: shown, count: count, auto: auto);

  GridDisplay withCount(int? count) =>
      GridDisplay(shown: shown, count: count, auto: auto);

  GridDisplay withAuto(bool auto) =>
      GridDisplay(shown: shown, count: count, auto: auto);
}

/// [shown] with [property] turned on or off.
Set<TitleProperty> toggleProperty(
  Set<TitleProperty> shown,
  TitleProperty property,
) => shown.contains(property)
    ? ({...shown}..remove(property))
    : {...shown, property};

bool _sameShown(Set<TitleProperty> first, Set<TitleProperty> second) =>
    first.length == second.length && first.containsAll(second);
