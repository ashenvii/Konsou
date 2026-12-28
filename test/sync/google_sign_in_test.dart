import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:konsou/sync/google_sign_in.dart';
import 'package:konsou/sync/sync_errors.dart';

import '../support/fake_google.dart';

final _now = DateTime.utc(2026, 11, 8, 12);

void main() {
  late FakeGoogle google;
  late MemoryTokenStore store;
  Uri? opened;

  Future<void> visitCallback(Uri url, String? state) async {
    final back = Uri.parse(url.queryParameters['redirect_uri']!).replace(
      queryParameters: {
        'code': 'code-1',
        'state': state ?? url.queryParameters['state']!,
      },
    );
    final client = HttpClient();
    final request = await client.getUrl(back);
    await (await request.close()).drain<void>();
    client.close();
  }

  /// Plays the browser: Google says yes and sends it back to the loopback
  /// port. Like a real browser, opening it does not wait for that answer.
  Future<void> answerInBrowser(Uri url, {String? state}) async {
    opened = url;
    unawaited(visitCallback(url, state));
  }

  GoogleSignIn buildSignIn({
    Future<void> Function(Uri url)? openBrowser,
    Duration timeout = const Duration(seconds: 5),
    http.Client? client,
    Future<void> Function()? comeBack,
  }) => GoogleSignIn(
    clientId: 'client',
    clientSecret: 'secret',
    client: client ?? google.client,
    store: store,
    openBrowser: openBrowser ?? answerInBrowser,
    comeBack: comeBack,
    wait: (_) async {},
    now: () => _now,
    timeout: timeout,
  );

  setUp(() {
    google = FakeGoogle();
    store = MemoryTokenStore();
    opened = null;
  });

  test('a page closed before its answer still signs in', () async {
    final signIn = buildSignIn(
      openBrowser: (url) async {
        final back = Uri.parse(url.queryParameters['redirect_uri']!);
        final socket = await Socket.connect(back.host, back.port);
        socket.write(
          'GET ${back.path}?code=code-1&state=${url.queryParameters['state']} '
          'HTTP/1.1\r\nHost: ${back.host}\r\n\r\n',
        );
        await socket.flush();
        socket.destroy();
      },
    );
    expect(await signIn.signIn(), 'owner@example.com');
  });

  test('signs in through the loopback port and keeps the tokens', () async {
    final signIn = buildSignIn();
    final email = await signIn.signIn();

    expect(email, 'owner@example.com');
    // Drive can be read with it, but a restart would know nothing of it yet
    expect(await signIn.joiningToken(), 'token-1');
    await expectLater(signIn.accessToken(), throwsA(isA<SignInNeeded>()));
    expect(store.tokens, isNull);
    await signIn.keep();
    expect(opened!.queryParameters['scope'], googleScope);
    expect(opened!.queryParameters['code_challenge_method'], 'S256');
    expect(
      opened!.queryParameters['redirect_uri'],
      startsWith('http://127.0.0.1:'),
    );
    expect(store.tokens!.refreshToken, 'refresh-1');
    expect(await buildSignIn().isSignedIn(), isTrue);
  });

  test('Google is asked nothing until the app is in front again', () async {
    final front = Completer<void>();
    final signingIn = buildSignIn(comeBack: () => front.future).signIn();
    await pumpEventQueue(times: 200);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(opened, isNotNull);
    expect(google.asked, isEmpty);
    front.complete();
    expect(await signingIn, 'owner@example.com');
  });

  test('answers lost on the way are asked for again', () async {
    google.deafFor = 3;
    expect(await buildSignIn().signIn(), 'owner@example.com');
    google.deafFor = 4;
    await expectLater(buildSignIn().signIn(), throwsA(isA<DriveUnavailable>()));
  });

  test('a box for Drive left empty is told apart', () async {
    google.scope = 'openid email profile';
    await expectLater(buildSignIn().signIn(), throwsA(isA<DriveNotAllowed>()));
    google.scope = googleScope;
    expect(await buildSignIn().signIn(), 'owner@example.com');
  });

  test('a sign-in not kept is dropped, and an older one stays', () async {
    store.tokens = buildTokens(google);
    final older = store.tokens;
    final signIn = buildSignIn();
    await signIn.signIn();
    signIn.dropUnkept();
    await signIn.keep();
    expect(store.tokens, older);
  });

  test('an answer with the wrong state is refused', () async {
    await expectLater(
      buildSignIn(
        openBrowser: (url) => answerInBrowser(url, state: 'someone else'),
      ).signIn(),
      throwsA(isA<SignInCancelled>()),
    );
    expect(store.tokens, isNull);
  });

  test('a browser that never answers ends as cancelled', () async {
    await expectLater(
      buildSignIn(
        openBrowser: (_) async {},
        timeout: const Duration(milliseconds: 50),
      ).signIn(),
      throwsA(isA<SignInCancelled>()),
    );
  });

  test('an access token about to end is refreshed', () async {
    store.tokens = GoogleTokens(
      accessToken: 'old',
      refreshToken: 'refresh-1',
      expiresAt: _now.millisecondsSinceEpoch + 30000,
      email: 'owner@example.com',
    );
    expect(await buildSignIn().accessToken(), 'token-refreshed');
    expect(store.tokens!.refreshToken, 'refresh-1');
  });

  test(
    'a token Drive refused is refreshed, however long it says it lasts',
    () async {
      store.tokens = buildTokens(google);
      final refused = store.tokens!.accessToken;
      expect(await buildSignIn().accessToken(), refused);
      expect(
        await buildSignIn().accessToken(refused: refused),
        'token-refreshed',
      );
      // the one it was replaced with is good
      expect(
        await buildSignIn().accessToken(refused: refused),
        'token-refreshed',
      );
      expect(google.asked, hasLength(1));
    },
  );

  test('signing out during a refresh stays signed out', () async {
    store.tokens = GoogleTokens(
      accessToken: 'old',
      refreshToken: 'refresh-1',
      expiresAt: 0,
      email: 'owner@example.com',
    );
    final signIn = buildSignIn();
    google.onRefresh = signIn.signOut;
    await expectLater(signIn.accessToken(), throwsA(isA<SignInNeeded>()));
    expect(store.tokens, isNull);
  });

  test('a refresh never writes over a sign-in finished meanwhile', () async {
    store.tokens = GoogleTokens(
      accessToken: 'old',
      refreshToken: 'another account',
      expiresAt: 0,
      email: 'other@example.com',
    );
    final signIn = buildSignIn();
    google.onRefresh = () async {
      await signIn.signIn();
      await signIn.keep();
    };
    await expectLater(signIn.accessToken(), throwsA(isA<SignInNeeded>()));
    expect(store.tokens!.refreshToken, 'refresh-1');
    expect(store.tokens!.email, 'owner@example.com');
  });

  test('a revoked sign-in asks for sign-in again', () async {
    google.refreshAnswer = 400;
    store.tokens = GoogleTokens(
      accessToken: 'old',
      refreshToken: 'revoked',
      expiresAt: 0,
      email: 'owner@example.com',
    );
    await expectLater(
      buildSignIn().accessToken(),
      throwsA(isA<SignInNeeded>()),
    );
  });

  test('an html page or a reply with no token is Drive unavailable', () async {
    for (final body in ['<html>busy</html>', '{"refresh_token": "r"}']) {
      await expectLater(
        buildSignIn(client: MockClient((_) async => http.Response(body, 200)))
            .signIn(),
        throwsA(isA<DriveUnavailable>()),
      );
    }
    expect(store.tokens, isNull);
  });

  test('signing out forgets the tokens', () async {
    final signIn = buildSignIn();
    await signIn.signIn();
    await signIn.keep();
    expect(store.tokens, isNotNull);
    await signIn.signOut();
    expect(store.tokens, isNull);
  });
}
