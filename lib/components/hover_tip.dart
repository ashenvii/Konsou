import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'hover_delays_state.dart';
import 'floating_panel.dart';
import 'popover_placement.dart';
import 'fading_portal.dart';
import 'key_cap.dart';
import 'measure_text.dart';

/// Says in words what an icon does, beside it, after a short hover or once Tab
/// lands on it, with its
/// shortcut as key caps when it has one ([keys]). It never takes a click:
/// the pointer goes straight through to what is underneath. Each time
/// [reveal] fires it shows at once, without the wait.
class HoverTip extends StatefulWidget {
  const HoverTip({
    super.key,
    required this.label,
    required this.child,
    this.reveal,
    this.keys,
    this.place,
    this.enabled = true,
  });

  final String label;

  /// The control's shortcut, such as Shift+F.
  final String? keys;

  /// Where the tip goes: beside when null, under for a key in a header.
  final Placer? place;
  final Widget child;
  final Listenable? reveal;

  /// Off, it shows nothing and closes at once if it was showing.
  final bool enabled;

  @override
  State<HoverTip> createState() => _HoverTipState();
}

class _HoverTipState extends State<HoverTip>
    with HoverDelaysState<HoverTip>, FadingPortalOwner<HoverTip> {
  Rect _anchor = Rect.zero;

  @override
  Duration get hoverOpenDelay => Tokens.tipDelay;

  @override
  void hoverOpen() {
    final anchor = measureAnchor();
    openPortal(() => _anchor = anchor);
  }

  @override
  void hoverClose() => closePortal();

  @override
  void initState() {
    super.initState();
    widget.reveal?.addListener(hoverOpen);
  }

  @override
  void didUpdateWidget(HoverTip old) {
    super.didUpdateWidget(old);
    if (old.enabled && !widget.enabled) _stop();
    if (old.reveal != widget.reveal) {
      old.reveal?.removeListener(hoverOpen);
      widget.reveal?.addListener(hoverOpen);
    }
  }

  @override
  void dispose() {
    widget.reveal?.removeListener(hoverOpen);
    super.dispose();
  }

  // Tab onto it shows the tip too; a focus handed back by a menu that closed
  // does not
  void _focusChanged(bool focused) {
    if (!focused) return hoverDelays.left(isOpen: portalOpen);
    final tabbed = HardwareKeyboard.instance.isLogicalKeyPressed(
      LogicalKeyboardKey.tab,
    );
    if (tabbed && widget.enabled) hoverDelays.entered(isOpen: portalOpen);
  }

  void _stop() {
    hoverDelays.left(isOpen: false);
    closePortal();
  }

  @override
  Widget build(BuildContext context) {
    return FadingPortal(
      controller: portal,
      visible: portalOpen,
      openTime: Tokens.motionTip,
      overlay: (context) => IgnorePointer(
        child: ExcludeSemantics(
          child: CustomSingleChildLayout(
            delegate: AnchoredLayout(
              _anchor,
              Tokens.space1,
              widget.place ?? placeBeside,
            ),
            child: FloatingPanel(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Tokens.space3,
                  vertical: Tokens.space2,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: Tokens.detailTextWidth,
                        ),
                        child: _TipText(widget.label),
                      ),
                    ),
                    if (widget.keys case final keys?) ...[
                      const SizedBox(width: Tokens.space3),
                      KeyCaps(keys),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      child: MouseRegion(
        onEnter: (_) {
          if (widget.enabled) hoverDelays.entered(isOpen: portalOpen);
        },
        onExit: (_) => hoverDelays.left(isOpen: portalOpen),
        child: Focus(
          canRequestFocus: false,
          skipTraversal: true,
          includeSemantics: false,
          onFocusChange: _focusChanged,
          child: Listener(onPointerDown: (_) => _stop(), child: widget.child),
        ),
      ),
    );
  }
}

/// The tip's words: on one line, and on more, further apart, only when they
/// have not the room.
class _TipText extends StatelessWidget {
  const _TipText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final style = AppText.label(Tokens.ink);
    final width = measureText(
      text,
      style,
      textScaler: MediaQuery.textScalerOf(context),
    ).width;
    return LayoutBuilder(
      builder: (context, constraints) => Text(
        text,
        textWidthBasis: TextWidthBasis.longestLine,
        style: width > constraints.maxWidth ? style.wrapped : style,
      ),
    );
  }
}
