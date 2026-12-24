import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../components/phone_window.dart';
import '../components/touch_target.dart';
import '../shell/app_rail.dart' show settingsPath;

/// Opens Settings. On a phone it goes over the page, so Back returns to it, and
/// [part] names the part to show. One part asked for from another takes its
/// place.
void openSettings(BuildContext context, [String? part]) {
  final router = GoRouter.maybeOf(context);
  if (router == null) return;
  if (!TouchTarget.active) {
    router.go(settingsPath);
    return;
  }
  final path = Uri(
    path: settingsPath,
    queryParameters: part == null ? null : {'part': part},
  ).toString();
  final here = router.state.uri;
  if (here.path != settingsPath) {
    router.push(path);
    return;
  }
  final shown = here.queryParameters['part'];
  if (part == null || part == shown) return;
  // a tablet has every part on the one page, with no front to go back to
  if (shown == null && isPhone(context)) {
    router.push(path);
  } else {
    router.pushReplacement(path);
  }
}
