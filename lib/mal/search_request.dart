import 'dart:isolate';

import 'package:http/http.dart' as http;

import 'detail_request.dart';
import 'mal_api.dart';
import 'request_gate.dart';
import 'saving_request.dart';
import 'save_details.dart';

/// MAL refuses a query outside these lengths with a 400.
const minQueryLength = 3;

/// Longest search sent to MAL, in characters.
const maxQueryLength = 64;

/// The most titles MAL gives at once for words.
const searchPageSize = 100;

/// The most titles MAL gives at once from its lists.
const listPageSize = 500;

/// The one place a MAL search request is built. Callers send it through the
/// request gate.
Future<http.Response> getSearch(
  http.Client client, {
  required String clientId,
  required String query,
  int limit = 10,
  int offset = 0,
}) => getMal(
  client,
  clientId: clientId,
  path: 'anime',
  query: {
    'q': query,
    'limit': '$limit',
    if (offset > 0) 'offset': '$offset',
    'fields': listFields,
    // MAL hides adult titles from search unless asked; the app shows all
    'nsfw': 'true',
  },
);

List<Map<String, dynamic>>? _readTitles(List<int> bytes) {
  if (readMalBody(bytes)?.json case {'data': final List found}) {
    return [
      for (final result in found)
        if (result is Map &&
            result['node'] is Map<String, dynamic> &&
            result['node']['id'] is int)
          result['node'] as Map<String, dynamic>,
    ];
  }
  return null;
}

// half a megabyte, read where it cannot hold up a frame. A function of its
// own, so nothing but the bytes is sent along
Future<List<Map<String, dynamic>>?> _readTitlesAside(List<int> bytes) =>
    Isolate.run(() => _readTitles(bytes));

/// Asks MAL for titles: by name, saving every title it finds, or a part of
/// one of its long lists, saving none.
class SearchRequest extends SavingRequest {
  SearchRequest({
    required super.clientId,
    required super.client,
    required super.gate,
    required super.details,
    super.now,
  });

  /// The titles MAL found, best first, or null when the search failed. A query
  /// too short for MAL finds nothing without asking; a long one is cut.
  Future<List<Map<String, dynamic>>?> search(
    String query, {
    required Lane lane,
    int limit = 10,
    int offset = 0,
  }) async {
    final runes = query.trim().runes;
    if (runes.length < minQueryLength) return [];
    final sent = String.fromCharCodes(runes.take(maxQueryLength)).trim();
    final http.Response response;
    try {
      response = await gate.send(
        lane,
        () => getSearch(
          client,
          clientId: clientId,
          query: sent,
          limit: limit,
          offset: offset,
        ),
      );
    } on Exception {
      return null;
    }
    if (response.statusCode != 200) return null;
    final titles = _readTitles(response.bodyBytes);
    if (titles == null) return null;
    await savePages(titles, fields: listFields);
    return titles;
  }

  /// Saves [titles] as MAL gave them, asked for with [fields].
  Future<void> savePages(
    List<Map<String, dynamic>> titles, {
    required String fields,
  }) => saveDetails(
    details,
    titles,
    fields: fields,
    savedAt: now(),
    keepFetchedAt: true,
  );

  /// [limit] titles of MAL's list [ranking] from [offset] on, or null when it
  /// could not be asked. Fewer means the list ended.
  Future<List<Map<String, dynamic>>?> listRanked(
    String ranking, {
    int offset = 0,
    int limit = listPageSize,
    bool Function()? wanted,
  }) => _list('anime/ranking', {
    'ranking_type': ranking,
    if (offset > 0) 'offset': '$offset',
    'limit': '$limit',
  }, wanted);

  /// Every title of a season, by MAL's name for it, or null when it could not
  /// be asked.
  Future<List<Map<String, dynamic>>?> listSeason(
    int year,
    String season, {
    bool Function()? wanted,
  }) => _list('anime/season/$year/$season', {
    'sort': 'anime_num_list_users',
    'limit': '$listPageSize',
  }, wanted);

  Future<List<Map<String, dynamic>>?> _list(
    String path,
    Map<String, String> query,
    bool Function()? wanted,
  ) async {
    final http.Response response;
    try {
      response = await gate.send(
        Lane.page,
        () => getMal(
          client,
          clientId: clientId,
          path: path,
          query: {
            ...query,
            'fields': browseFields,
            // MAL hides adult titles unless asked; the app shows all
            'nsfw': 'true',
          },
        ),
        wanted: wanted,
      );
    } on Exception {
      return null;
    }
    // a season MAL has nothing in
    if (response.statusCode == 404) return const [];
    if (response.statusCode != 200) return null;
    return _readTitlesAside(response.bodyBytes);
  }
}
