import 'package:http/http.dart' as http;
import 'package:konsou/data/databases.dart';
import 'package:konsou/mal/detail_request.dart';
import 'package:konsou/mal/matching.dart';
import 'package:konsou/mal/request_gate.dart';
import 'package:konsou/mal/search_request.dart';

/// Matching for tests: [client] answers its searches and detail fetches, no
/// request waits for another, and [now] is the clock when given. Its
/// [Matching.detailRequest] can be shared with what else fetches.
Matching buildMatching(
  Databases databases,
  http.Client client, {
  DateTime Function()? now,
}) {
  final gate = RequestGate(wait: (_) async {});
  return Matching(
    databases: databases,
    searchRequest: SearchRequest(
      clientId: 'test-client',
      client: client,
      gate: gate,
      details: databases.details,
    ),
    detailRequest: DetailRequest(
      clientId: 'test-client',
      client: client,
      gate: gate,
      details: databases.details,
      now: now,
    ),
    now: now,
  );
}
