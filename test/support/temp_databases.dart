import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/data/databases.dart';

/// Opens both databases in a fresh temp folder, closed and deleted when the
/// test ends. Call it from setUp or a test.
Future<Databases> openTempDatabases() async {
  final folder = Directory.systemTemp.createTempSync('konsou_test');
  final databases = await openDatabases(folder);
  addTearDown(() async {
    await databases.close();
    folder.deleteSync(recursive: true);
  });
  return databases;
}
