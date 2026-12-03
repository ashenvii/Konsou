import 'package:flutter/widgets.dart';

import '../../components/one_line_text.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import 'detail_frame.dart';

/// The title, the one big bright line of the page, in the Library's
/// language, and the other main title under it in soft ink. The rest of its
/// names are in the info column. On a phone width both are centred and the
/// title a size smaller.
class DetailHeader extends StatelessWidget {
  const DetailHeader({super.key, required this.name, this.otherName});

  final String name;
  final String? otherName;

  @override
  Widget build(BuildContext context) {
    final phone = DetailFrame.isPhone(context);
    return Column(
      crossAxisAlignment: phone
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: phone ? TextAlign.center : null,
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
            align: phone ? TextAlign.center : null,
          ),
        ],
      ],
    );
  }
}
