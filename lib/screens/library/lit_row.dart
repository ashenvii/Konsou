import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/library_providers.dart';
import '../../components/cover_image.dart';
import '../../components/motion.dart';
import '../../design/tokens.dart';
import '../../library/library_row.dart';
import '../../library/library_view.dart';

/// Lights a Library row or card for a moment after Undo or Redo changed its
/// title: a wash with an edge at the left of a row, a ring round a card's
/// cover.
class LitRow extends ConsumerStatefulWidget {
  const LitRow({
    super.key,
    required this.row,
    required this.layout,
    required this.child,
  });

  final LibraryRow row;
  final LibraryLayout layout;
  final Widget child;

  @override
  ConsumerState<LitRow> createState() => _LitRowState();
}

class _LitRowState extends ConsumerState<LitRow> {
  // the light is only built once the row has been lit
  var _used = false;

  @override
  Widget build(BuildContext context) {
    final lit = ref.watch(
      libraryLitProvider.select(
        (lit) => lit != null && widget.row.entryIds.any(lit.entryIds.contains),
      ),
    );
    _used |= lit;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        widget.child,
        if (_used)
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: lit ? 1 : 0,
                duration: lit
                    ? Duration.zero
                    : chooseMotionDuration(context, Tokens.litFade),
                curve: Curves.easeOut,
                child: widget.layout == LibraryLayout.grid
                    ? const _CoverLight()
                    : const _RowLight(),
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
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      color: Tokens.popWash,
      border: Border(
        left: BorderSide(color: Tokens.pop, width: Tokens.hoverEdge),
      ),
    ),
  );
}

class _CoverLight extends StatelessWidget {
  const _CoverLight();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: constraints.maxWidth,
        height: CoverImage.heightFor(constraints.maxWidth),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Tokens.popWash,
            borderRadius: Tokens.coverCorners,
            border: Border.all(color: Tokens.pop, width: Tokens.hoverEdge),
          ),
        ),
      ),
    ),
  );
}
