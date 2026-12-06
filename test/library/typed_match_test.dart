import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/library/typed_match.dart';

String show(String name, String typed) => [
  for (final run in splitTypedMatch(name, typed))
    run.bold ? '[${run.text}]' : run.text,
].join();

void main() {
  test('the start of a word that was typed is marked', () {
    expect(show('Sousou no Frieren', 'frie'), 'Sousou no [Frie]ren');
    expect(show('Fruits Basket', 'fru bas'), '[Fru]its [Bas]ket');
  });

  test('a word typed in full is marked whole', () {
    expect(show('One Piece', 'one'), '[One] Piece');
  });

  test('a name after a colon or a hyphen counts as a word start', () {
    expect(
      show("Frieren: Beyond Journey's End", 'journey'),
      "Frieren: Beyond [Journey]'s End",
    );
    expect(show('Re:Zero', 'zero'), 'Re:[Zero]');
  });

  test('nothing typed marks nothing', () {
    expect(show('One Piece', ''), 'One Piece');
    expect(show('One Piece', '   '), 'One Piece');
  });

  test('the middle of a word is not marked', () {
    expect(show('Frieren', 'rie'), 'Frieren');
  });
}
