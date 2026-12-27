import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';

/// The Nekomimi behind [child], looking over its top edge while [up] and
/// ducking when not. It keeps its own colours whatever the accent is. It
/// shows over the status a title was given, over a slider's handle while it is
/// held and over a phone's search key, and nowhere else, so it stays special.
class NekomimiPeek extends StatefulWidget {
  const NekomimiPeek({super.key, required this.up, required this.child});

  final bool up;
  final Widget child;

  @override
  State<NekomimiPeek> createState() => _NekomimiPeekState();
}

class _NekomimiPeekState extends State<NekomimiPeek>
    with SingleTickerProviderStateMixin {
  late final _rise = AnimationController(
    vsync: this,
    duration: Tokens.motionPeek,
    reverseDuration: Tokens.motionDuck,
    value: widget.up ? 1 : 0,
  );

  // it waits for the last one to duck, then pops up a little too far
  late final _lift = CurvedAnimation(
    parent: _rise,
    curve: const Interval(0.2, 1, curve: Cubic(0.3, 1.7, 0.5, 1)),
    reverseCurve: Curves.easeOut,
  );

  @override
  void didUpdateWidget(NekomimiPeek old) {
    super.didUpdateWidget(old);
    if (widget.up == old.up) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _rise.value = widget.up ? 1 : 0;
    } else if (widget.up) {
      _rise.forward();
    } else {
      _rise.reverse();
    }
  }

  @override
  void dispose() {
    _lift.dispose();
    _rise.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned(
        left: 0,
        right: 0,
        top: -Tokens.peekRoom,
        height: Tokens.peekRoom,
        child: IgnorePointer(
          child: ClipRect(
            child: AnimatedBuilder(
              animation: _lift,
              builder: (context, child) => _lift.value <= 0
                  ? const SizedBox.shrink()
                  : OverflowBox(
                      alignment: Alignment.topCenter,
                      minWidth: 0,
                      minHeight: 0,
                      maxHeight: double.infinity,
                      child: Transform.translate(
                        offset: Offset(
                          0,
                          Tokens.peekRoom - Tokens.peekHeight * _lift.value,
                        ),
                        child: child,
                      ),
                    ),
              child: const AppIcon(
                AppIcons.nekomimi,
                size: Tokens.peekSize,
                color: Tokens.nekomimi,
                lineColor: Tokens.nekomimiLine,
              ),
            ),
          ),
        ),
      ),
      widget.child,
    ],
  );
}
