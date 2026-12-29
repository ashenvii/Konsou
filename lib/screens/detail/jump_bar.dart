import '../../components/measure_text.dart';

import 'dart:math';
import 'dart:ui' as ui show Gradient;

import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/widgets.dart';

import '../../components/app_menu.dart';
import '../../components/app_popover.dart';
import '../../components/bar_glass.dart';
import '../../components/app_scroll_behavior.dart';
import '../../components/down_fade.dart';
import '../../components/motion.dart';
import '../../components/page_frame.dart';
import '../../components/phone_window.dart';
import '../../components/tab_key.dart';
import '../../components/touch_target.dart';
import '../../components/word_icon.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import 'detail_back_button.dart';
import 'bar_title.dart';

/// The Detail page's section names in a row under its top, each jumping to
/// its part of the page, the one in view on a deeper wash. It sticks to
/// the top as the page scrolls, and once [stuck] it becomes the page's bar:
/// the back button, a small cover and the title come in at its left and
/// [status] at its right, over a see-through ground that blurs the page
/// under it, with a soft fade below in place of a line. Names that do not fit
/// go under More; on a phone they are one row to swipe. On a page narrower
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
    this.hideCover = false,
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
  final int? malId;

  /// Streamer mode on an adult title: no cover.
  final bool hideCover;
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
    final names = isPhone(context)
        ? _SwipedSections(this)
        : _Sections(labels: labels, active: active, onJump: onJump);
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
                            malId: hideCover ? null : malId,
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

/// As many section names as fit, measured at the current text size, and the
/// rest under More.
class _Sections extends StatelessWidget {
  const _Sections({
    required this.labels,
    required this.active,
    required this.onJump,
  });

  final List<String> labels;
  final int active;
  final ValueChanged<int> onJump;

  static const _more = 'More';

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    double widthOf(String label) =>
        measureText(
          label,
          AppText.label(Tokens.ink),
          textScaler: scaler,
        ).width +
        2 * Tokens.space4;

    return LayoutBuilder(
      builder: (context, constraints) {
        final widths = [for (final label in labels) widthOf(label)];
        // the overflow tab shows the active name when it is in there, so it
        // gets room for the widest name it might show
        final chevronWidth = Tokens.space2 + WordIcon.sizeFor(scaler);
        var shown = labels.length;
        if (widths.fold(0.0, (sum, width) => sum + width) >
            constraints.maxWidth) {
          final moreWidth = widthOf(_more);
          var fitted = labels.length;
          do {
            shown = fitted;
            var overflowWidth = moreWidth;
            for (var i = shown; i < labels.length; i++) {
              overflowWidth = max(overflowWidth, widths[i]);
            }
            var used = overflowWidth + chevronWidth;
            fitted = 0;
            while (fitted < shown &&
                used + widths[fitted] <= constraints.maxWidth) {
              used += widths[fitted];
              fitted++;
            }
          } while (fitted < shown);
        }
        final rest = [for (var i = shown; i < labels.length; i++) i];
        // clipped, not spilled, in a window too narrow even for More
        return ClipRect(
          child: OverflowBox(
            alignment: Alignment.centerLeft,
            maxWidth: double.infinity,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < shown; i++)
                  TabKey(
                    label: labels[i],
                    selected: i == active,
                    onPressed: () => onJump(i),
                  ),
                if (rest.isNotEmpty)
                  AppPopover(
                    gap: Tokens.space1,
                    builder: (context, handle) => TabKey(
                      label: rest.contains(active) ? labels[active] : _more,
                      selected: rest.contains(active),
                      opensMenu: true,
                      open: handle.isOpen,
                      onPressed: handle.open,
                    ),
                    popoverBuilder: (context, handle) => AppMenu(
                      entries: [
                        for (final i in rest)
                          MenuEntry(
                            label: labels[i],
                            selected: i == active,
                            onPressed: () {
                              handle.close();
                              onJump(i);
                            },
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Every section name in one row to swipe, on a phone. The names fade out at
/// a side with more of them, and the one in view comes to the middle by
/// itself, unless a finger is moving the row.
class _SwipedSections extends StatefulWidget {
  const _SwipedSections(this.bar);

  final JumpBar bar;

  @override
  State<_SwipedSections> createState() => _SwipedSectionsState();
}

class _SwipedSectionsState extends State<_SwipedSections> {
  final _controller = ScrollController();
  var _keys = <String, GlobalKey>{};

  // kept while the row moves between its ends, where both fades are whole
  Shader? _shader;
  (double, double, double)? _fades;

  static const _fadeWidth = 2 * Tokens.space4;

  // a mask: only the alpha counts, the colour is any opaque one
  static List<Color> get _fade => DownFade.easeIn(Tokens.ground);

  @override
  void initState() {
    super.initState();
    _showActive(slides: false);
  }

  @override
  void didUpdateWidget(_SwipedSections old) {
    super.didUpdateWidget(old);
    final before = old.bar.labels[old.bar.active];
    if (widget.bar.labels[widget.bar.active] != before) _showActive();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // once the names are laid out
  void _showActive({bool slides = true}) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _show(widget.bar.active, slides: slides);
      });

  void _show(int index, {bool slides = true}) {
    final name = _keys[widget.bar.labels[index]]?.currentContext
        ?.findRenderObject();
    if (name == null || !_controller.hasClients) return;
    final position = _controller.position;
    // a finger is dragging the row, or has just flung it
    if (position.userScrollDirection != ScrollDirection.idle) return;
    // asked of this row alone: Scrollable.ensureVisible moves the page too
    position.ensureVisible(
      name,
      alignment: 0.5,
      duration: slides
          ? chooseMotionDuration(context, Tokens.motionSlide)
          : Duration.zero,
      curve: Curves.easeOut,
    );
  }

  // as wide as what is still hidden, up to [_fadeWidth], so it grows in as
  // the row moves off its end
  Shader _fadeEnds(Rect bounds) {
    final position = _controller.position;
    final left = min(position.extentBefore, _fadeWidth) / bounds.width;
    final right = min(position.extentAfter, _fadeWidth) / bounds.width;
    final fades = (bounds.width, left, right);
    if (_shader case final shader? when fades == _fades) return shader;
    _fades = fades;
    final last = _fade.length - 1;
    return _shader = ui.Gradient.linear(
      bounds.topLeft,
      bounds.topRight,
      [
        if (left > 0) ..._fade else _fade.last,
        if (right > 0) ..._fade.reversed else _fade.last,
      ],
      [
        if (left > 0)
          for (var i = 0; i <= last; i++) left * i / last
        else
          0,
        if (right > 0)
          for (var i = last; i >= 0; i--) 1 - right * i / last
        else
          1,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    _keys = {
      for (final label in widget.bar.labels) label: _keys[label] ?? GlobalKey(),
    };
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => ShaderMask(
        blendMode: BlendMode.dstIn,
        // a new function each time, or the mask is not drawn again
        shaderCallback: (bounds) => _fadeEnds(bounds),
        child: child,
      ),
      child: ScrollConfiguration(
        // the app's bounce, but still when every name fits
        behavior: ScrollConfiguration.of(context)
            .copyWith(scrollbars: false, physics: AppScrollBehavior.bounce),
        child: SingleChildScrollView(
          controller: _controller,
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final (i, label) in widget.bar.labels.indexed)
                TabKey(
                  key: _keys[label],
                  label: label,
                  selected: i == widget.bar.active,
                  onPressed: () {
                    _show(i);
                    widget.bar.onJump(i);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}
