import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../net/log.dart';
import '../net/net_timings.dart';
import 'sync_errors.dart';

/// Sends one request to Google and returns the answer's text. A status in
/// [signInStatuses] means the sign-in is gone, and a refusal for want of room
/// is [DriveFull]; any other error status, a dropped connection, no answer
/// within [limit] or a failed TLS handshake is [DriveUnavailable].
Future<String> sendToGoogle(
  Future<http.Response> Function() request, {
  Set<int> signInStatuses = const {},
  Duration limit = NetTimings.requestTimeout,
}) async {
  final http.Response response;
  try {
    response = await request().timeout(limit);
  } on Exception catch (error) {
    if (error is! TimeoutException &&
        error is! IOException &&
        error is! http.ClientException) {
      rethrow;
    }
    log('sync', 'google not reached: ${error.runtimeType}');
    throw DriveUnavailable();
  }
  if (signInStatuses.contains(response.statusCode)) throw SignInNeeded();
  if (response.statusCode >= 300) {
    log('sync', 'google status ${response.statusCode}');
    if (response.statusCode == 403 && _isOutOfRoom(response.bodyBytes)) {
      throw DriveFull();
    }
    throw DriveUnavailable(response.statusCode);
  }
  // drive sends no charset on file content, and http would fall back to latin-1
  return utf8.decode(response.bodyBytes);
}

// a 403 also stands for too many requests, which pass by themselves
bool _isOutOfRoom(List<int> body) {
  try {
    return switch (jsonDecode(utf8.decode(body))) {
      {'error': {'errors': [{'reason': 'storageQuotaExceeded'}, ...]}} => true,
      _ => false,
    };
  } on FormatException {
    return false;
  }
}

/// [sendToGoogle] for an answer that must be a JSON object. Anything else,
/// such as an html page sent with 200, is [DriveUnavailable].
Future<Map<String, dynamic>> sendForMap(
  Future<http.Response> Function() request, {
  Set<int> signInStatuses = const {},
  Duration limit = NetTimings.requestTimeout,
}) async {
  final text = await sendToGoogle(
    request,
    signInStatuses: signInStatuses,
    limit: limit,
  );
  Object? decoded;
  try {
    decoded = jsonDecode(text);
  } on FormatException {
    decoded = null;
  }
  if (decoded is Map<String, dynamic>) return decoded;
  log('sync', 'google answer was not json');
  throw DriveUnavailable();
}
