/// What a list row or a grid card can show beside the name, as Display's
/// Show chips turn on and off.
enum TitleProperty { status, episodes, malScore, yourScore, type, year }

/// The properties in the order the list's columns run.
const listProperties = [
  TitleProperty.status,
  TitleProperty.episodes,
  TitleProperty.malScore,
  TitleProperty.yourScore,
  TitleProperty.type,
  TitleProperty.year,
];

/// The properties in the order Display's chips run, the same in every view
/// so a chip stays put as the view changes.
const displayProperties = [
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

/// What a card's checkbox stands beside.
enum CheckLine { status, progress, name }

/// How the Cards or the Wide view looks: what a card shows beside its cover
/// and name, and how many cards go across.
class GridDisplay {
  const GridDisplay({
    this.shown = _cardsShown,
    this.count,
    this.auto = true,
    this.wide = false,
  });

  /// As a new Wide view starts, or a new Cards view with [wide] off.
  GridDisplay.start({required this.wide, this.count})
    : shown = wide ? _wideShown : _cardsShown,
      auto = true;

  static const _cardsShown = {
    TitleProperty.status,
    TitleProperty.episodes,
    TitleProperty.yourScore,
  };
  static final _wideShown = TitleProperty.values.toSet();

  /// The Wide view: the cover at the left of its card, not on top of it.
  final bool wide;

  final Set<TitleProperty> shown;

  /// The count across, as Across' slider shows it; null until it is first
  /// set. It stays put while [auto] is on.
  final int? count;

  /// Auto, the default: as many cards as fit at the narrowest card there is.
  final bool auto;

  /// How many cards go across: [count] at every window size, the cards
  /// growing or shrinking to fill the row; null for Auto.
  int? get perRow => auto ? null : count;

  /// The slider's ends.
  int get fewestPerRow => wide ? 1 : 2;
  int get mostPerRow => wide ? 6 : 8;

  bool shows(TitleProperty property) => shown.contains(property);

  /// Whether it is as a new view starts (the slider's count aside), so Reset
  /// has nothing to do.
  bool get isDefault =>
      auto && _sameShown(shown, GridDisplay.start(wide: wide).shown);

  /// The small line under the name: the type, the year and MAL's score.
  bool get showsFacts =>
      shows(TitleProperty.type) ||
      shows(TitleProperty.year) ||
      shows(TitleProperty.malScore);

  /// What stands beside the checkbox. The first thing shown takes the place,
  /// so the line is never empty and the card is no taller than it needs.
  CheckLine get checkLine => shows(TitleProperty.status)
      ? CheckLine.status
      : shows(TitleProperty.episodes)
      ? CheckLine.progress
      : CheckLine.name;

  /// Whether how far you are has a line of its own.
  bool get showsProgress =>
      shows(TitleProperty.episodes) && checkLine != CheckLine.progress;

  /// The same without the status, for a tab of one status.
  GridDisplay withoutStatus() =>
      copyWith(shown: {...shown}..remove(TitleProperty.status));

  GridDisplay copyWith({Set<TitleProperty>? shown, int? count, bool? auto}) =>
      GridDisplay(
        shown: shown ?? this.shown,
        count: count ?? this.count,
        auto: auto ?? this.auto,
        wide: wide,
      );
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
