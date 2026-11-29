import 'library_row.dart';
import 'library_view.dart';

/// The A to Z strip's headings, # first.
const letterHeadings = [
  '#',
  'A',
  'B',
  'C',
  'D',
  'E',
  'F',
  'G',
  'H',
  'I',
  'J',
  'K',
  'L',
  'M',
  'N',
  'O',
  'P',
  'Q',
  'R',
  'S',
  'T',
  'U',
  'V',
  'W',
  'X',
  'Y',
  'Z',
];

/// What a screen reader says for a heading.
String formatLetterLabel(String letter) =>
    letter == '#' ? 'Numbers and symbols' : letter;

/// The heading a title files under, # for anything not a letter.
String readLetter(String name) {
  final folded = foldTitle(name);
  if (folded.isEmpty) return '#';
  final first = folded[0].toUpperCase();
  return letterHeadings.contains(first) ? first : '#';
}

/// The strip's headings in the order [sort] runs: Z first for Z to A.
List<String> readLetterOrder(LibrarySort sort) =>
    sort.descending ? letterHeadings.reversed.toList() : letterHeadings;

/// Rows grouped under their letter headings, in [order].
List<({String letter, List<LibraryRow> rows})> groupByLetter(
  List<LibraryRow> rows, {
  List<String> order = letterHeadings,
}) {
  final byLetter = <String, List<LibraryRow>>{};
  for (final row in rows) {
    byLetter.putIfAbsent(readLetter(row.name), () => []).add(row);
  }
  return [
    for (final letter in order)
      if (byLetter.containsKey(letter))
        (letter: letter, rows: byLetter[letter]!),
  ];
}
