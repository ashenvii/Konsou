import 'dart:math' show max;
import 'dart:ui' show lerpDouble;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../components/bar_glass.dart';
import '../../components/page_frame.dart';
import '../../components/touch_target.dart';
import '../../design/tokens.dart';
import 'detail_back_button.dart';
import 'jump_bar.dart';
import 'bar_title.dart';

/// The top row of the Detail page on a phone width. The back button and
/// [more] are there all the time. Under them the page's top shows until the
/// section names come up ([rise], from 0 to 1): the two move up into the bar,
/// and the title and [status] rise into it between them.
class PhoneHeading extends StatelessWidget {
  const PhoneHeading({
    super.key,
    required this.title,
    required this.rise,
    required this.onBack,
    required this.onTop,
    this.status,
    this.more,
  });

  final String title;
  final Animation<double> rise;
  final VoidCallback onBack;

  /// The title was tapped: back to the top.
  final VoidCallback onTop;

  /// The user's status key.
  final Widget? status;
  final Widget? more;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: rise,
    builder: (context, _) {
      final share = rise.value;
      final here = share >= 0.5;
      final shown = _comes.transform(share);
      Widget come(Widget child) => FadeTransition(
        opacity: AlwaysStoppedAnimation(shown),
        child: Transform.translate(
          offset: Offset(0, Tokens.headingRise * (1 - shown)),
          child: IgnorePointer(
            ignoring: !here,
            child: ExcludeFocus(excluding: !here, child: child),
          ),
        ),
      );
      return Stack(
        children: [
          // what has scrolled under the bar is not pressed through it
          if (here)
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: JumpBar.height,
              child: const Listener(behavior: HitTestBehavior.opaque),
            ),
          Padding(
            key: const ValueKey('row'),
            padding: EdgeInsets.fromLTRB(
              PageFrame.edge,
              lerpDouble(
                PageFrame.edge,
                (JumpBar.height - _keyRoom) / 2,
                share,
              )!,
              PageFrame.edge,
              0,
            ),
            child: SizedBox(
              height: _keyRoom,
              child: Row(
                children: [
                  GlassKeyGround(
                    share: 1 - share,
                    child: DetailBackButton(onBack: onBack),
                  ),
                  const SizedBox(width: Tokens.space2),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: come(
                        BarTitle(
                          title: title,
                          showCover: false,
                          onPressed: onTop,
                        ),
                      ),
                    ),
                  ),
                  if (status case final status?) ...[
                    const SizedBox(width: Tokens.space2),
                    come(status),
                  ],
                  if (more case final more?) ...[
                    const SizedBox(width: Tokens.space2),
                    GlassKeyGround(share: 1 - share, child: more),
                  ],
                ],
              ),
            ),
          ),
        ],
      );
    },
  );

  // once the keys of the page's top have gone from their place
  static const _comes = Interval(0.4, 1);

  // a key with what a finger can hit round it
  static double get _keyRoom =>
      TouchTarget.active ? Tokens.touchTarget : TouchTarget.keyHeight;
}

/// Holds [child] over the top of the page's scroll view, on everything after
/// it, taking no room of its own. A header pinned after it stops [taken] under
/// the top.
class SliverOverTop extends SingleChildRenderObjectWidget {
  const SliverOverTop({super.key, required this.taken, required super.child});

  final double taken;

  @override
  RenderSliverOverTop createRenderObject(BuildContext context) =>
      RenderSliverOverTop(taken);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderSliverOverTop renderObject,
  ) => renderObject.taken = taken;
}

/// Lays its child over the top of the page, without moving what is under it.
class RenderSliverOverTop extends RenderSliverSingleBoxAdapter {
  RenderSliverOverTop(this._taken);

  double _taken;
  set taken(double value) {
    if (value == _taken) return;
    _taken = value;
    markNeedsLayout();
  }

  @override
  double childMainAxisPosition(RenderBox child) => 0;

  @override
  void performLayout() {
    child!.layout(constraints.asBoxConstraints(), parentUsesSize: true);
    final room = constraints.remainingPaintExtent;
    geometry = SliverGeometry(
      // it stays as the page is pulled down past its top
      paintOrigin: constraints.overlap,
      paintExtent: _taken.clamp(0.0, room),
      layoutExtent: 0,
      maxPaintExtent: _taken,
      maxScrollObstructionExtent: _taken,
      hitTestExtent: max(_taken, child!.size.height).clamp(0.0, room),
    );
  }
}
