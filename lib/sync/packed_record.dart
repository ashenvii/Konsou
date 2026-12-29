import 'dart:convert';
import 'dart:io';

// above the format of the record inside, so a Konsou that cannot unpack it
// stops with "update Konsou" and leaves the file alone. The next change to the
// record itself takes the number after this one
const _packedFormat = 3;

const _start = '{"format":$_packedFormat,"gzip":"';

/// A record's text made small for Drive, still as JSON. Two devices may pack
/// the same text differently, so compare what is inside.
String packRecord(String text) =>
    '$_start${base64.encode(gzip.encode(utf8.encode(text)))}"}';

/// The record's text inside a synced file. One from before they were packed is
/// given back as it is. Throws [FormatException] for a damaged one.
String unpackRecord(String file) {
  if (!file.startsWith(_start)) return file;
  final packed = (jsonDecode(file) as Map<String, dynamic>)['gzip'] as String;
  return utf8.decode(gzip.decode(base64.decode(packed)));
}
