/// One item of a flat XML file: its tag name and the text of each field.
typedef XmlItem = ({String name, Map<String, String> fields});

/// The items of a flat XML file. [isWhole] is false when the file ends before
/// its closing tag.
typedef FlatXml = ({List<XmlItem> items, bool isWhole});

// a comment, a CDATA block, an instruction or doctype, a tag, or plain text
final _pieces = RegExp(
  r'<!--[\s\S]*?-->|<!\[CDATA\[([\s\S]*?)\]\]>|<[?!][^>]*>|'
  r'<(/?)([A-Za-z_][\w.\-]*)[^>]*?(/?)>|([^<]+)',
);

/// Reads a file shaped as root, items, fields: each [items] element directly
/// under [root] with one level of text fields. Null when the file does not
/// start with [root].
FlatXml? readFlatXml(
  String text, {
  required String root,
  required Set<String> items,
}) {
  final found = <XmlItem>[];
  final open = <String>[];
  final value = StringBuffer();
  Map<String, String>? fields;
  var isWhole = false;
  for (final piece in _pieces.allMatches(text)) {
    final block = piece.group(1);
    final plain = piece.group(5);
    final tag = piece.group(3);
    if (block != null) {
      value.write(block);
    } else if (plain != null) {
      value.write(_readEntities(plain));
    }
    if (tag == null) continue;
    if (piece.group(2)!.isEmpty) {
      if (open.isEmpty && tag != root) return null;
      open.add(tag);
      value.clear();
      if (open.length == 2 && items.contains(tag)) fields = {};
      if (piece.group(4)!.isEmpty) continue;
    }
    if (open.isEmpty || open.last != tag) return (items: found, isWhole: false);
    if (open.length == 3) fields?[tag] = value.toString();
    if (open.length == 2 && fields != null) {
      found.add((name: tag, fields: fields));
      fields = null;
    }
    open.removeLast();
    isWhole = open.isEmpty;
    if (isWhole) break;
  }
  if (open.isEmpty && !isWhole) return null;
  return (items: found, isWhole: isWhole);
}

const _namedEntities = {
  'amp': '&',
  'lt': '<',
  'gt': '>',
  'quot': '"',
  'apos': "'",
};

final _entity = RegExp(r'&(#x[0-9a-fA-F]+|#\d+|\w+);');

String _readEntities(String text) => text.replaceAllMapped(_entity, (match) {
  final name = match.group(1)!;
  if (!name.startsWith('#')) return _namedEntities[name] ?? match.group(0)!;
  final code = name.startsWith('#x')
      ? int.tryParse(name.substring(2), radix: 16)
      : int.tryParse(name.substring(1));
  return code == null || code > 0x10FFFF
      ? match.group(0)!
      : String.fromCharCode(code);
});
