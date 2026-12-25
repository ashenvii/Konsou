import 'dart:math';

import 'library_row.dart';
import 'library_view.dart';
import 'row_labels.dart';

/// What the Library's Filter panel can narrow the rows by, in its order.
enum FilterField {
  airing,
  type,
  genre,
  year,
  yourScore,
  season,
  studio,
  episodes,
  watched,
  malScore,
  other,
}

/// The fields in the order the filters stand in, kept together by what they
/// ask: when, what kind, how long, how good.
const filterGroups = [
  (
    name: 'When',
    fields: [FilterField.airing, FilterField.season, FilterField.year],
  ),
  (
    name: 'Kind',
    fields: [FilterField.type, FilterField.genre, FilterField.studio],
  ),
  (name: 'Length', fields: [FilterField.episodes, FilterField.watched]),
  (name: 'Score', fields: [FilterField.malScore, FilterField.yourScore]),
  (name: 'More', fields: [FilterField.other]),
];

/// Whether a field's values come from MAL without end, so they have a page of
/// their own to search; the other fields have a handful.
bool hasManyValues(FilterField field) =>
    field == FilterField.genre || field == FilterField.studio;

/// A field's name, as its label reads.
String formatFilterField(FilterField field) => switch (field) {
  FilterField.airing => 'Airing',
  FilterField.type => 'Type',
  FilterField.genre => 'Genre',
  FilterField.year => 'Year',
  FilterField.yourScore => 'Your score',
  FilterField.season => 'Season',
  FilterField.studio => 'Studio',
  FilterField.episodes => 'Episodes',
  FilterField.watched => 'Watched',
  FilterField.malScore => 'MAL score',
  FilterField.other => 'Other',
};

/// Whether a field takes a From and To instead of picked values.
bool isRangeFilter(FilterField field) => switch (field) {
  FilterField.year ||
  FilterField.yourScore ||
  FilterField.episodes ||
  FilterField.watched ||
  FilterField.malScore => true,
  _ => false,
};

/// How far one step of a range field's slider moves.
num readFilterStep(FilterField field) =>
    field == FilterField.malScore ? 0.05 : 1;

/// A value of Other: a title you watch with episodes out you have not seen.
const behindOnEpisodes = 'Behind on episodes';

/// A value of Other: a title with notes.
const hasNotes = 'Has notes';

/// The values a field offers whatever the rows hold; the rest are read off
/// the rows.
const _fixedValues = {
  FilterField.airing: ['Airing', 'Not yet aired', 'Finished'],
  FilterField.season: ['Winter', 'Spring', 'Summer', 'Fall'],
  FilterField.other: [behindOnEpisodes, hasNotes],
};

/// A range filter: From and To, either one open (no limit), or for Your
/// score only the titles you have not scored.
class FilterRange {
  const FilterRange({this.from, this.to, this.unrated = false});

  final num? from;
  final num? to;
  final bool unrated;

  bool get isOn => unrated || from != null || to != null;

  @override
  bool operator ==(Object other) =>
      other is FilterRange &&
      other.from == from &&
      other.to == to &&
      other.unrated == unrated;

  @override
  int get hashCode => Object.hash(from, to, unrated);
}

/// The filters set on the Library: values picked per field and ranges.
class LibraryFilter {
  const LibraryFilter({this.picked = const {}, this.ranges = const {}});

  final Map<FilterField, Set<String>> picked;
  final Map<FilterField, FilterRange> ranges;

  bool isOn(FilterField field) =>
      (picked[field]?.isNotEmpty ?? false) || (ranges[field]?.isOn ?? false);

  /// How many fields are set.
  int get count => FilterField.values.where(isOn).length;

  bool get isEmpty => count == 0;

  Set<String> pickedIn(FilterField field) => picked[field] ?? const {};

  FilterRange rangeOf(FilterField field) =>
      ranges[field] ?? const FilterRange();

  /// [value] picked or taken back.
  LibraryFilter toggle(FilterField field, String value) {
    final values = {...pickedIn(field)};
    values.contains(value) ? values.remove(value) : values.add(value);
    return LibraryFilter(picked: {...picked, field: values}, ranges: ranges);
  }

  LibraryFilter withRange(FilterField field, FilterRange range) =>
      LibraryFilter(picked: picked, ranges: {...ranges, field: range});

  LibraryFilter clear(FilterField field) => LibraryFilter(
    picked: {...picked}..remove(field),
    ranges: {...ranges}..remove(field),
  );

  @override
  bool operator ==(Object other) =>
      other is LibraryFilter &&
      FilterField.values.every(
        (field) =>
            _sameSet(other.pickedIn(field), pickedIn(field)) &&
            other.rangeOf(field) == rangeOf(field),
      );

  @override
  int get hashCode => Object.hashAll([
    for (final field in FilterField.values)
      if (isOn(field)) ...[
        field,
        Object.hashAllUnordered(pickedIn(field)),
        rangeOf(field),
      ],
  ]);
}

bool _sameSet(Set<String> first, Set<String> second) =>
    first.length == second.length && first.containsAll(second);

/// How many of [rows] with a MAL page have their genres and studios saved,
/// of how many there are; Genre and Studio can only narrow those.
({int saved, int linked}) countGenreFacts(List<LibraryRow> rows) {
  var saved = 0;
  var linked = 0;
  for (final row in rows) {
    if (row.isNotLinked) continue;
    linked++;
    if (row.current.hasGenres) saved++;
  }
  return (saved: saved, linked: linked);
}

/// What a row has for a field of picked values.
List<String> _readFilterValues(LibraryRow row, FilterField field) {
  final entry = row.current;
  return switch (field) {
    FilterField.airing => [
      ?switch (entry.airingStatus) {
        'currently_airing' => 'Airing',
        'finished_airing' => 'Finished',
        'not_yet_aired' => 'Not yet aired',
        _ => null,
      },
    ],
    FilterField.type => [
      if (entry.mediaType case final type? when type.isNotEmpty)
        formatType(type),
    ],
    FilterField.genre => entry.genres,
    FilterField.studio => entry.studios,
    FilterField.season => [
      if (entry.season case final season? when season.isNotEmpty)
        capitalise(season),
    ],
    FilterField.other => [
      if (isBehind(row)) behindOnEpisodes,
      if (entry.hasNotes) hasNotes,
    ],
    _ => const [],
  };
}

/// What a row has for a range field, null where it has nothing.
num? _readFilterNumber(LibraryRow row, FilterField field) => switch (field) {
  FilterField.year => int.tryParse(formatYear(row.startDate) ?? ''),
  FilterField.yourScore => row.score,
  FilterField.episodes => row.episodes,
  FilterField.watched => row.episodesWatched,
  FilterField.malScore => row.malScore,
  _ => null,
};

/// Watching or Rewatching with fewer episodes seen than are out so far.
bool isBehind(LibraryRow row) {
  final aired = row.current.airedEpisodes;
  return row.status.isWatching && aired != null && row.episodesWatched < aired;
}

/// The fields that are on, but [skip]. Worked out once, not for each row.
List<FilterField> _listOn(LibraryFilter filter, {FilterField? skip}) => [
  for (final field in FilterField.values)
    if (field != skip && filter.isOn(field)) field,
];

/// Whether [row] passes the filters of the fields in [on]. Picked values pass on any
/// one, except Other, where every picked value must hold.
bool _matchesFilter(
  LibraryRow row,
  LibraryFilter filter,
  List<FilterField> on,
) {
  for (final field in on) {
    if (isRangeFilter(field)) {
      final range = filter.rangeOf(field);
      final value = _readFilterNumber(row, field);
      if (range.unrated) {
        if (value != null) return false;
        continue;
      }
      if (value == null) return false;
      if (range.from != null && value < range.from!) return false;
      if (range.to != null && value > range.to!) return false;
    } else {
      final has = _readFilterValues(row, field);
      final picked = filter.pickedIn(field);
      final passes = field == FilterField.other
          ? picked.every(has.contains)
          : picked.any(has.contains);
      if (!passes) return false;
    }
  }
  return true;
}

/// The rows that pass every filter, plus any kept in view.
List<LibraryRow> filterRows(
  List<LibraryRow> rows,
  LibraryFilter filter, {
  Set<String> keep = const {},
}) {
  final on = _listOn(filter);
  if (on.isEmpty) return rows;
  return [
    for (final row in rows)
      if (keep.contains(row.entryId) || _matchesFilter(row, filter, on)) row,
  ];
}

/// The fields whose values read in their own order (the year's seasons, a
/// show's run), not A to Z (owner, 2026-12-01).
const _naturalOrder = {FilterField.airing, FilterField.season};

/// Every value a field offers, with how many of [rows] would show if it were
/// picked as well as the other filters. A value that is on is offered even
/// when none of [rows] has it, as one a preset brought from another tab, so
/// it can be taken off (owner, 2026-12-03). Airing and Season keep their
/// natural order; every other field reads A to Z, so a name is found where
/// the alphabet puts it.
List<({String value, int count})> countFilterValues(
  List<LibraryRow> rows,
  LibraryFilter filter,
  FilterField field,
) {
  final counts = <String, int>{
    for (final value in _fixedValues[field] ?? const <String>[]) value: 0,
    for (final value in filter.pickedIn(field)) value: 0,
  };
  final on = _listOn(filter, skip: field);
  for (final row in rows) {
    final passes = _matchesFilter(row, filter, on);
    for (final value in _readFilterValues(row, field)) {
      counts[value] = (counts[value] ?? 0) + (passes ? 1 : 0);
    }
  }
  final values = [
    for (final MapEntry(:key, :value) in counts.entries)
      (value: key, count: value),
  ];
  // the fixed values were put in first, in their order
  if (_naturalOrder.contains(field)) return values;
  // folded as names are for the Name sort: case and accents left out. Each
  // name once, not at every comparison: a slider counts again at each step
  final folded = {
    for (final value in values) value.value: foldTitle(value.value),
  };
  return values..sort((a, b) {
    final byName = folded[a.value]!.compareTo(folded[b.value]!);
    return byName != 0 ? byName : a.value.compareTo(b.value);
  });
}

/// The scores a title can be given.
const scoreReach = (min: 1, max: 10);

/// How far a range field's slider reaches: the smallest to the largest value
/// among [rows], or 1 to 10 for Your score. Its ends mean no limit.
({num min, num max}) readFilterReach(List<LibraryRow> rows, FilterField field) {
  if (field == FilterField.yourScore) return scoreReach;
  num? low;
  num? high;
  for (final row in rows) {
    final value = _readFilterNumber(row, field);
    if (value == null) continue;
    low = low == null ? value : min(low, value);
    high = high == null ? value : max(high, value);
  }
  if (low == null || high == null) return (min: 0, max: 0);
  final step = readFilterStep(field);
  // 1.15 / 0.05 comes out a hair under 23, so a value already on a step
  // would floor a step lower; and the steps are snapped so they read as typed
  const slack = 1e-9;
  return (
    min: snapFilterNumber(field, ((low / step) + slack).floor() * step),
    max: snapFilterNumber(field, ((high / step) - slack).ceil() * step),
  );
}

/// What a field is set to, as its dropdown reads: "Any", "Isekai, Fantasy
/// +2", "2010 to 2020", "8 or more", "Unrated".
String formatFilterSummary(LibraryFilter filter, FilterField field) {
  if (!filter.isOn(field)) return 'Any';
  if (isRangeFilter(field)) {
    final range = filter.rangeOf(field);
    if (range.unrated) return 'Unrated';
    final from = range.from;
    final to = range.to;
    if (from != null && to != null) {
      return from == to
          ? formatFilterNumber(from)
          : '${formatFilterNumber(from)} to ${formatFilterNumber(to)}';
    }
    return from != null
        ? '${formatFilterNumber(from)} or more'
        : '${formatFilterNumber(to!)} or less';
  }
  final picked = filter.pickedIn(field).toList();
  if (picked.length <= 2) return picked.join(', ');
  return '${picked[0]} +${picked.length - 1}';
}

/// A range value as typed: whole numbers bare, a MAL score with its places.
String formatFilterNumber(num value) =>
    value == value.roundToDouble() ? '${value.round()}' : '$value';

/// A typed From ([from]) or To held inside [reach] and snapped onto
/// [field]'s steps, never past the [other] end. The end on its own side
/// means no limit, as the slider's ends do, so it is null there.
num? holdFilterNumber(
  FilterField field,
  num value,
  ({num min, num max}) reach, {
  required bool from,
  num? other,
}) {
  final low = from ? reach.min : other ?? reach.min;
  final high = from ? other ?? reach.max : reach.max;
  // the other end was set on a tab whose values reach further
  if (low > high) return null;
  final held = snapFilterNumber(field, value.clamp(low, high));
  if (from ? held <= reach.min : held >= reach.max) return null;
  return held;
}

/// Snaps [value] onto [field]'s steps, as a slider stop does.
num snapFilterNumber(FilterField field, num value) {
  final step = readFilterStep(field);
  final snapped = (value / step).round() * step;
  return step is int
      ? snapped.round()
      : double.parse(snapped.toStringAsFixed(2));
}
