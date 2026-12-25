import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/links.dart';
import 'package:konsou/app/support_actions.dart';
import 'package:konsou/app/toast_host.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  late List<String> calls;
  late List<ToastMessage> said;

  setUp(() {
    calls = [];
    said = [];
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          calls.add('copy ${(call.arguments as Map)['text']}');
        }
        return null;
      },
    );
  });
  tearDown(
    () => binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );

  Future<void> fail(Object _) async => throw PlatformException(code: 'none');

  // each test a while after the one before
  var clock = DateTime(2026);
  setUp(() => clock = clock.add(const Duration(minutes: 1)));

  // the PC has a browser only; a phone also opens over the app and shares
  final pc = SupportActions(
    openBrowser: (url) async => calls.add('browser $url'),
    say: (message) => said.add(message),
    now: () => clock,
  );
  final phone = SupportActions(
    openBrowser: (url) async => calls.add('browser $url'),
    openOverApp: (url) async => calls.add('over $url'),
    shareText: (text) async => calls.add('share $text'),
    say: (message) => said.add(message),
    now: () => clock,
  );
  final broken = SupportActions(
    openBrowser: fail,
    openOverApp: fail,
    shareText: fail,
    say: (message) => said.add(message),
  );

  test(
    'Donate opens Ko-fi over the app on a phone, in the browser on a PC',
    () async {
      expect(await phone.donate(), isTrue);
      expect(await pc.donate(), isTrue);
      expect(calls, ['over ${Links.kofi}', 'browser ${Links.kofi}']);
      expect('${Links.kofi}', 'https://ko-fi.com/ashenvii_michealwarren');
      expect(said, isEmpty);
    },
  );

  test('Star opens the page on GitHub in the browser on both', () async {
    expect(await phone.star(), isTrue);
    expect(await pc.star(), isTrue);
    expect(calls, List.filled(2, 'browser ${Links.repository}'));
  });

  test("Share opens the phone's panel, and copies the link on a PC", () async {
    await phone.share();
    expect(calls.single, startsWith('share Konsou'));
    expect(calls.single, endsWith('${Links.repository}'));
    expect(said, isEmpty);
    calls.clear();
    await pc.share();
    expect(calls, ['copy ${Links.repository}']);
    expect(said.single.text, 'Link copied');
  });

  test('a second press before the page is up opens nothing', () async {
    await Future.wait([phone.donate(), phone.donate()]);
    expect(await phone.donate(), isTrue);
    await phone.share();
    await phone.share();
    expect(calls, ['over ${Links.kofi}', startsWith('share ')]);
    clock = clock.add(const Duration(seconds: 2));
    await phone.donate();
    await phone.share();
    expect(calls, hasLength(4));
  });

  test('a phone that cannot share copies the link', () async {
    await broken.share();
    expect(calls, ['copy ${Links.repository}']);
    expect(said.single.text, 'Link copied');
  });

  test('a browser that will not open leaves the address in a toast', () async {
    expect(await broken.donate(), isFalse);
    expect(said.single.detail, contains('ko-fi.com/ashenvii_michealwarren'));
    said.clear();
    expect(await broken.star(), isFalse);
    expect(said.single.detail, contains('github.com/ashenvii/Konsou'));
  });
}
