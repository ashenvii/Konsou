import 'package:flutter/widgets.dart';

import '../../components/measure_text.dart';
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
    final named = count == null ? heading : _besideOrUnder(heading, count);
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

  // the name and its count share a baseline. Under very large text in a narrow
  // column the count goes under the name, so neither breaks inside a word
  Widget _besideOrUnder(Widget heading, String count) => LayoutBuilder(
    builder: (context, constraints) {
      final style = AppText.caption(Tokens.inkMuted);
      double widthOf(String text, TextStyle style) => measureText(
        text,
        style,
        textScaler: MediaQuery.textScalerOf(context),
      ).width;
      final beside =
          widthOf(title, AppText.heading) +
              Tokens.space3 +
              widthOf(count, style) <=
          constraints.maxWidth;
      if (!beside) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            heading,
            const SizedBox(height: Tokens.space1),
            Text(count, style: style),
          ],
        );
      }
      return Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          heading,
          const SizedBox(width: Tokens.space3),
          Text(count, style: style),
        ],
      );
    },
  );
}
