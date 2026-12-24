import 'package:flutter/widgets.dart';

/// [child] clear of a phone's status bar, camera and gesture bar, and told
/// that what is left is the whole window: SafeArea alone still reports the
/// bars as room, so a sheet or a card measured by the window came out too
/// tall. With [foot] off it runs on to the window's foot, for a sheet that
/// keeps clear of the gesture bar itself.
class SafeRoom extends StatelessWidget {
  const SafeRoom({super.key, this.foot = true, required this.child});

  final bool foot;
  final Widget child;

  /// The system bars at the window's edges, also inside a [SafeRoom], whose
  /// own reading of them is none.
  static EdgeInsets readBars(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Bars>()?.bars ??
      MediaQuery.maybePaddingOf(context) ??
      EdgeInsets.zero;

  @override
  Widget build(BuildContext context) {
    final bars = MediaQuery.paddingOf(context);
    final room = (foot ? bars : bars.copyWith(bottom: 0)).deflateSize(
      MediaQuery.sizeOf(context),
    );
    return _Bars(
      bars: readBars(context),
      child: SafeArea(
        bottom: foot,
        child: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(size: room),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _Bars extends InheritedWidget {
  const _Bars({required this.bars, required super.child});

  final EdgeInsets bars;

  @override
  bool updateShouldNotify(_Bars old) => old.bars != bars;
}
