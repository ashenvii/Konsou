import 'package:http/http.dart' as http;

import '../data/details_database.dart';
import 'request_gate.dart';

/// What a MAL request that saves its answer to details.db needs: the app's
/// client ID, the HTTP client, the gate every call goes through, the details
/// database and the clock its save is stamped with.
abstract class SavingRequest {
  SavingRequest({
    required this.clientId,
    required this.client,
    required this.gate,
    required this.details,
    DateTime Function()? now,
  }) : now = now ?? DateTime.now;

  final String clientId;
  final http.Client client;
  final RequestGate gate;
  final DetailsDatabase details;

  /// The time a save is stamped with; tests pass their own.
  final DateTime Function() now;
}
