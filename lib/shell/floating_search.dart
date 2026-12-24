import 'package:flutter/widgets.dart';

import '../components/foot_room.dart';
import '../components/phone_window.dart';
import '../components/search_side.dart';
import '../design/tokens.dart';
import 'search_key.dart';

/// [child] with the search key floating at its foot on [side], and the room
/// the key takes told to it ([FootRoom]).
class FloatingSearch extends StatelessWidget {
  const FloatingSearch({
    super.key,
    required this.onPressed,
    required this.side,
    required this.child,
  });

  /// Null hides the key and keeps its room.
  final VoidCallback? onPressed;
  final SearchSide side;
  final Widget child;

  /// What the key, the Nekomimi over it and the gaps round them take.
  static const room =
      Tokens.space4 + Tokens.searchKeySize + Tokens.peekHeight + Tokens.space2;

  /// How far in it stands on the right. On its side a phone has no height to
  /// end Name's letter strip over the key, so the key stands beside it.
  static double getInset(BuildContext context) => isPhoneOnSide(context)
      ? Tokens.space4 + Tokens.space5 + Tokens.space2
      : Tokens.space4;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: FootRoom(height: room, child: child),
      ),
      if (onPressed case final onPressed?)
        Positioned(
          left: side == SearchSide.left ? Tokens.space4 : null,
          right: side == SearchSide.right ? getInset(context) : null,
          bottom: Tokens.space4,
          child: SearchKey(onPressed: onPressed),
        ),
    ],
  );
}
