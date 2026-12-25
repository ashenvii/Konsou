import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../screens/support/nekomimi_goodbye.dart';
import 'open_support.dart';

/// Has the Nekomimi wave once over whatever page is there after Support was
/// left. He is gone at once when it is opened again.
class GoodbyePlace extends StatefulWidget {
  const GoodbyePlace({super.key});

  @override
  State<GoodbyePlace> createState() => _GoodbyePlaceState();
}

class _GoodbyePlaceState extends State<GoodbyePlace> {
  GoRouter? _router;
  var _open = false;
  var _waves = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final router = GoRouter.of(context);
    if (router == _router) return;
    _router?.routerDelegate.removeListener(_follow);
    _router = router..routerDelegate.addListener(_follow);
  }

  void _follow() {
    final open = _router?.state.uri.path == supportPath;
    if (open == _open) return;
    _open = open;
    final waves = !open && !MediaQuery.disableAnimationsOf(context);
    if (waves != _waves) setState(() => _waves = waves);
  }

  @override
  void dispose() {
    _router?.routerDelegate.removeListener(_follow);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _waves
      ? SafeArea(
          child: NekomimiGoodbye(onGone: () => setState(() => _waves = false)),
        )
      : const SizedBox.shrink();
}
