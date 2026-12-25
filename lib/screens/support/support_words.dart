import 'package:flutter/widgets.dart';

import '../../components/arrive_in.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import 'nekomimi_stage.dart';

/// What the page is called, and its first line.
const supportHeading = 'Support Konsou';

/// The message, in the owner's own words.
const supportMessage = [
  'Donating helps support the vision I have for the apps that I make, this '
      'one is Konsou. Nekomimi, the cat here, has motivated me through the '
      "development. He's your little friend!\u00a0:3",
  'Supporting me will help to fund the tools and subscriptions I use to help '
      'me make what you see here today. Without that my dream is just a dream, '
      'or 30 years away.',
  "You can choose how much you would like to donate. If you don't donate, "
      "that's cool too, but share it with friends, so more people can find "
      'Konsou.',
];

/// Who the message is from.
const supportSignature = 'Love, ashenvii';

/// The message under its heading, each part coming up after the one before.
class SupportWords extends StatelessWidget {
  const SupportWords({
    super.key,
    required this.headingSize,
    this.textSize = Tokens.text2,
    required this.gap,
    this.namesRoute = false,
  });

  final double headingSize;
  final double textSize;

  /// Between two parts.
  final double gap;

  /// Whether the heading is the name of the panel it is on.
  final bool namesRoute;

  @override
  Widget build(BuildContext context) {
    final parts = [
      Semantics(
        header: true,
        namesRoute: namesRoute,
        child: Text(
          supportHeading,
          style: AppText.label(
            Tokens.onPop,
            bold: true,
            size: headingSize,
          ).copyWith(height: Tokens.lineHeightTitle),
        ),
      ),
      for (final part in supportMessage)
        Text(
          part,
          style: AppText.label(Tokens.supportInk, size: textSize).wrapped,
        ),
      Text(
        supportSignature,
        style: AppText.label(Tokens.onPop, bold: true).wrapped,
      ),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, part) in parts.indexed)
          Padding(
            padding: EdgeInsets.only(top: index == 0 ? 0 : gap),
            child: StageLeaves(
              child: ArriveIn(
                arrive: true,
                order: index,
                rise: Tokens.supportRise,
                stagger: Tokens.supportRiseStagger,
                wait: Tokens.supportRiseWait,
                // a part of its own for a screen reader
                child: Semantics(container: true, child: part),
              ),
            ),
          ),
      ],
    );
  }
}
