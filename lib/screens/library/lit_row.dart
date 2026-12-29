import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/library_providers.dart';
import '../../components/motion.dart';
import '../../design/timings.dart';
import '../../design/tokens.dart';
import '../../library/library_row.dart';

/// Lights a title's row or card for a moment: after Undo or Redo changed it,
/// and when another device did, as soon as it is seen here. A wash with an
/// edge at the left of a row, a ring round a card.
class LitRow extends ConsumerStatefulWidget {
  const LitRow({
    super.key,
    required this.row,
    required this.card,
    this.inset = EdgeInsets.zero,
    required this.child,
  });

  final LibraryRow row;
  final bool card;

  /// The room round the card that is not part of it.
  final EdgeInsets inset;
  final Widget child;

  @override
  ConsumerState<LitRow> createState() => _LitRowState();
}

class _LitRowState extends ConsumerState<LitRow> {
  // the light is only built once the row has been lit
  var _used = false;

  // another device's change, lit now
  var _news = false;
  Timer? _newsTime;

  // the page it waits on, to be scrolled into view
  ScrollPosition? _page;

  @override
  void dispose() {
    _newsTime?.cancel();
    _page?.removeListener(_lookSoon);
    super.dispose();
  }

  void _waitOn(ScrollPosition? page) {
    if (page == _page) return;
    _page?.removeListener(_lookSoon);
    _page = page?..addListener(_lookSoon);
  }

  // once the frame has put the row where it is
  void _lookSoon() =>
      WidgetsBinding.instance.addPostFrameCallback((_) => _look());

  void _look() {
    if (!mounted || _news || !_isInView()) return;
    _waitOn(null);
    _newsTime?.cancel();
    _newsTime = Timer(Timings.rowLitHold, () => setState(() => _news = false));
    setState(() => _news = true);
    ref.read(unseenNewsProvider.notifier).see(widget.row.entryIds);
  }

  // rows are built a screen ahead, and stay built under another page
  bool _isInView() {
    if (!TickerMode.valuesOf(context).enabled) return false;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return false;
    final view = RenderAbstractViewport.maybeOf(box);
    if (view is! RenderBox) return true;
    final middle = box.localToGlobal(
      box.size.center(Offset.zero),
      ancestor: view,
    );
    return ((view as RenderBox).paintBounds).contains(middle);
  }

  @override
  Widget build(BuildContext context) {
    bool holdsAny(Set<String>? ids) =>
        ids != null && widget.row.entryIds.any(ids.contains);
    final undone = ref.watch(
      libraryLitProvider.select((lit) => holdsAny(lit?.entryIds)),
    );
    // read here too, so a page that comes back to the front looks again
    final shown = TickerMode.valuesOf(context).enabled;
    if (ref.watch(unseenNewsProvider.select(holdsAny)) && shown) {
      _waitOn(Scrollable.maybeOf(context)?.position);
      _lookSoon();
    }
    final lit = undone || _news;
    _used |= lit;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        widget.child,
        if (_used)
          Positioned.fill(
            child: IgnorePointer(
              child: Padding(
                padding: widget.inset,
                child: AnimatedOpacity(
                  opacity: lit ? 1 : 0,
                  duration: lit
                      ? Duration.zero
                      : chooseMotionDuration(context, Tokens.litFade),
                  curve: Curves.easeOut,
                  child: widget.card ? const _CardLight() : const _RowLight(),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _RowLight extends StatelessWidget {
  const _RowLight();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Tokens.popWash,
      border: Border(
        left: BorderSide(color: Tokens.pop, width: Tokens.hoverEdge),
      ),
    ),
  );
}

class _CardLight extends StatelessWidget {
  const _CardLight();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Tokens.popWash,
      borderRadius: Tokens.wellCorners,
      border: Border.all(color: Tokens.pop, width: Tokens.hoverEdge),
    ),
  );
}
