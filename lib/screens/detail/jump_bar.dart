import '../../components/measure_text.dart';

import 'dart:math';
import 'dart:ui' as ui show Gradient;

import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/widgets.dart';

import '../../app/cover_view.dart';
import '../../app/providers.dart';
import '../../components/app_menu.dart';
import '../../components/app_popover.dart';
import '../../components/cap_centered.dart';
import '../../components/bar_glass.dart';
import '../../components/app_scroll_behavior.dart';
import '../../components/cap_centered_text.dart';
import '../../components/cover_image.dart';
import '../../components/down_fade.dart';
import '../../components/flat_key.dart';
import '../../components/menu_chevron.dart';
import '../../components/motion.dart';
import '../../components/one_line_text.dart';
import '../../components/page_frame.dart';
import '../../components/phone_window.dart';
import '../../components/pressable.dart';
import '../../components/touch_target.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import 'detail_back_button.dart';

/// The Detail page's section names in a row under its top, each jumping to
/// its part of the page, the one in view on a deeper wash. It sticks to
/// the top as the page scrolls, and once [stuck] it becomes the page's bar:
/// the back button, a small cover and the title come in at its left and
/// [status] at its right, over a see-through ground that blurs the page
/// under it, with a soft fade below in place of a line. On a page narrower
/// than [Tokens.phoneWidth] ([twoRows]) they take a row of their own above
/// the names. Names that do not fit go under More; on a phone they are one row
/// to swipe.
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
    this.twoRows = false,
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

  /// A phone width: once stuck, the back button, title and [status] sit in a
  /// row over the names.
  final bool twoRows;

  /// Off on a phone's side, where one row has no room for the title beside the
  /// names.
  final bool keepsTitle;

  /// ⋯ after [status], for a page that keeps it at the top.
  final Widget? more;

  /// One row of the bar.
  static double get height => TouchTarget.keyHeight + 2 * Tokens.space2;

  /// How tall the bar is: two rows once stuck on a phone width, else one.
  static double extentFor({required bool stuck, required bool twoRows}) =>
      stuck && twoRows ? 2 * height : height;

  // the bar's fill runs this far up under the top's foot, so a pixel of
  // rounding between the two while scrolling never shows as a line
  static const _underlap = Tokens.space2;

  static const _miniCover = Tokens.space5;
  static const _titleWidth = Tokens.space5 * 10;

  @override
  Widget build(BuildContext context) {
    final duration = chooseMotionDuration(context, Tokens.motionQuick);
    final names = isPhone(context)
        ? _SwipedSections(this)
        : _Sections(labels: labels, active: active, onJump: onJump);
    final extent = extentFor(stuck: stuck, twoRows: twoRows);

    Widget lead({required bool cover}) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        DetailBackButton(onBack: onBack),
        if (keepsTitle) ...[
          const SizedBox(width: Tokens.space2),
          Flexible(
            child: _TitleKey(
              title: title,
              malId: cover && !hideCover ? malId : null,
              showCover: cover,
              coverWidth: _miniCover,
              onPressed: onTop,
            ),
          ),
        ],
      ],
    );

    final Widget content;
    if (twoRows) {
      content = Column(
        children: [
          if (stuck)
            SizedBox(
              height: height,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final backWidth =
                      Tokens.space2 +
                      (TouchTarget.active
                          ? Tokens.touchTarget
                          : TouchTarget.keyHeight);
                  return Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: lead(cover: false),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: Tokens.space4),
                        // with very large text the keys shrink to fit beside
                        // Back rather than spill off the page
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth:
                                constraints.maxWidth -
                                backWidth -
                                Tokens.space4,
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ?status,
                                if (status != null && more != null)
                                  const SizedBox(width: Tokens.space2),
                                ?more,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          // keyed, so the row over it coming in leaves the names where they
          // were swiped to
          SizedBox(key: const ValueKey('names'), height: height, child: names),
        ],
      );
    } else {
      content = Row(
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
                    child: lead(cover: true),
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
    }

    // the height changes at once, not over time, as the page's header does
    final bar = SizedBox(
      height: extent,
      child: ClipRect(
        child: BackdropFilter(
          enabled: stuck,
          filter: barGlassFilter,
          child: AnimatedContainer(
            duration: duration,
            padding: const EdgeInsets.symmetric(horizontal: PageFrame.edge),
            // on the page's ground under the top; at the top, see-through over
            // the page scrolling under it, with no line
            color: stuck
                ? Tokens.railFill.withValues(alpha: Tokens.barGlassAlpha)
                : Tokens.ground,
            // the line is drawn over the bar, so it takes none of its height
            foregroundDecoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: stuck ? Tokens.line.withValues(alpha: 0) : Tokens.line,
                ),
              ),
            ),
            child: content,
          ),
        ),
      ),
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        const Positioned(
          left: 0,
          right: 0,
          top: -_underlap,
          height: _underlap,
          child: ColoredBox(color: Tokens.ground),
        ),
        bar,
        // a soft edge between the bar and the page under it
        if (stuck)
          Positioned(
            left: 0,
            right: 0,
            top: extent,
            height: Tokens.barFadeHeight,
            child: IgnorePointer(
              child: DownFade(
                colors: [
                  Tokens.railFill.withValues(alpha: Tokens.barFadeAlpha),
                  Tokens.railFill.withValues(alpha: 0),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// The title as a flat key, the small cover at its left: a click goes back
/// to the top of the page.
class _TitleKey extends StatelessWidget {
  const _TitleKey({
    required this.title,
    required this.malId,
    required this.showCover,
    required this.coverWidth,
    required this.onPressed,
  });

  final String title;
  final int? malId;
  final bool showCover;
  final double coverWidth;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final style = AppText.label(Tokens.ink, bold: true);
    // in a phone's top row with no room left for it, the title steps aside
    // for the keys
    return LayoutBuilder(
      builder: (context, constraints) =>
          constraints.maxWidth < TouchTarget.keyHeight + coverWidth
          ? const SizedBox.shrink()
          : _key(style),
    );
  }

  Widget _key(TextStyle style) {
    return Pressable(
      label: title,
      onPressed: onPressed,
      builder: (context, state) => FlatKey(
        words: true,
        lit: state.hovered,
        sunk: state.pressed,
        child: SizedBox(
          height: TouchTarget.keyHeight,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showCover)
                ClipRRect(
                  borderRadius: Tokens.coverCorners,
                  child: SizedBox(
                    width: coverWidth,
                    height: TouchTarget.keyHeight,
                    child: OverflowBox(
                      maxHeight: CoverImage.heightFor(coverWidth),
                      child: CoverView(
                        malId: malId,
                        width: coverWidth,
                        lane: Lane.page,
                      ),
                    ),
                  ),
                ),
              Flexible(
                child: Padding(
                  padding: EdgeInsets.only(
                    left: showCover ? Tokens.space3 : Tokens.space2,
                    right: Tokens.space2,
                  ),
                  child: CapCentered(
                    style: style,
                    child: OneLineText(title, style: style),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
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
        const chevronWidth = Tokens.space2 + Tokens.iconSize;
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
                  _JumpTab(
                    label: labels[i],
                    selected: i == active,
                    onPressed: () => onJump(i),
                  ),
                if (rest.isNotEmpty)
                  AppPopover(
                    gap: Tokens.space1,
                    builder: (context, handle) => _JumpTab(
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
  static final _fade = DownFade.easeIn(Tokens.ground);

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
                _JumpTab(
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

/// One name in the jump bar, a flat key as the Library's tools are: soft ink,
/// the wash under the pointer, and the one in view in full ink on the deeper
/// wash a pressed key has, as a menu row in view. The More tab stays washed
/// while its menu is open.
class _JumpTab extends StatelessWidget {
  const _JumpTab({
    super.key,
    required this.label,
    required this.selected,
    required this.onPressed,
    this.opensMenu = false,
    this.open = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;
  final bool opensMenu;

  /// Its menu is showing.
  final bool open;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      label: label,
      selected: selected,
      expanded: opensMenu ? open : null,
      onPressed: onPressed,
      builder: (context, state) {
        final lit = state.hovered || state.focused || open;
        final ink = selected || lit ? Tokens.ink : Tokens.inkSoft;
        return FlatKey(
          words: true,
          lit: lit || selected,
          litAlpha: selected ? Tokens.flatPressAlpha : Tokens.flatHoverAlpha,
          sunk: state.pressed,
          child: Container(
            height: TouchTarget.keyHeight,
            padding: const EdgeInsets.symmetric(horizontal: Tokens.space4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CapCenteredText(label, style: AppText.label(ink)),
                if (opensMenu) MenuChevron(color: ink, open: open),
              ],
            ),
          ),
        );
      },
    );
  }
}
