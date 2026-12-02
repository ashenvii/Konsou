import 'dart:convert';

import 'library_filter.dart';

/// A set of Library filters saved under a name. It brings back the filters
/// only; the tab and the sort stay as they are.
class FilterPreset {
  const FilterPreset({
    required this.id,
    required this.name,
    required this.filter,
  });

  final String id;
  final String name;
  final LibraryFilter filter;

  FilterPreset withName(String name) =>
      FilterPreset(id: id, name: name, filter: filter);
}

/// The longest a preset's name may be.
const presetNameMax = 40;

/// The preset whose filters are exactly the ones on, or null. No filters on
/// matches none.
FilterPreset? findLitPreset(List<FilterPreset> presets, LibraryFilter filter) {
  if (filter.isEmpty) return null;
  for (final preset in presets) {
    if (preset.filter == filter) return preset;
  }
  return null;
}

/// The name a new preset starts with: what its filters say, in the bar's
/// order, such as "Airing, Behind on episodes" or "2020 or more, 8 or more".
/// Past [presetNameMax] it keeps only the values that fit whole (owner,
/// 2026-12-03); a first value too long by itself is cut at the most.
String suggestPresetName(LibraryFilter filter) {
  final parts = <String>[
    for (final field in FilterField.values)
      if (filter.isOn(field))
        if (isRangeFilter(field))
          formatFilterSummary(filter, field)
        else
          ...filter.pickedIn(field),
  ];
  var name = '';
  for (final part in parts) {
    final longer = name.isEmpty ? part : '$name, $part';
    if (longer.length > presetNameMax) break;
    name = longer;
  }
  if (name.isEmpty && parts.isNotEmpty) {
    return parts.first.substring(0, presetNameMax).trimRight();
  }
  return name;
}

/// [presets] as saved between runs.
String encodePresets(List<FilterPreset> presets) => jsonEncode([
  for (final preset in presets)
    {
      'id': preset.id,
      'name': preset.name,
      'picked': {
        for (final field in FilterField.values)
          if (preset.filter.pickedIn(field).isNotEmpty)
            field.name: preset.filter.pickedIn(field).toList(),
      },
      'ranges': {
        for (final field in FilterField.values)
          if (preset.filter.rangeOf(field).isOn)
            field.name: {
              'from': preset.filter.rangeOf(field).from,
              'to': preset.filter.rangeOf(field).to,
              'unrated': preset.filter.rangeOf(field).unrated,
            },
      },
    },
]);

/// Presets read back from [encodePresets]. A field this version does not
/// know is left out; anything unreadable gives no presets.
List<FilterPreset> decodePresets(String source) {
  try {
    final fields = FilterField.values.asNameMap();
    return [
      for (final item in jsonDecode(source) as List)
        if (item case {
          'id': final String id,
          'name': final String name,
          'picked': final Map<String, dynamic> picked,
          'ranges': final Map<String, dynamic> ranges,
        })
          FilterPreset(
            id: id,
            name: name,
            filter: LibraryFilter(
              picked: {
                for (final MapEntry(:key, :value) in picked.entries)
                  ?fields[key]: {
                    for (final one in value as List) one as String,
                  },
              },
              ranges: {
                for (final MapEntry(:key, :value) in ranges.entries)
                  ?fields[key]: FilterRange(
                    from: (value as Map)['from'] as num?,
                    to: value['to'] as num?,
                    unrated: value['unrated'] as bool? ?? false,
                  ),
              },
            ),
          ),
    ];
  } on Object {
    return const [];
  }
}
