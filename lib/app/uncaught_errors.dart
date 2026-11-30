import 'package:flutter/foundation.dart';

import '../net/log.dart';

/// Sends every error nothing caught to the log: the framework's own (build,
/// layout, paint) and the rest (async code, platform calls). The usual
/// console output stays.
void logUncaughtErrors() {
  final show = FlutterError.onError;
  FlutterError.onError = (details) {
    logError(
      'flutter',
      details.context?.toDescription() ?? details.library ?? 'framework error',
      details.exception,
      details.stack,
    );
    show?.call(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    logError('uncaught', 'outside the framework', error, stack);
    FlutterError.presentError(
      FlutterErrorDetails(exception: error, stack: stack),
    );
    return true;
  };
}
