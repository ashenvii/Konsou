import 'dart:io';

import 'package:integration_test/integration_test_driver.dart';

/// Writes the numbers to the folder KONSOU_PERF_OUT names, else to build/.
Future<void> main() => integrationDriver(
  responseDataCallback: (data) => writeResponseData(
    data,
    destinationDirectory: Platform.environment['KONSOU_PERF_OUT'],
  ),
);
