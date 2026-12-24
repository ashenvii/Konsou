import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../components/touch_target.dart';
import '../shell/app_rail.dart' show settingsPath;

/// Opens Settings, at the part named [part] when given. On a phone it goes
/// over the page, so Back returns to it.
void openSettings(BuildContext context, [String? part]) {
  final router = GoRouter.maybeOf(context);
  if (router == null) return;
  final path = Uri(
    path: settingsPath,
    queryParameters: part == null ? null : {'part': part},
  ).toString();
  if (!TouchTarget.active) {
    router.go(path);
  } else if (router.state.uri.path != settingsPath) {
    router.push(path);
  }
}
