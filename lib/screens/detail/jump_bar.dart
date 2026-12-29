import 'package:flutter/widgets.dart';

import '../../components/bar_glass.dart';
import '../../components/down_fade.dart';
import '../../components/motion.dart';
import '../../components/page_frame.dart';
import '../../components/touch_target.dart';
import '../../design/tokens.dart';
import 'bar_title.dart';
import 'detail_back_button.dart';
import 'section_names.dart';

/// The Detail page's section names in a row under its top, each jumping to
/// its part of the page, the one in view on a deeper wash. It sticks to
/// the top as the page scrolls, and once [stuck] it becomes the page's bar:
/// the back button, a small cover and the title come in at its left and
/// [status] at its right, over a see-through ground that blurs the page
/// under it, with a soft fade below in place of a line. On a page narrower
/// than [Tokens.phoneWidth] it is the names alone and sticks under the
/// `PhoneHeading`, its glass coming in with that ([rise]) from the page's top
/// down to the names' foot.
class JumpBar extends StatelessWidget {
  const JumpBar({
    super.key,
    required this.title,
    required this.labels,
    required this.active,
    required this.stuck,
    required this.onJump,
    required this.onBack,
    required this.onTop,
    this.malId,
    this.status,
    this.rise,
    this.keepsTitle = true,
    this.more,
  });

  final String title;
  final List<String> labels;
  final int active;
  final bool stuck;
  final ValueChanged<int> onJump;
  final VoidCallback onBack;

  /// The title was clicked: back to the top.
  final VoidCallback onTop;

  /// The title whose cover shows small beside its name; null for none.
  final int? malId;
  final Widget? status;

  /// How far a phone's heading is in, from 0 to 1; null where the bar is the
  /// page's whole heading.
  final Animation<double>? rise;

  /// Off on a phone's side, where one row has no room for the title beside the
  /// names.
  final bool keepsTitle;

  /// ⋯ after [status], for a page that keeps it at the top.
  final Widget? more;

  /// One row of the bar.
  static double get height => TouchTarget.keyHeight + 2 * Tokens.space2;

  static const _titleWidth = Tokens.space5 * 10;

  @override
  Widget build(BuildContext context) {
    final names = SectionNames(labels: labels, active: active, onJump: onJump);
    return switch (rise) {
      final rise? => _buildUnderHeading(rise, names),
      null => _buildWhole(context, names),
    };
  }

  static Widget _fadeUnder(double share) => Positioned(
    left: 0,
    right: 0,
    top: height,
    height: Tokens.barFadeHeight,
    child: IgnorePointer(
      child: DownFade(
        colors: [
          Tokens.railFill.withValues(alpha: Tokens.barFadeAlpha * share),
          Tokens.railFill.withValues(alpha: 0),
        ],
      ),
    ),
  );

  Widget _buildUnderHeading(Animation<double> rise, Widget names) =>
      AnimatedBuilder(
        animation: rise,
        builder: (context, names) {
          final share = rise.value;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              // one sheet, from over the page's top, which cuts it off: the
              // names may be anywhere on their way
              if (share > 0)
                Positioned(
                  left: 0,
                  right: 0,
                  top: -MediaQuery.sizeOf(context).height,
                  bottom: 0,
                  child: ClipRect(
                    child: BackdropFilter(
                      filter: share == 1
                          ? barGlassFilter
                          : buildBarGlass(share),
                      child: ColoredBox(
                        color: Tokens.railFill.withValues(
                          alpha: Tokens.barGlassAlpha * share,
                        ),
                      ),
                    ),
                  ),
                ),
              // keyed, so the glass coming in under them leaves the names
              // where they were swiped to
              DecoratedBox(
                key: const ValueKey('names'),
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: Tokens.line.withValues(
                        alpha: Tokens.line.a * (1 - share),
                      ),
                    ),
                  ),
                ),
                child: names,
              ),
              if (share > 0) _fadeUnder(share),
            ],
          );
        },
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: PageFrame.edge),
          child: names,
        ),
      );

  Widget _buildWhole(BuildContext context, Widget names) {
    final duration = chooseMotionDuration(context, Tokens.motionQuick);
    final content = Row(
      children: [
        // the page's own bar slides in from the left once it is at the top
        TweenAnimationBuilder<double>(
          tween: Tween(end: stuck ? 1 : 0),
          duration: duration,
          curve: Curves.easeOut,
          builder: (context, share, child) => ClipRect(
            child: Align(
              alignment: Alignment.centerLeft,
              // with no title the back button's room is kept from the start,
              // so the names never move
              widthFactor: keepsTitle ? share : 1,
              child: Opacity(opacity: share, child: child),
            ),
          ),
          child: IgnorePointer(
            ignoring: !stuck,
            child: ExcludeFocus(
              excluding: !stuck,
              child: Padding(
                padding: const EdgeInsets.only(right: Tokens.space4),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: _titleWidth + TouchTarget.keyHeight,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DetailBackButton(onBack: onBack),
                      if (keepsTitle) ...[
                        const SizedBox(width: Tokens.space2),
                        Flexible(
                          child: BarTitle(
                            title: title,
                            malId: malId,
                            onPressed: onTop,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        Expanded(child: names),
        if (status != null)
          AnimatedOpacity(
            opacity: stuck ? 1 : 0,
            duration: duration,
            // hidden until the bar is at the top: no clicks, no focus
            child: IgnorePointer(
              ignoring: !stuck,
              child: ExcludeFocus(
                excluding: !stuck,
                child: Padding(
                  padding: const EdgeInsets.only(left: Tokens.space4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      status!,
                      if (more != null) ...[
                        const SizedBox(width: Tokens.space2),
                        // its room is kept while it floats over the page
                        stuck
                            ? more!
                            : const SizedBox(width: Tokens.touchTarget),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        SizedBox(
          height: height,
          child: ClipRect(
            child: BackdropFilter(
              enabled: stuck,
              filter: barGlassFilter,
              child: AnimatedContainer(
                duration: duration,
                padding: const EdgeInsets.symmetric(horizontal: PageFrame.edge),
                // on the page's own ground under the top; at the top,
                // see-through over the page scrolling under it, with no line
                color: Tokens.railFill.withValues(
                  alpha: stuck ? Tokens.barGlassAlpha : 0,
                ),
                // the line is drawn over the bar, so it takes none of its
                // height
                foregroundDecoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: stuck
                          ? Tokens.line.withValues(alpha: 0)
                          : Tokens.line,
                    ),
                  ),
                ),
                child: content,
              ),
            ),
          ),
        ),
        // a soft edge between the bar and the page under it
        if (stuck) _fadeUnder(1),
      ],
    );
  }
}
