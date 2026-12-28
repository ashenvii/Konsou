import 'package:flutter/widgets.dart';

import '../../components/flat_key.dart';
import '../../components/hover_tip.dart';
import '../../components/nekomimi_peek.dart';
import '../../components/pressable.dart';
import '../../design/tokens.dart';
import '../../library/entry_status.dart';

/// A status's key in the quick panel, with what [builder] draws on it. The
/// [current] one is on, with the Nekomimi looking over it, and does nothing.
/// It says its [number] key on a short hover.
class PanelStatusKey extends StatelessWidget {
  const PanelStatusKey(
    this.status, {
    super.key,
    this.number,
    required this.current,
    required this.onPressed,
    required this.builder,
  });

  final EntryStatus status;
  final int? number;
  final bool current;

  /// Null while it cannot be picked.
  final VoidCallback? onPressed;

  /// Its icon and word, in the ink they are read in.
  final Widget Function(Color ink) builder;

  @override
  Widget build(BuildContext context) {
    final number = this.number;
    return HoverTip(
      label: status.label,
      keys: number == null ? null : '$number',
      child: Pressable(
        label: status.label,
        selected: current,
        onPressed: current ? () {} : onPressed,
        cursor: current ? SystemMouseCursors.basic : SystemMouseCursors.click,
        builder: (context, state) => NekomimiPeek(
          up: current,
          child: FlatKey(
            words: true,
            face: true,
            on: current,
            lit: state.hovered && !current,
            sunk: state.pressed && !current,
            // the key says its word to a screen reader
            child: ExcludeSemantics(
              child: builder(
                current
                    ? Tokens.onPop
                    : onPressed == null
                    ? Tokens.inkMuted
                    : Tokens.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
