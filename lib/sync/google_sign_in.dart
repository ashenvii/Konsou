import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import '../net/log.dart';
import 'send_to_google.dart';
import 'sync_errors.dart';

const _authorizeUrl = 'https://accounts.google.com/o/oauth2/v2/auth';
const _tokenUrl = 'https://oauth2.googleapis.com/token';
const _userInfoUrl = 'https://www.googleapis.com/oauth2/v2/userinfo';

const _driveScope = 'https://www.googleapis.com/auth/drive.appdata';

/// The same scope the old app asked for, so its Drive backups stay readable.
const googleScope = 'openid email profile $_driveScope';

// how long to wait before asking Google again with the same answer. The phone
// can take a moment to give the app its connection back
const _retryGaps = [
  Duration(seconds: 1),
  Duration(seconds: 2),
  Duration(seconds: 4),
];

// how long the browser gets to take the last page
const _pageLimit = Duration(seconds: 3);

/// Google sign in tokens and the account's email.
class GoogleTokens {
  GoogleTokens({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
    required this.email,
  });

  factory GoogleTokens.fromJson(String json) {
    final map = jsonDecode(json) as Map<String, dynamic>;
    return GoogleTokens(
      accessToken: map['access_token'] as String,
      refreshToken: map['refresh_token'] as String,
      expiresAt: map['expires_at'] as int,
      email: map['email'] as String,
    );
  }

  final String accessToken;
  final String refreshToken;
  final int expiresAt;
  final String email;

  String toJson() => jsonEncode({
    'access_token': accessToken,
    'refresh_token': refreshToken,
    'expires_at': expiresAt,
    'email': email,
  });
}

/// Where the tokens are kept. The app fills it with the system key store.
abstract interface class TokenStore {
  Future<GoogleTokens?> read();
  Future<void> write(GoogleTokens tokens);
  Future<void> clear();
}

/// The user closed Google's page or said no.
class SignInCancelled implements Exception {
  @override
  String toString() => 'SignInCancelled';
}

/// Google signed the user in, but its box for Konsou's file in Drive was left
/// empty, so there is nothing to sync with.
class DriveNotAllowed implements Exception {
  @override
  String toString() => 'DriveNotAllowed';
}

/// Google sign-in for Drive. The browser opens Google's page and the answer
/// comes back to a port on 127.0.0.1, on Windows and Android alike.
class GoogleSignIn {
  GoogleSignIn({
    required this.clientId,
    required this.clientSecret,
    required this._client,
    required this._store,
    required this._openBrowser,
    this._comeBack,
    DateTime Function()? now,
    Future<void> Function(Duration gap)? wait,
    this.timeout = const Duration(minutes: 10),
  }) : _now = now ?? DateTime.now,
       _wait = wait ?? Future<void>.delayed;

  final String clientId;
  final String clientSecret;
  final Duration timeout;
  final http.Client _client;
  final TokenStore _store;
  final Future<void> Function(Uri url) _openBrowser;

  /// Brings the app back in front of Google's page, done once it is there.
  /// Android cuts an app behind another off from the internet, so nothing is
  /// asked of Google before that.
  final Future<void> Function()? _comeBack;
  final DateTime Function() _now;
  final Future<void> Function(Duration gap) _wait;
  var _session = 0;

  // a sign-in the user has yet to say yes to: [keep] stores it, and until
  // then a restart knows nothing of it
  GoogleTokens? _unkept;

  /// Goes up with every sign-in and sign-out, so work begun under one sign-in
  /// can tell that it is over.
  int get session => _session;

  /// Whether a sign-in is kept on this device.
  Future<bool> isSignedIn() async => await _store.read() != null;

  /// The kept sign-in's email, null when there is none.
  Future<String?> readEmail() async => (await _store.read())?.email;

  /// The email of the sign-in still to be kept, else of the kept one.
  Future<String?> readJoiningEmail() async =>
      _unkept?.email ?? await readEmail();

  /// Keeps the sign-in [signIn] made, so sync may run.
  Future<void> keep() async {
    final tokens = _unkept;
    if (tokens == null) return;
    _session++;
    await _store.write(tokens);
    _unkept = null;
  }

  /// Forgets the sign-in [signIn] made. One kept before it stays.
  void dropUnkept() => _unkept = null;

  /// Runs the browser sign-in and returns the account's email. Drive can be
  /// read with it, but it is only kept on this device by [keep].
  Future<String> signIn() async {
    final verifier = _randomText(64);
    final state = _randomText(32);
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final redirectUri = 'http://127.0.0.1:${server.port}/callback';
    final answer = server
        .firstWhere((request) => request.uri.path == '/callback')
        .timeout(timeout);
    try {
      await _openBrowser(
        Uri.parse(_authorizeUrl).replace(
          queryParameters: {
            'client_id': clientId,
            'redirect_uri': redirectUri,
            'response_type': 'code',
            'scope': googleScope,
            'code_challenge': base64Url
                .encode(sha256.convert(ascii.encode(verifier)).bytes)
                .replaceAll('=', ''),
            'code_challenge_method': 'S256',
            'state': state,
            'access_type': 'offline',
            // without it google only sends a refresh token the first time
            'prompt': 'consent',
          },
        ),
      );
      final request = await answer;
      final query = request.uri.queryParameters;
      final code = query['code'];
      final accepted = code != null && query['state'] == state;
      await _answerBrowser(
        request.response,
        accepted
            ? _buildPage('Go back to Konsou', 'It finishes signing in there.')
            : _buildPage('Not signed in', 'Go back to Konsou to try again.'),
      );
      await _comeBack?.call();
      if (!accepted) throw SignInCancelled();

      final tokens = await _askAgain(
        () => _postToken({
          'code': code,
          'redirect_uri': redirectUri,
          'grant_type': 'authorization_code',
          'code_verifier': verifier,
        }),
      );
      if (!tokens.allowsDrive) throw DriveNotAllowed();
      final refreshToken = tokens.refreshToken;
      if (refreshToken == null) throw SignInCancelled();
      final email = await _askAgain(() => _readEmail(tokens.accessToken));
      _unkept = GoogleTokens(
        accessToken: tokens.accessToken,
        refreshToken: refreshToken,
        expiresAt: tokens.expiresAt,
        email: email,
      );
      return email;
    } on TimeoutException {
      throw SignInCancelled();
    } finally {
      // the browser may never answer; that wait must not fail on its own later
      answer.ignore();
      await server.close(force: true);
    }
  }

  // the page may be closed already, and the sign-in goes on without it
  Future<void> _answerBrowser(HttpResponse response, String page) async {
    try {
      response
        ..headers.contentType = ContentType.html
        ..write(page);
      await response.close().timeout(_pageLimit);
    } on Exception catch (error) {
      log('sync', 'google page not answered: ${error.runtimeType}');
    }
  }

  Future<T> _askAgain<T>(Future<T> Function() ask) async {
    for (final gap in _retryGaps) {
      try {
        return await ask();
      } on DriveUnavailable {
        await _wait(gap);
      }
    }
    return ask();
  }

  /// A working access token of the kept sign-in, refreshed when it ends within
  /// a minute or when it is the one Drive [refused].
  Future<String> accessToken({String? refused}) async =>
      _giveToken(await _store.read(), _store.write, refused);

  /// The same for the sign-in still to be kept, so its Drive can be looked at.
  /// Everything else goes by [accessToken] and never reaches that Drive before
  /// the user has said yes to it.
  Future<String> joiningToken({String? refused}) async {
    final tokens = _unkept;
    if (tokens == null) return accessToken(refused: refused);
    return _giveToken(tokens, (refreshed) async {
      // given up or signed in again meanwhile
      if (_unkept == tokens) _unkept = refreshed;
    }, refused);
  }

  Future<String> _giveToken(
    GoogleTokens? tokens,
    Future<void> Function(GoogleTokens tokens) write,
    String? refused,
  ) async {
    final session = _session;
    if (tokens == null) throw SignInNeeded();
    final soon = _now().add(const Duration(minutes: 1)).millisecondsSinceEpoch;
    if (tokens.expiresAt > soon && tokens.accessToken != refused) {
      return tokens.accessToken;
    }
    final refreshed = await _postToken({
      'refresh_token': tokens.refreshToken,
      'grant_type': 'refresh_token',
    });
    // signed out meanwhile, or in to another account: these tokens are over
    if (session != _session) throw SignInNeeded();
    await write(
      GoogleTokens(
        accessToken: refreshed.accessToken,
        refreshToken: refreshed.refreshToken ?? tokens.refreshToken,
        expiresAt: refreshed.expiresAt,
        email: tokens.email,
      ),
    );
    return refreshed.accessToken;
  }

  /// Forgets the tokens. The list on this device and the Drive copy stay.
  Future<void> signOut() {
    _session++;
    _unkept = null;
    return _store.clear();
  }

  Future<
    ({
      String accessToken,
      String? refreshToken,
      int expiresAt,
      bool allowsDrive,
    })
  >
  _postToken(Map<String, String> fields) async {
    final reply = await sendForMap(
      () => _client.post(
        Uri.parse(_tokenUrl),
        body: {'client_id': clientId, 'client_secret': clientSecret, ...fields},
      ),
      // google answers 400 invalid_grant when a refresh token is revoked or
      // expired
      signInStatuses: const {400, 401},
    );
    if (reply case {
      'access_token': final String accessToken,
      'expires_in': final int expiresIn,
    }) {
      return (
        accessToken: accessToken,
        refreshToken: switch (reply['refresh_token']) {
          final String token => token,
          _ => null,
        },
        expiresAt: _now()
            .add(Duration(seconds: expiresIn))
            .millisecondsSinceEpoch,
        // what the user ticked; an answer that leaves it out gave it all
        allowsDrive: switch (reply['scope']) {
          final String scope => scope.split(' ').contains(_driveScope),
          _ => true,
        },
      );
    }
    throw DriveUnavailable();
  }

  Future<String> _readEmail(String accessToken) async {
    final reply = await sendForMap(
      () => _client.get(
        Uri.parse(_userInfoUrl),
        headers: {'Authorization': 'Bearer $accessToken'},
      ),
    );
    if (reply['email'] case final String email) return email;
    throw DriveUnavailable();
  }
}

// the page the browser is left with, read at arm's length on a phone
String _buildPage(String heading, String line) =>
    '<!DOCTYPE html><html lang="en"><head><meta charset="utf-8">'
    '<meta name="viewport" content="width=device-width,initial-scale=1">'
    '<title>Konsou</title><style>*{margin:unset}body{position:fixed;inset:0;'
    'display:grid;place-content:center;gap:12px;padding:5vw;'
    'background:#111113;color:#f6f4f5;text-align:center}'
    'h1{font:600 32px sans-serif}p{font:20px sans-serif;color:#a59da1}'
    '</style></head>'
    '<body><h1>$heading</h1><p>$line</p></body></html>';

const _letters =
    'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~';
final _random = Random.secure();

String _randomText(int length) => String.fromCharCodes([
  for (var i = 0; i < length; i++)
    _letters.codeUnitAt(_random.nextInt(_letters.length)),
]);
