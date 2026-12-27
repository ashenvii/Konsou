import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/open_browser.dart';
import 'package:konsou/app/share_text.dart';

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const browser = MethodChannel('plugins.flutter.io/url_launcher');
  final page = Uri.parse('https://example.com/page');

  late List<String> opened;
  void answer({required bool opens}) =>
      messenger.setMockMethodCallHandler(browser, (call) async {
        opened.add('${call.method} ${(call.arguments as Map)['url']}');
        return opens;
      });

  setUp(() => opened = []);
  tearDown(() {
    messenger.setMockMethodCallHandler(browser, null);
    messenger.setMockMethodCallHandler(shareChannel, null);
    messenger.setMockMethodCallHandler(signInChannel, null);
  });

  test('a page opens in the browser', () async {
    answer(opens: true);
    await openBrowser(page);
    expect(opened, ['launch $page']);
  });

  test('a page that did not open is an error', () async {
    answer(opens: false);
    expect(openBrowser(page), throwsA(isA<PlatformException>()));
  });

  // nothing answers for a sheet here, as on a phone without such a browser
  test('without a sheet over the app the browser opens', () async {
    answer(opens: true);
    await openBrowserSheet(page);
    expect(opened, ['launch $page']);
  });

  test('Konsou is kept awake before Google\'s page covers it', () async {
    answer(opens: true);
    messenger.setMockMethodCallHandler(signInChannel, (call) async {
      opened.add(call.method);
      return null;
    });
    await openSignInTab(page);
    expect(opened, ['stayAwake', 'launch $page']);
  });

  test('a phone that says no still opens Google\'s page', () async {
    answer(opens: true);
    messenger.setMockMethodCallHandler(
      signInChannel,
      (call) async => throw PlatformException(code: 'no'),
    );
    await openSignInTab(page);
    expect(opened, ['launch $page']);
  });

  test('the text goes to the phone, and its error comes back', () async {
    final asked = <MethodCall>[];
    messenger.setMockMethodCallHandler(shareChannel, (call) async {
      asked.add(call);
      return null;
    });
    await shareText('a line');
    expect(asked.single.method, 'shareText');
    expect(asked.single.arguments, 'a line');
    messenger.setMockMethodCallHandler(
      shareChannel,
      (call) async => throw PlatformException(code: 'no_app'),
    );
    expect(shareText('a line'), throwsA(isA<PlatformException>()));
  });
}
