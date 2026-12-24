import 'package:flutter/widgets.dart';

import '../../design/text_styles.dart';
import '../../design/tokens.dart';

/// One part of the Detail page under its own heading: the name large, how
/// many things it holds beside it and a quiet note at the right. Room, not a
/// line, sets one part off from the next (DECISIONS "Title page, round 3").
/// With no room beside the name the note goes under it.
class DetailSection extends StatelessWidget {
  const DetailSection({
    super.key,
    required this.title,
    required this.child,
    this.count,
    this.aside,
    this.last = false,
  });

  final String title;
  final Widget child;

  /// "4 songs".
  final String? count;

  /// A note at the heading's right, such as where the data comes from.
  final Widget? aside;

  /// The page's last part, with no gap under it.
  final bool last;

  /// The space between one part and the next.
  static const gap = 2 * Tokens.space5;

  @override
  Widget build(BuildContext context) {
    final count = this.count;
    final aside = this.aside;
    final heading = Semantics(
      header: true,
      child: Text(title, style: AppText.heading.wrapped),
    );
    // the name and its count share a baseline and give way under very large
    // text in a narrow column
    final named = Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Flexible(child: heading),
        if (count != null) ...[
          const SizedBox(width: Tokens.space3),
          Flexible(child: Text(count, style: AppText.caption(Tokens.inkMuted))),
        ],
      ],
    );
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : gap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: Tokens.space4,
            runSpacing: Tokens.space2,
            children: [named, ?aside],
          ),
          const SizedBox(height: Tokens.space4),
          child,
        ],
      ),
    );
  }
}
