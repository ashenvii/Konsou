import 'package:http/http.dart' as http;

import '../data/details_database.dart';
import 'detail_request.dart';
import 'mal_api.dart';
import 'request_gate.dart';
import 'save_details.dart';

/// MAL refuses a query outside these lengths with a 400.
const minQueryLength = 3;

/// Longest search sent to MAL, in characters.
const maxQueryLength = 64;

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

/// Searches MAL by title and saves every title it finds.
class SearchRequest {
  SearchRequest({
    required this.clientId,
    required this.client,
    required this.gate,
    required this.details,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final String clientId;
  final http.Client client;
  final RequestGate gate;
  final DetailsDatabase details;
  final DateTime Function() _now;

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
    if (readMalBody(response.bodyBytes)?.json case {'data': final List found}) {
      final titles = [
        for (final result in found)
          if (result is Map &&
              result['node'] is Map<String, dynamic> &&
              result['node']['id'] is int)
            result['node'] as Map<String, dynamic>,
      ];
      await saveDetails(
        details,
        titles,
        fields: listFields,
        savedAt: _now(),
        keepFetchedAt: true,
      );
      return titles;
    }
    return null;
  }
}
