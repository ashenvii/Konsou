/// The words of one setting: its [name], a plain [description] under it, and
/// the other [words] people look for it by.
class SettingText {
  const SettingText(this.name, {this.description, this.words = ''});

  final String name;
  final String? description;
  final String words;

  /// Whether every word of [typed] is somewhere in it, or in [part], the
  /// name of its part of the page.
  bool matches(String typed, {String part = ''}) {
    final all = '$part $name ${description ?? ''} $words'.toLowerCase();
    return splitTyped(typed).every(all.contains);
  }
}

/// The words of a search, in lower case.
List<String> splitTyped(String typed) => [
  for (final word in typed.toLowerCase().split(RegExp(r'\s+')))
    if (word.isNotEmpty) word,
];

/// [text] in pieces, the ones that hold a word of [typed] marked as found.
List<({String text, bool found})> splitFound(String text, String typed) {
  final words = splitTyped(typed);
  if (words.isEmpty) return [(text: text, found: false)];
  // the longest first, so "key" does not end a match of "keyboard"
  words.sort((a, b) => b.length.compareTo(a.length));
  final found = RegExp(
    words.map(RegExp.escape).join('|'),
    caseSensitive: false,
  );
  final pieces = <({String text, bool found})>[];
  text.splitMapJoin(
    found,
    onMatch: (match) {
      pieces.add((text: match[0]!, found: true));
      return '';
    },
    onNonMatch: (rest) {
      if (rest.isNotEmpty) pieces.add((text: rest, found: false));
      return '';
    },
  );
  return pieces;
}
