import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';

/// A file that was not signed with the release key, or not under the name it
/// should have. It must not be run.
class SignatureRefused implements Exception {
  const SignatureRefused(this.reason);

  final String reason;

  @override
  String toString() => 'SignatureRefused: $reason';
}

/// Checks that [file] was signed with [publicKey] as a file called [name].
/// Both texts are minisign files in base64, as latest.json has them. The signed
/// name holds the version, so an old installer cannot pass for a new one.
Future<void> checkSignature(
  File file, {
  required String signature,
  required String publicKey,
  required String name,
}) async {
  final key = _readLine(_readLines(publicKey), 1, 42);
  final lines = _readLines(signature);
  final signed = _readLine(lines, 1, 74);
  final whole = _readLine(lines, 3, 64);
  // "ED": the signature is over the file's BLAKE2b hash
  if (signed[0] != 0x45 || signed[1] != 0x44) {
    throw const SignatureRefused('unknown kind of signature');
  }
  for (var i = 2; i < 10; i++) {
    if (signed[i] != key[i]) throw const SignatureRefused('another key');
  }
  const commentStart = 'trusted comment: ';
  if (!lines[2].startsWith(commentStart)) {
    throw const SignatureRefused('no signed name');
  }
  final comment = lines[2].substring(commentStart.length);
  final ed25519 = DartEd25519();
  final trusted = SimplePublicKey(key.sublist(10), type: KeyPairType.ed25519);
  Future<bool> passes(List<int> message, List<int> by) =>
      ed25519.verify(message, signature: Signature(by, publicKey: trusted));

  final body = signed.sublist(10);
  if (!await passes([...body, ...utf8.encode(comment)], whole)) {
    throw const SignatureRefused('the signed name was changed');
  }
  if (!comment.split('\t').contains('file:$name')) {
    throw const SignatureRefused('signed under another name');
  }
  if (!await passes(await _hash(file), body)) {
    throw const SignatureRefused('the file was changed');
  }
}

Future<List<int>> _hash(File file) async {
  final sink = const DartBlake2b().newHashSink();
  await file.openRead().forEach(sink.add);
  sink.close();
  return (await sink.hash()).bytes;
}

List<String> _readLines(String encoded) {
  try {
    return const LineSplitter().convert(
      utf8.decode(base64.decode(encoded.trim())),
    );
  } on FormatException {
    throw const SignatureRefused('not a signature');
  }
}

Uint8List _readLine(List<String> lines, int index, int length) {
  if (index < lines.length) {
    try {
      final bytes = base64.decode(lines[index]);
      if (bytes.length == length) return bytes;
    } on FormatException {
      // refused below
    }
  }
  throw const SignatureRefused('not a signature');
}
