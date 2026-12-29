import 'dart:math';
import 'dart:ui' as ui show Gradient;

import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/widgets.dart';

import '../../components/app_menu.dart';
import '../../components/app_popover.dart';
import '../../components/app_scroll_behavior.dart';
import '../../components/down_fade.dart';
import '../../components/measure_text.dart';
import '../../components/motion.dart';
import '../../components/phone_window.dart';
import '../../components/tab_key.dart';
import '../../components/word_icon.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';

/// The names of the Detail page's parts in one row, each jumping to its part.
/// Those that do not fit go under More; on a phone they are swiped.
class SectionNames extends StatelessWidget {
  const SectionNames({
    super.key,
    required this.labels,
    required this.active,
    required this.onJump,
  });

  final List<String> labels;

  /// The one in view.
  final int active;
  final ValueChanged<int> onJump;

  @override
  Widget build(BuildContext context) =>
      isPhone(context) ? _SwipedNames(this) : _FittedNames(this);
}

/// As many section names as fit, measured at the current text size, and the
/// rest under More.
class _FittedNames extends StatelessWidget {
  const _FittedNames(this.names);

  final SectionNames names;

  static const _more = 'More';

  @override
  Widget build(BuildContext context) {
    final SectionNames(:labels, :active, :onJump) = names;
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
class _SwipedNames extends StatefulWidget {
  const _SwipedNames(this.names);

  final SectionNames names;

  @override
  State<_SwipedNames> createState() => _SwipedNamesState();
}

class _SwipedNamesState extends State<_SwipedNames> {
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
  void didUpdateWidget(_SwipedNames old) {
    super.didUpdateWidget(old);
    final before = old.names.labels[old.names.active];
    if (widget.names.labels[widget.names.active] != before) _showActive();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // once the names are laid out
  void _showActive({bool slides = true}) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _show(widget.names.active, slides: slides);
      });

  void _show(int index, {bool slides = true}) {
    final name = _keys[widget.names.labels[index]]?.currentContext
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
      for (final label in widget.names.labels)
        label: _keys[label] ?? GlobalKey(),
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
              for (final (i, label) in widget.names.labels.indexed)
                TabKey(
                  key: _keys[label],
                  label: label,
                  selected: i == widget.names.active,
                  onPressed: () {
                    _show(i);
                    widget.names.onJump(i);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}
