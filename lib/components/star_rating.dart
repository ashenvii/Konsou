import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../icons/score_star.dart';
import 'phone_window.dart';
import 'pressable.dart';
import 'touch_target.dart';

/// Ten stars to rate 1 to 10, with a clear action. A phone has no room for
/// ten a finger can hit side by side, so there they go in two rows of five,
/// but for [spread] ones on its side: a toast has the width and not the height.
/// With [oneRow] ten stand in one row, each over a tenth of the width.
/// Pointing at a star says its number at the end of the row; a finger does not
/// point, so on a touch screen each has its number under it.
class StarRating extends StatefulWidget {
  const StarRating({
    super.key,
    required this.value,
    required this.onChanged,
    required this.labelFor,
    required this.clearLabel,
    this.spread = false,
    this.oneRow = false,
  });

  static const count = 10;

  // a larger 10 runs into the 9 beside it on a small phone
  static const _oneRowScale = 1.3;

  final int? value;
  final ValueChanged<int?>? onChanged;
  final String Function(int score) labelFor;
  final String clearLabel;

  /// Takes the whole width, the stars spread over it.
  final bool spread;

  /// Ten in a row on a phone too, unless the text is too large for it. Needs
  /// [spread].
  final bool oneRow;

  @override
  State<StarRating> createState() => _StarRatingState();
}

class _StarRatingState extends State<StarRating> {
  int? _hover;

  Widget _cell(Widget star) =>
      widget.spread ? Expanded(child: Center(child: star)) : star;

  Widget _star(int score, int lit) => _cell(
    MouseRegion(
      onEnter: (_) => setState(() => _hover = score),
      child: Pressable(
        label: widget.labelFor(score),
        selected: score == widget.value,
        onPressed: widget.onChanged == null
            ? null
            : () => widget.onChanged!(score == widget.value ? null : score),
        builder: (context, state) {
          final star = ScoreStar(
            size: Tokens.iconSize,
            color: score <= lit ? Tokens.pop : Tokens.inkMuted,
          );
          return TouchTarget.active
              ? _numbered(star, score, on: score <= lit)
              : Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Tokens.space1,
                    vertical: Tokens.space2,
                  ),
                  child: star,
                );
        },
      ),
    ),
  );

  // nearer its own star than the row under it
  Widget _numbered(Widget star, int score, {required bool on}) => Padding(
    padding: const EdgeInsets.only(top: Tokens.space1, bottom: Tokens.space2),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        star,
        const SizedBox(height: Tokens.space1),
        // the star is named already
        ExcludeSemantics(
          child: Text(
            '$score',
            // ten in one row leave less than a large 10 takes
            softWrap: false,
            overflow: TextOverflow.visible,
            style: AppText.tally(on ? Tokens.ink : Tokens.inkMuted),
          ),
        ),
      ],
    ),
  );

  Widget _twoRows(int lit, MainAxisSize size) {
    const half = StarRating.count ~/ 2;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final first in const [1, half + 1])
          Row(
            mainAxisSize: size,
            children: [
              for (var score = first; score < first + half; score++)
                _star(score, lit),
            ],
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final hover = _hover;
    final clearing = hover != null && hover == widget.value;
    final lit = clearing ? 0 : (hover ?? widget.value ?? 0);
    final twoRows =
        isPhone(context) &&
        !(widget.spread && isPhoneOnSide(context)) &&
        !(widget.oneRow &&
            MediaQuery.textScalerOf(context).scale(1) <=
                StarRating._oneRowScale);
    final size = widget.spread ? MainAxisSize.max : MainAxisSize.min;
    final caption = hover != null
        ? (clearing ? widget.clearLabel : '$hover')
        : (widget.value != null ? '${widget.value}' : '');
    return MouseRegion(
      onExit: (_) => setState(() => _hover = null),
      child: twoRows
          ? _twoRows(lit, size)
          : Row(
              mainAxisSize: size,
              children: [
                for (var score = 1; score <= StarRating.count; score++)
                  _star(score, lit),
                if (!TouchTarget.active) ...[
                  const SizedBox(width: Tokens.space2),
                  // every caption sits in the stack, so the width never moves
                  // under the pointer
                  Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      for (final text in [widget.clearLabel, '10'])
                        Opacity(
                          opacity: 0,
                          child: Text(text, style: AppText.label(Tokens.ink)),
                        ),
                      Text(
                        caption,
                        style: AppText.label(
                          hover != null ? Tokens.pop : Tokens.inkSoft,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
    );
  }
}
