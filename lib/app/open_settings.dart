import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../components/phone_window.dart';
import '../components/touch_target.dart';
import '../shell/app_rail.dart' show settingsPath;
import 'settings_providers.dart';

/// The name of the part about sync.
const syncPartLabel = 'Sync';

/// The name of the part with import, export and copies.
const dataPartLabel = 'Your data';

/// The name of the part about the app itself.
const aboutPartLabel = 'About';

/// Opens Settings, at the part named [part] when given, also when Settings is
/// open and was scrolled away from it. On a phone it goes over the page, so
/// Back returns to it, and one part asked for from another takes its place.
void openSettings(BuildContext context, [String? part]) {
  if (part != null) {
    // the address may be the one it has already, which tells the page nothing
    ProviderScope.containerOf(
      context,
      listen: false,
    ).read(settingsPartRequestProvider.notifier).ask(part);
  }
  final router = GoRouter.maybeOf(context);
  if (router == null) return;
  final path = Uri(
    path: settingsPath,
    queryParameters: part == null ? null : {'part': part},
  ).toString();
  if (!TouchTarget.active) {
    router.go(path);
    return;
  }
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
