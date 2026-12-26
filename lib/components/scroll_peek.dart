import 'dart:async';
import 'dart:math' show min;

import 'package:flutter/widgets.dart';

import '../design/timings.dart';
import '../design/tokens.dart';

/// Moves the view [controller] scrolls a little way down and back once it has
/// opened, to show there is more under its foot. Not when all of it fits, not
/// with animations off, and a finger or a wheel takes over at once.
class ScrollPeek extends StatefulWidget {
  const ScrollPeek({super.key, required this.controller, required this.child});

  final ScrollController controller;
  final Widget child;

  @override
  State<ScrollPeek> createState() => _ScrollPeekState();
}

class _ScrollPeekState extends State<ScrollPeek> {
  late final Timer _wait = Timer(Timings.scrollPeekWait, _peek);

  @override
  void initState() {
    super.initState();
    _wait;
  }

  @override
  void dispose() {
    _wait.cancel();
    super.dispose();
  }

  Future<void> _peek() async {
    final controller = widget.controller;
    if (!controller.hasClients || MediaQuery.disableAnimationsOf(context)) {
      return;
    }
    final position = controller.position;
    final far = min(Tokens.scrollPeek, position.maxScrollExtent);
    if (far <= 0 ||
        position.pixels != 0 ||
        position.isScrollingNotifier.value) {
      return;
    }
    await controller.animateTo(
      far,
      duration: Tokens.motionPeekDown,
      curve: Curves.easeOutCubic,
    );
    // somebody scrolled meanwhile
    if (!mounted || !controller.hasClients || controller.offset != far) return;
    await controller.animateTo(
      0,
      duration: Tokens.motionPeekBack,
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
