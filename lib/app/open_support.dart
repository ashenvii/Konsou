import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Route of Support: a page on the PC, a panel over the page on a phone.
const supportPath = '/support';

/// Opens Support over the page showing, so Back returns to it. While it is
/// open already it stays as it is.
void openSupport(BuildContext context) {
  final router = GoRouter.maybeOf(context);
  if (router == null || router.state.uri.path == supportPath) return;
  router.push(supportPath);
}
