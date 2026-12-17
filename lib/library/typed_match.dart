/// The words of what was typed, lowercase, as a search matches them.
List<String> splitTypedWords(String typed) => [
  for (final word in typed.toLowerCase().split(RegExp(r'\s+')))
    if (word.isNotEmpty) word,
];

/// What separates the words of a title.
final wordGap = RegExp(r"[\s:'-]+");

/// A name cut into runs, each marked bold where it is the start of a word
/// the person typed, so the match shows in the name.
List<({String text, bool bold})> splitTypedMatch(String name, String typed) {
  final words = splitTypedWords(typed);
  final runs = <({String text, bool bold})>[];
  for (final part in _wordsAndGaps.allMatches(name)) {
    final text = part[0]!;
    final word = _isGap.hasMatch(text)
        ? null
        : words.where(text.toLowerCase().startsWith).firstOrNull;
    if (word == null) {
      runs.add((text: text, bold: false));
      continue;
    }
    runs.add((text: text.substring(0, word.length), bold: true));
    if (text.length > word.length) {
      runs.add((text: text.substring(word.length), bold: false));
    }
  }
  return runs;
}

final _wordsAndGaps = RegExp(r"[\s:'-]+|[^\s:'-]+");
final _isGap = RegExp(r"^[\s:'-]");
