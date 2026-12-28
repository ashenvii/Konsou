import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import '../net/net_timings.dart';
import '../net/log.dart';
import 'send_to_google.dart';
import 'sync_errors.dart';

const _files = 'https://www.googleapis.com/drive/v3/files';
const _uploads = 'https://www.googleapis.com/upload/drive/v3/files';
const _sentFields = 'fields=id,version,md5Checksum';

/// A file in the hidden app folder. [version] goes up with every change on
/// Drive's side, so an unchanged version means nothing new to download.
class DriveFile {
  DriveFile(this.id, this.version);

  final String id;
  final String version;
}

/// Reads and writes files in the user's hidden Drive app folder, the same
/// folder the old app used.
class DriveClient {
  DriveClient({required this._client, required this._accessToken});

  final http.Client _client;
  final Future<String> Function({String? refused}) _accessToken;

  /// The same folder, opened with the tokens [accessToken] gives.
  DriveClient withTokens(
    Future<String> Function({String? refused}) accessToken,
  ) => DriveClient(client: _client, accessToken: accessToken);

  /// The file called [name]. Of several, the oldest, or with [newest] the one
  /// written last.
  Future<DriveFile?> findFile(String name, {bool newest = false}) async {
    final url = Uri.parse(_files).replace(
      queryParameters: {
        'spaces': 'appDataFolder',
        'q': "name = '$name' and trashed = false",
        'fields': 'files(id,version)',
        // two devices syncing for the first time can each create the file;
        // all of them settle on the oldest
        'orderBy': newest ? 'modifiedTime desc' : 'createdTime',
      },
    );
    final reply = await _send(() => http.Request('GET', url), sendForMap);
    if (reply['files'] case final List files) {
      return files.isEmpty ? null : _parseFile(files.first);
    }
    throw DriveUnavailable();
  }

  /// The file as it stands now, without what is in it: the cheapest question
  /// Drive answers.
  Future<DriveFile> readFile(String id) async => _parseFile(
    await _send(
      () => http.Request('GET', Uri.parse('$_files/$id?fields=id,version')),
      sendForMap,
    ),
  );

  Future<String> downloadFile(String id) => _send(
    () => http.Request('GET', Uri.parse('$_files/$id?alt=media')),
    sendToGoogle,
    limit: NetTimings.driveFileTimeout,
  );

  Future<DriveFile> createFile(String name, String content) async {
    const boundary = 'konsou-record';
    final fileInfo = jsonEncode({
      'name': name,
      'parents': ['appDataFolder'],
    });
    final url = Uri.parse('$_uploads?uploadType=multipart&$_sentFields');
    final reply = await _send(
      () => http.Request('POST', url)
        ..headers['Content-Type'] = 'multipart/related; boundary=$boundary'
        ..body =
            '--$boundary\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n'
            '$fileInfo\r\n--$boundary\r\nContent-Type: application/json\r\n\r\n'
            '$content\r\n--$boundary--',
      sendForMap,
      limit: NetTimings.driveFileTimeout,
    );
    return _parseUploaded(reply, content);
  }

  Future<DriveFile> updateFile(String id, String content) async {
    final url = Uri.parse('$_uploads/$id?uploadType=media&$_sentFields');
    final reply = await _send(
      () => http.Request('PATCH', url)
        ..headers['Content-Type'] = 'application/json'
        ..body = content,
      sendForMap,
      limit: NetTimings.driveFileTimeout,
    );
    return _parseUploaded(reply, content);
  }

  // Drive says what it holds now; anything but what was sent goes up again
  DriveFile _parseUploaded(Map<String, dynamic> reply, String content) {
    final sum = reply['md5Checksum'];
    if (sum is String && sum != '${md5.convert(utf8.encode(content))}') {
      log('sync', 'drive holds something else than was sent');
      throw DriveUnavailable();
    }
    return _parseFile(reply);
  }

  DriveFile _parseFile(Object? file) => switch (file) {
    {'id': final String id, 'version': final Object version} => DriveFile(
      id,
      '$version',
    ),
    _ => throw DriveUnavailable(),
  };

  // the token is read before sending, so a refresh never eats the timeout. A
  // refused one is refreshed once, since a clock that was wrong when it was
  // saved makes a dead token look good
  Future<T> _send<T>(
    http.Request Function() build,
    Future<T> Function(
      Future<http.Response> Function() request, {
      Set<int> signInStatuses,
      Duration limit,
    })
    send, {
    Duration limit = NetTimings.requestTimeout,
  }) async {
    Future<T> sendWith(String token) => send(
      () async => http.Response.fromStream(
        await _client.send(build()..headers['Authorization'] = 'Bearer $token'),
      ),
      signInStatuses: const {401},
      limit: limit,
    );
    final token = await _accessToken();
    try {
      return await sendWith(token);
    } on SignInNeeded {
      return sendWith(await _accessToken(refused: token));
    }
  }
}
