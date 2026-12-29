import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:konsou/sync/google_sign_in.dart';
import 'package:konsou/sync/packed_record.dart';

/// A file in the fake app folder.
class FakeDriveFile {
  FakeDriveFile(this.name, this.content);

  final String name;
  String content;
  int version = 1;
}

/// Google's token endpoint and Drive's app folder, answering in the shapes
/// the Drive v3 and OAuth documentation give. Nothing leaves the test.
class FakeGoogle {
  final files = <String, FakeDriveFile>{};
  final asked = <String>[];
  var validToken = 'token-1';
  var refreshAnswer = 200;

  /// How many of the next asks for a token or the account find no answer, as
  /// on a phone whose app is not in front.
  var deafFor = 0;

  /// What the user allowed on Google's page, null for an answer without it.
  String? scope;

  /// Damages what is sent up, as it is kept.
  String Function(String content)? spoil;
  int? driveFailure;
  int? uploadFailure;
  var failureBody = '';

  /// Runs when a new token is asked for, before it is given.
  Future<void> Function()? onRefresh;
  var uploads = 0;
  var _nextId = 1;

  /// Files are kept oldest first, the order `orderBy=createdTime` asks for.
  void addFile(String name, String content) =>
      files['id-${_nextId++}'] = FakeDriveFile(name, content);

  FakeDriveFile? file(String name) {
    for (final file in files.values) {
      if (file.name == name) return file;
    }
    return null;
  }

  /// What is inside the synced file, or the one with [id].
  String readRecord({String? id}) =>
      unpackRecord((id == null ? file('record.json') : files[id])!.content);

  late final http.Client client = MockClient(_answer);

  Future<http.Response> _answer(http.Request request) async {
    final url = request.url;
    asked.add('${request.method} ${url.host}${url.path}');
    if (deafFor > 0 && url.path != '/drive/v3/files') {
      deafFor--;
      throw http.ClientException('no answer');
    }
    if (url.host == 'oauth2.googleapis.com') return _token(request);
    if (url.path == '/oauth2/v2/userinfo') {
      return _json({'email': 'owner@example.com'});
    }
    if (request.headers['Authorization'] != 'Bearer $validToken') {
      return http.Response('', 401);
    }
    final failure = driveFailure;
    if (failure != null) return http.Response('', failure);

    final segments = url.pathSegments;
    if (request.method == 'GET' && segments.last == 'files') {
      final name = RegExp(r"name = '([^']+)'")
          .firstMatch(url.queryParameters['q']!)!;
      return _json({
        'files': [
          for (final MapEntry(:key, :value)
              in url.queryParameters['orderBy'] == 'createdTime'
                  ? files.entries
                  : files.entries.toList().reversed)
            if (value.name == name.group(1))
              {'id': key, 'version': '${value.version}'},
        ],
      });
    }
    if (request.method == 'GET' && !files.containsKey(segments.last)) {
      return http.Response('', 404);
    }
    if (request.method == 'GET' && url.queryParameters['alt'] != 'media') {
      return _uploaded(segments.last);
    }
    if (request.method == 'GET') {
      return http.Response.bytes(
        utf8.encode(files[segments.last]!.content),
        200,
      );
    }
    final failedUpload = uploadFailure;
    if (failedUpload != null) return http.Response(failureBody, failedUpload);
    if (request.method == 'POST') {
      final parts = request.body.split('\r\n\r\n');
      final metadata = jsonDecode(parts[1].split('\r\n').first) as Map;
      final content = parts[2].split('\r\n--').first;
      addFile(metadata['name'] as String, spoil?.call(content) ?? content);
      uploads++;
      return _uploaded(files.keys.last);
    }
    final file = files[segments.last]!;
    file
      ..content = spoil?.call(request.body) ?? request.body
      ..version += 1;
    uploads++;
    return _uploaded(segments.last);
  }

  http.Response _uploaded(String id) => _json({
    'id': id,
    'version': '${files[id]!.version}',
    'md5Checksum': '${md5.convert(utf8.encode(files[id]!.content))}',
  });

  Future<http.Response> _token(http.Request request) async {
    final fields = request.bodyFields;
    if (fields['grant_type'] == 'refresh_token') {
      await onRefresh?.call();
      if (refreshAnswer != 200) {
        return http.Response('{"error":"invalid_grant"}', refreshAnswer);
      }
      validToken = 'token-refreshed';
      return _json({'access_token': validToken, 'expires_in': 3600});
    }
    return _json({
      'access_token': validToken,
      'refresh_token': 'refresh-1',
      'expires_in': 3600,
      'scope': ?scope,
    });
  }

  http.Response _json(Object body) => http.Response(
    jsonEncode(body),
    200,
    headers: {'content-type': 'application/json'},
  );
}

/// A saved sign-in [google] accepts, good for an hour from now.
GoogleTokens buildTokens(FakeGoogle google) => GoogleTokens(
  accessToken: google.validToken,
  refreshToken: 'refresh-1',
  expiresAt: DateTime.now()
      .add(const Duration(hours: 1))
      .millisecondsSinceEpoch,
  email: 'owner@example.com',
);

/// Plays the browser: the user says yes at once, and Google sends it back to
/// the port Konsou listens on.
Future<void> sayYesInBrowser(Uri url) async {
  final back = Uri.parse(url.queryParameters['redirect_uri']!).replace(
    queryParameters: {'code': 'code-1', 'state': url.queryParameters['state']!},
  );
  unawaited(() async {
    final client = HttpClient();
    final request = await client.getUrl(back);
    await (await request.close()).drain<void>();
    client.close();
  }());
}

class MemoryTokenStore implements TokenStore {
  GoogleTokens? tokens;

  @override
  Future<GoogleTokens?> read() async => tokens;

  @override
  Future<void> write(GoogleTokens tokens) async => this.tokens = tokens;

  @override
  Future<void> clear() async => tokens = null;
}
