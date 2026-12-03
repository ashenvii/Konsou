import 'package:flutter/widgets.dart';

import '../../components/tag.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../detail/info_labels.dart';
import '../../detail/title_details.dart';
import '../../library/row_labels.dart';
import 'detail_frame.dart';

/// What kind of title it is, under its names: one muted line of type,
/// season, studios and episodes, the type and studios a step brighter, then
/// the genres as tags. Centred on a phone width.
class DetailMeta extends StatelessWidget {
  const DetailMeta(this.details, {super.key});

  final TitleDetails details;

  static bool hasAny(TitleDetails details) =>
      details.mediaType != null ||
      formatSeason(details) != null ||
      details.studios.isNotEmpty ||
      (details.episodes ?? 0) > 0 ||
      details.genres.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final type = details.mediaType;
    final season = formatSeason(details);
    final episodes = details.episodes;
    final soft = AppText.label(Tokens.inkSoft);
    final muted = AppText.label(Tokens.inkMuted);
    final parts = <TextSpan>[
      if (type != null && type.isNotEmpty)
        TextSpan(text: formatType(type), style: soft),
      if (season != null) TextSpan(text: season, style: muted),
      if (details.studios.isNotEmpty)
        TextSpan(text: details.studios.join(', '), style: soft),
      if (episodes != null && episodes > 0)
        TextSpan(
          text: episodes == 1 ? '1 episode' : '$episodes episodes',
          style: muted,
        ),
    ];
    final phone = DetailFrame.isPhone(context);
    return Column(
      crossAxisAlignment: phone
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        if (parts.isNotEmpty)
          Text.rich(
            textAlign: phone ? TextAlign.center : null,
            TextSpan(
              children: [
                for (final (i, part) in parts.indexed) ...[
                  if (i > 0) TextSpan(text: partsDot, style: muted),
                  part,
                ],
              ],
            ),
          ),
        if (details.genres.isNotEmpty) ...[
          const SizedBox(height: Tokens.space3),
          Wrap(
            alignment: phone ? WrapAlignment.center : WrapAlignment.start,
            spacing: Tokens.space2,
            runSpacing: Tokens.space2,
            children: [for (final genre in details.genres) Tag(genre)],
          ),
        ],
      ],
    );
  }
}
