import 'package:flutter/widgets.dart';

import '../../components/page_frame.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';

/// The name over a shelf or a group on Discover, with a small [note] beside
/// it, or under it where there is no room.
class DiscoverHeading extends StatelessWidget {
  const DiscoverHeading(this.title, {super.key, this.note});

  final String title;
  final String? note;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      PageFrame.edge,
      0,
      PageFrame.edge,
      Tokens.space3,
    ),
    child: Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: Tokens.space3,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.heading.wrapped,
          ),
        ),
        if (note case final note?)
          Text(note, style: AppText.caption(Tokens.inkMuted).wrapped),
      ],
    ),
  );
}
