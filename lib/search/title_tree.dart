import 'title_words.dart';

/// A search hit: its key, its typos, and whether the last typed word was a
/// whole word of the title rather than the start of one.
class TitleHit<K> {
  TitleHit(this.key, {required this.typos, required this.exact});

  final K key;
  final int typos;
  final bool exact;
}

class _Title<K> {
  _Title(this.key, {required this.own, required this.length});

  final K key;
  final bool own;
  final int length;
}

class _Node {
  final children = <int, _Node>{};
  String? word;
  final titles = <int>[];
}

/// Every title word Konsou has seen, letter by letter, so one walk finds a
/// half typed word and a misspelled one together.
class TitleTree<K> {
  final _root = _Node();
  final _titles = <_Title<K>>[];

  /// Adds the titles one thing is known by. [own] marks the user's entries,
  /// which come before other titles in results.
  void add(K key, Iterable<String> titles, {bool own = false}) {
    for (final title in titles) {
      final words = foldWords(title);
      if (words.isEmpty) continue;
      final index = _titles.length;
      _titles.add(_Title(key, own: own, length: words.join(' ').length));
      for (final word in words) {
        var node = _root;
        for (final letter in word.runes) {
          node = node.children.putIfAbsent(letter, _Node.new);
        }
        node
          ..word = word
          ..titles.add(index);
      }
    }
  }

  /// Titles that have every typed word, within each word's typo allowance.
  /// The last word may be the start of a title word, since it may still be
  /// typed; the others must be whole words. One hit per key, best first.
  List<TitleHit<K>> find(String query) {
    final exact = <int>{};
    final typosByTitle = _match(query, exact);
    if (typosByTitle == null) return [];
    final bestByKey = <K, (_Title<K>, TitleHit<K>)>{};
    typosByTitle.forEach((index, typos) {
      final title = _titles[index];
      final hit = TitleHit(
        title.key,
        typos: typos,
        exact: exact.contains(index),
      );
      final current = bestByKey[title.key];
      if (current == null || _compare(title, hit, current.$1, current.$2) < 0) {
        bestByKey[title.key] = (title, hit);
      }
    });
    final ranked = bestByKey.values.toList()
      ..sort((a, b) => _compare(a.$1, a.$2, b.$1, b.$2));
    return [for (final (_, hit) in ranked) hit];
  }

  /// The keys [find] would give, in no order, for a caller that only asks
  /// whether a key matches.
  Set<K> findKeys(String query) => {
    for (final index in _match(query, <int>{})?.keys ?? const <int>[])
      _titles[index].key,
  };

  // null when no title has every typed word; fills [exact] as a side effect
  Map<int, int>? _match(String query, Set<int> exact) {
    final typedWords = foldWords(query);
    if (typedWords.isEmpty) return null;
    Map<int, int>? typosByTitle;
    for (var i = 0; i < typedWords.length; i++) {
      final typed = typedWords[i];
      final last = i == typedWords.length - 1;
      final best = <int, int>{};
      _walk(typed, prefix: last, (node, typos) {
        for (final title in node.titles) {
          if (typosByTitle != null && !typosByTitle.containsKey(title)) {
            continue;
          }
          if (typos < (best[title] ?? typos + 1)) best[title] = typos;
          if (last && node.word == typed) exact.add(title);
        }
      });
      final before = typosByTitle;
      typosByTitle = {
        for (final MapEntry(key: title, value: typos) in best.entries)
          title: typos + (before?[title] ?? 0),
      };
      if (typosByTitle.isEmpty) return null;
    }
    return typosByTitle;
  }

  /// The query with each word the tree does not know swapped for the closest
  /// word it does, for searching again when the provider finds nothing.
  String correctQuery(String query) =>
      [for (final typed in foldWords(query)) _correctWord(typed)].join(' ');

  String _correctWord(String typed) {
    _Node? closest;
    int? closestTypos;
    _walk(typed, (node, typos) {
      final better =
          closestTypos == null ||
          typos < closestTypos! ||
          (typos == closestTypos! &&
              node.titles.length > closest!.titles.length);
      if (better) {
        closest = node;
        closestTypos = typos;
      }
    });
    if (closest == null || closestTypos == 0) return typed;
    return closest!.word!;
  }

  /// Calls [visit] for every word that starts within [typed]'s allowance,
  /// with the fewest typos any of its beginnings needs. Without [prefix], only
  /// for whole words within the allowance.
  void _walk(
    String typed,
    void Function(_Node node, int typos) visit, {
    bool prefix = true,
  }) {
    final letters = typed.runes.toList();
    final allowance = getTypoAllowance(typed);
    void descend(
      _Node node,
      List<int> row,
      int? matched, {
      List<int>? before,
      int? previousLetter,
    }) {
      for (final MapEntry(key: letter, value: child) in node.children.entries) {
        final next = stepTypoRow(
          row,
          letters,
          letter,
          before: before,
          previousLetter: previousLetter,
        );
        final canStillMatch = next.reduce((a, b) => a < b ? a : b) <= allowance;
        if (!prefix) {
          if (child.word != null && next.last <= allowance) {
            visit(child, next.last);
          }
          if (canStillMatch) {
            descend(child, next, null, before: row, previousLetter: letter);
          }
          continue;
        }
        var typos = matched;
        if (next.last <= allowance && (typos == null || next.last < typos)) {
          typos = next.last;
        }
        if (typos != null && child.word != null) visit(child, typos);
        if (typos != null || canStillMatch) {
          descend(child, next, typos, before: row, previousLetter: letter);
        }
      }
    }

    descend(_root, startTypoRow(letters), null);
  }

  int _compare(_Title<K> a, TitleHit<K> aHit, _Title<K> b, TitleHit<K> bHit) {
    if (a.own != b.own) return a.own ? -1 : 1;
    if (aHit.typos != bHit.typos) return aHit.typos - bHit.typos;
    if (aHit.exact != bHit.exact) return aHit.exact ? -1 : 1;
    return a.length - b.length;
  }
}
