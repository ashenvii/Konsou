/// Setting key: which title name to show, on every device.
const titleLanguageKey = 'title_language';

/// Which title name to show. Stored under [titleLanguageKey].
enum TitleLanguage {
  romaji('romaji', 'Romaji'),
  english('english', 'English'),
  japanese('native', 'Japanese');

  const TitleLanguage(this.stored, this.label);

  final String stored;
  final String label;

  /// The stored words are the old app's: romaji, english and native.
  static TitleLanguage parse(String? stored) => switch (stored) {
    'english' => english,
    'native' || 'japanese' => japanese,
    _ => romaji,
  };
}

/// A title's names in the order the language wants, blanks and repeats dropped.
List<String> orderTitles(
  TitleLanguage language, {
  required String? romaji,
  required String? english,
  required String? japanese,
}) {
  final ordered = switch (language) {
    TitleLanguage.romaji => [romaji, english, japanese],
    TitleLanguage.english => [english, romaji, japanese],
    TitleLanguage.japanese => [japanese, romaji, english],
  };
  final names = <String>[];
  for (final name in ordered) {
    if (name != null && name.isNotEmpty && !names.contains(name)) {
      names.add(name);
    }
  }
  return names;
}
