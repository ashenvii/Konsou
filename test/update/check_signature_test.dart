import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/update/check_signature.dart';

import '../support/sign_release.dart';

void main() {
  const name = 'Konsou_1.0.1_x64-setup.exe';
  final bytes = List.generate(300000, (i) => i % 251);
  late Directory folder;
  late File file;
  late TestSigner signer;

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('konsou_signature');
    file = File('${folder.path}/file')..writeAsBytesSync(bytes);
    signer = await TestSigner.create();
  });
  tearDown(() => folder.deleteSync(recursive: true));

  Future<void> check(String signature, {String as = name}) => checkSignature(
    file,
    signature: signature,
    publicKey: signer.publicKey,
    name: as,
  );

  Matcher refuses(String reason) => throwsA(
    isA<SignatureRefused>().having((e) => e.reason, 'reason', reason),
  );

  test('a file signed under its name passes', () async {
    await check(await signer.sign(bytes, name));
  });

  test('a changed file is refused', () async {
    final signature = await signer.sign(bytes, name);
    file.writeAsBytesSync([...bytes]..[200000] ^= 1);
    await expectLater(check(signature), refuses('the file was changed'));
  });

  test('a file signed with another key is refused', () async {
    final other = await TestSigner.create(seed: 9);
    await expectLater(
      check(await other.sign(bytes, name)),
      refuses('another key'),
    );
  });

  test('an older installer offered as a newer one is refused', () async {
    await expectLater(
      check(await signer.sign(bytes, 'Konsou_1.0.0_x64-setup.exe')),
      refuses('signed under another name'),
    );
  });

  test('a changed name in the signature is refused', () async {
    final signature = await signer.sign(bytes, 'Konsou_1.0.0_x64-setup.exe');
    final text = utf8.decode(base64.decode(signature));
    final changed = text.replaceFirst('1.0.0', '1.0.1');
    await expectLater(
      check(base64.encode(utf8.encode(changed))),
      refuses('the signed name was changed'),
    );
  });

  test('what is not a signature is refused', () async {
    for (final odd in ['', 'none', base64.encode(utf8.encode('a\nb\nc\nd'))]) {
      await expectLater(check(odd), refuses('not a signature'));
    }
  });
}
