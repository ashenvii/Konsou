import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:konsou/app/keys.dart';
import 'package:konsou/app/services.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/mal/request_gate.dart';

import 'fake_google.dart';

/// Services over [databases] for tests. MAL answers through [client] and its
/// requests do not wait for each other; Google is off. An empty [malClientId]
/// turns MAL off too.
Services buildServices(
  Databases databases,
  Directory folder, {
  required http.Client client,
  String malClientId = 'mal',
  RequestGate? gate,
}) => Services(
  databases: databases,
  keys: Keys(
    malClientId: malClientId,
    googleClientId: '',
    googleClientSecret: '',
  ),
  coversFolder: Directory('${folder.path}/covers'),
  client: client,
  tokenStore: MemoryTokenStore(),
  openBrowser: (_) async {},
  gate: gate ?? RequestGate(gap: Duration.zero),
);

/// Services over [databases] with MAL and Google off: nothing is fetched, so
/// only the test's own writes change what is shown.
Services buildOfflineServices(Databases databases, Directory folder) =>
    buildServices(
      databases,
      folder,
      client: MockClient((_) async => http.Response('', 404)),
      malClientId: '',
    );
