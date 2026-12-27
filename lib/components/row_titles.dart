import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../library/entry_status.dart';
import '../library/typed_match.dart';
import 'mal_score_line.dart';
import 'tipped_text.dart';
import 'one_line_text.dart';
import 'row_small_line.dart';

/// A row's name over its small line, as Library list rows and Quick search
/// rows show them. [withScore] and [malScore] go to the [RowSmallLine]. With
/// [typed], the start of each name word the person typed is bold; with
/// [nameLines], a long name runs onto that many lines before it is cut.
class RowTitles extends StatelessWidget {
  const RowTitles({
    super.key,
    required this.name,
    required this.line,
    this._nameColor,
    this.status,
    this.withScore = false,
    this.malScore,
    this.yourScore,
    this.last,
    this.typed,
    this.nameLines = 1,
    this.wrapName = false,
    this.nameTrailing = const [],
  });

  final String name;
  final String line;
  Color get nameColor => _nameColor ?? Tokens.ink;
  final Color? _nameColor;

  /// Leads the small line, before [line].
  final EntryStatus? status;
  final bool withScore;
  final double? malScore;
  final int? yourScore;

  /// The small line's [RowSmallLine.last].
  final String? last;
  final String? typed;
  final int nameLines;

  /// The name runs onto more lines rather than ending in an ellipsis, with
  /// [nameTrailing] after it, as a Franchise row shows a long title whole.
  final bool wrapName;
  final List<Widget> nameTrailing;

  /// How tall the name and the small line are at this text size.
  static double heightFor(TextScaler textScaler) =>
      textScaler.scale(Tokens.text2) +
      Tokens.space2 +
      MalScoreLine.heightFor(textScaler);

  TextSpan _spanFor(String typed, TextStyle style) => TextSpan(
    style: style,
    children: [
      for (final run in splitTypedMatch(name, typed))
        TextSpan(text: run.text, style: run.bold ? AppText.typedMatch : null),
    ],
  );

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (nameLines > 1)
        Text.rich(
          _spanFor(typed ?? '', AppText.label(nameColor).wrapped),
          maxLines: nameLines,
          overflow: TextOverflow.ellipsis,
        )
      else if (typed case final typed?)
        OneLineText.rich(_spanFor(typed, AppText.label(nameColor)))
      else if (wrapName)
        Wrap(
          spacing: Tokens.space2,
          runSpacing: Tokens.space1,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(name, style: AppText.label(nameColor).wrapped),
            ...nameTrailing,
          ],
        )
      else
        TippedText(name, style: AppText.label(nameColor)),
      const SizedBox(height: Tokens.space2),
      RowSmallLine(
        line,
        status: status,
        withScore: withScore,
        malScore: malScore,
        yourScore: yourScore,
        last: last,
      ),
    ],
  );
}
