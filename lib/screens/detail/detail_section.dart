import 'package:flutter/widgets.dart';

import '../../components/hairline.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import 'detail_frame.dart';

/// One part of the Detail page under its own heading: the name large, how
/// many things it holds beside it and a quiet note at the right, over a
/// hairline across the part (DECISIONS "Detail body, layout A"). Parts sit
/// close, the hairline marking where each begins.
/// On a phone width the note goes under the name, where it has room.
class DetailSection extends StatelessWidget {
  const DetailSection({
    super.key,
    this.title,
    required this.child,
    this.count,
    this.aside,
    this.last = false,
  });

  /// Null for a part that needs no heading, as Overview right under the
  /// section bar; [count] and [aside] go with it.
  final String? title;
  final Widget child;

  /// "4 songs".
  final String? count;

  /// A note at the heading's right, such as where the data comes from.
  final Widget? aside;

  /// The page's last part, with no gap under it.
  final bool last;

  /// The space between one part and the next.
  static const gap = Tokens.space5 + Tokens.space1;

  @override
  Widget build(BuildContext context) {
    final count = this.count;
    final aside = this.aside;
    final phone = DetailFrame.isPhone(context);
    final title = this.title;
    final heading = title == null
        ? null
        : Semantics(
            header: true,
            child: Text(title, style: AppText.heading.wrapped),
          );
    // beside an aside they keep their size; alone they give way under very
    // large text in a narrow column
    final gives = phone || aside == null;
    final named = Row(
      mainAxisSize: gives ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        if (heading != null) gives ? Flexible(child: heading) : heading,
        if (count != null) ...[
          const SizedBox(width: Tokens.space3),
          Flexible(
            flex: gives ? 1 : 0,
            child: Text(count, style: AppText.caption(Tokens.inkMuted)),
          ),
        ],
      ],
    );
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : gap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            // the name and its count share a baseline, and keys beside them
            // their centre line
            if (phone || aside == null)
              named
            else
              Row(
                children: [
                  named,
                  const SizedBox(width: Tokens.space4),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: aside,
                    ),
                  ),
                ],
              ),
            if (phone && aside != null) ...[
              const SizedBox(height: Tokens.space2),
              Align(alignment: Alignment.centerLeft, child: aside),
            ],
            const SizedBox(height: Tokens.space2),
            const Hairline(),
            const SizedBox(height: Tokens.space3),
          ],
          child,
        ],
      ),
    );
  }
}
