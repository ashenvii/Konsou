import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'presence.dart';

/// A sheet up from the window's foot that goes down with a finger.
abstract interface class PulledSheet {
  /// Whether it stands lower than it opens to.
  bool get isPulled;

  /// Moves it [pixels] down, or up when negative, and gives back what is left
  /// over once it stands at its full height.
  double pull(double pixels);

  /// The finger let go, moving at [speed] pixels a second, down when positive:
  /// the sheet closes or springs back.
  void letGo(double speed);
}

/// Whether a sheet let go [pulled] of its height down closes: past its half,
/// or on a quick flick from anywhere. A finger going up always leaves it open.
bool isLetGoToClose({required double pulled, required double speed}) =>
    speed >= Tokens.sheetFlick || (pulled > 0.5 && speed > -_still);

// slower than this a finger counts as still
const _still = 50.0;

/// The sheet that what is inside moves: the lists in it once they are at their
/// top, and each [PullArea]. Null for a panel that is no sheet, so a list in
/// one opened from a sheet does not move the sheet under it.
class SheetPull extends InheritedWidget {
  const SheetPull({super.key, required this.sheet, required super.child});

  final PulledSheet? sheet;

  static PulledSheet? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SheetPull>()?.sheet;

  @override
  bool updateShouldNotify(SheetPull old) => old.sheet != sheet;
}

/// Where a finger takes hold of the sheet it is in. A list inside takes its
/// own drags and hands them on ([SheetPull]).
class PullArea extends StatelessWidget {
  const PullArea({super.key, this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final sheet = SheetPull.maybeOf(context);
    if (sheet == null) return child ?? const SizedBox.shrink();
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      // a key or the dim does it for a screen reader
      excludeFromSemantics: true,
      onVerticalDragUpdate: (drag) => sheet.pull(drag.primaryDelta!),
      onVerticalDragEnd: (drag) => sheet.letGo(drag.primaryVelocity!),
      child: child,
    );
  }
}

/// The short bar at a sheet's top that shows it can be pulled down.
class SheetGrip extends StatelessWidget {
  const SheetGrip({super.key});

  /// The height it takes with the room around it.
  static const height = Tokens.space5;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: Container(
      margin: const EdgeInsets.only(top: Tokens.space2),
      width: Tokens.panelGripWidth,
      height: Tokens.space1,
      decoration: BoxDecoration(
        color: Tokens.ink.withValues(alpha: 0.5),
        borderRadius: Tokens.coverCorners,
      ),
    ),
  );
}

/// Lets a finger pull down a sheet that stands on a [Presence] spring. Let go
/// to close, it goes on from there at the finger's speed once [onClose] hides
/// the Presence; one that [onClose] keeps open, to ask first, springs back.
class PresenceSheet extends StatefulWidget {
  const PresenceSheet({super.key, required this.onClose, required this.child});

  final VoidCallback onClose;
  final Widget child;

  @override
  State<PresenceSheet> createState() => _PresenceSheetState();
}

class _PresenceSheetState extends State<PresenceSheet> implements PulledSheet {
  late PresenceHold _hold;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _hold = Presence.holdOf(context)!;
  }

  double get _height => context.size!.height;

  @override
  bool get isPulled => _hold.shown < 1;

  @override
  double pull(double pixels) {
    if (!_hold.isOpen) return 0;
    final height = _height;
    final from = _hold.shown.clamp(0.0, 1.0);
    final to = (from - pixels / height).clamp(0.0, 1.0);
    _hold.moveTo(to);
    return pixels - (from - to) * height;
  }

  @override
  void letGo(double speed) {
    if (!isPulled || !_hold.isOpen) return;
    final closes = isLetGoToClose(pulled: 1 - _hold.shown, speed: speed);
    _hold.letGo(speed: -speed / _height, back: !closes);
    if (!closes) return;
    widget.onClose();
    // hidden by the owner's next build, which has come after this frame
    SchedulerBinding.instance
      ..addPostFrameCallback((_) {
        if (mounted && _hold.isOpen) _hold.letGo(speed: 0, back: true);
      })
      ..ensureVisualUpdate();
  }

  @override
  Widget build(BuildContext context) =>
      SheetPull(sheet: this, child: widget.child);
}
