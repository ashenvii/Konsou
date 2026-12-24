import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';

/// A made-up release key that signs the way the release build does.
class TestSigner {
  TestSigner._(this._pair, this._id, this.publicKey);

  static Future<TestSigner> create({int seed = 7}) async {
    final pair = await DartEd25519().newKeyPairFromSeed(List.filled(32, seed));
    final id = List.filled(8, seed);
    final public = (await pair.extractPublicKey()).bytes;
    final line = base64.encode([0x45, 0x64, ...id, ...public]);
    return TestSigner._(
      pair,
      id,
      _wrap(['untrusted comment: minisign public key', line]),
    );
  }

  final SimpleKeyPair _pair;
  final List<int> _id;

  /// As it is written into the app.
  final String publicKey;

  /// The signature of [bytes] as a file called [name], as the feed has it.
  Future<String> sign(List<int> bytes, String name) async {
    final hash = await const DartBlake2b().hash(bytes);
    final body = await _sign(hash.bytes);
    final comment = 'timestamp:1783572413\tfile:$name';
    final whole = await _sign([...body, ...utf8.encode(comment)]);
    return _wrap([
      'untrusted comment: signature from a test key',
      base64.encode([0x45, 0x44, ..._id, ...body]),
      'trusted comment: $comment',
      base64.encode(whole),
    ]);
  }

  Future<List<int>> _sign(List<int> message) async =>
      (await DartEd25519().sign(message, keyPair: _pair)).bytes;

  static String _wrap(List<String> lines) =>
      base64.encode(utf8.encode('${lines.join('\n')}\n'));
}
