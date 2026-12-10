import 'package:flutter/widgets.dart';

import '../../components/one_line_text.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import 'detail_frame.dart';

/// The title, the one big bright line of the page, in the Library's
/// language, the other main title under it in soft ink, then the Japanese
/// name on a line of its own the same way, with a [tag] over it all when
/// there is one (the airing tag). The rest of its names are in the info
/// column. On a phone width all are centred and the title a size smaller.
class DetailHeader extends StatelessWidget {
  const DetailHeader({
    super.key,
    required this.name,
    this.otherName,
    this.japaneseName,
    this.tag,
  });

  final String name;
  final String? otherName;
  final String? japaneseName;
  final Widget? tag;

  @override
  Widget build(BuildContext context) {
    final phone = DetailFrame.isPhone(context);
    final align = phone ? TextAlign.center : null;
    return Column(
      crossAxisAlignment: phone
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (tag != null) ...[tag!, const SizedBox(height: Tokens.space3)],
        Text(
          name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: align,
          style: AppText.label(
            Tokens.ink,
            bold: true,
            size: phone ? Tokens.text4 : Tokens.text5,
          ).wrapped,
        ),
        if (otherName != null) ...[
          const SizedBox(height: Tokens.space2),
          OneLineText(
            otherName!,
            style: AppText.label(Tokens.inkSoft),
            align: align,
          ),
        ],
        if (japaneseName != null) ...[
          const SizedBox(height: Tokens.space1),
          OneLineText(
            japaneseName!,
            style: AppText.label(Tokens.inkSoft),
            align: align,
          ),
        ],
      ],
    );
  }
}
