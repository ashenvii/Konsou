import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/search/title_tree.dart';

void main() {
  TitleTree<String> buildTree() => TitleTree<String>()
    ..add('frieren', ['Sousou no Frieren', 'Frieren: Beyond Journey\'s End'])
    ..add('frieren special', ['Sousou no Frieren: ●● no Mahou Part 2'])
    ..add('one piece', ['One Piece'], own: true)
    ..add('one punch', ['One Punch Man'])
    ..add('kanketsu', ['Shingeki no Kyojin: The Final Season - Kanketsu-hen'])
    ..add('japanese', ['葬送のフリーレン']);

  List<String> find(TitleTree<String> tree, String query) => [
    for (final hit in tree.find(query)) hit.key,
  ];

  test('the keys without the order are the keys of find', () {
    final tree = buildTree();
    for (final query in [
      'frier',
      'fr',
      'frieran',
      'one',
      'one peice',
      'no',
      'frieren no',
      'zzz',
      '',
      '  ',
    ]) {
      expect(tree.findKeys(query), find(tree, query).toSet(), reason: query);
    }
  });

  test('a half typed word finds titles as you type', () {
    final tree = buildTree();
    expect(find(tree, 'frier'), ['frieren', 'frieren special']);
    expect(find(tree, 'fr'), ['frieren', 'frieren special']);
  });

  test('typos are forgiven by word length', () {
    final tree = buildTree();
    expect(find(tree, 'frieran').first, 'frieren');
    // two swapped letters are one typo
    expect(find(tree, 'freiren').first, 'frieren');
    expect(find(tree, 'one peice'), ['one piece']);
    // two swaps in a 5 letter word are too many
    expect(find(tree, 'one epcie'), isEmpty);
    expect(find(tree, 'kanektsu'), ['kanketsu']);
    // three letters allow no typo
    expect(find(tree, 'onr'), isEmpty);
  });

  test('own entries come first, then fewest typos, then shortest title', () {
    final tree = buildTree();
    expect(find(tree, 'one'), ['one piece', 'one punch']);
    final hits = tree.find('frieren');
    expect(hits.first.key, 'frieren');
    expect(hits.first.typos, 0);
  });

  test('every typed word must match', () {
    final tree = buildTree();
    expect(find(tree, 'one piece'), ['one piece']);
    expect(find(tree, 'frieren mahou'), ['frieren special']);
    expect(find(tree, 'frieren mahou part zzzz'), isEmpty);
    expect(find(tree, 'one zzzz'), isEmpty);
    // typos still count in every word
    expect(find(tree, 'one piace'), ['one piece']);
  });

  test('only the last word may be half typed', () {
    final tree = buildTree();
    expect(find(tree, 'one pi'), ['one piece']);
    expect(find(tree, 'frier mahou'), isEmpty);
    // a finished word is not the start of a longer one
    expect(find(tree, 'on piece'), isEmpty);
  });

  test('a whole word comes before the start of a longer one', () {
    final tree = TitleTree<String>()
      ..add('oneroom', ['OneRoom'])
      ..add('one outs', ['One Outs']);
    expect(find(tree, 'one'), ['one outs', 'oneroom']);
  });

  test('japanese matches by prefix with no typo', () {
    final tree = buildTree();
    expect(find(tree, '葬送の'), ['japanese']);
    expect(find(tree, '葬迭の'), isEmpty);
  });

  test('a query is corrected to words the tree knows', () {
    final tree = buildTree();
    expect(tree.correctQuery('sousou no frieran'), 'sousou no frieren');
    expect(tree.correctQuery('frier'), 'frier');
    expect(tree.correctQuery('zzzz piece'), 'zzzz piece');
  });
}
