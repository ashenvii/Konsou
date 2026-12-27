import 'package:flutter/widgets.dart';

import '../components/measure_text.dart';
import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'nekomimi_logo.dart';
import 'window_config.dart';

/// The Nekomimi, the wordmark and the sync cloud in a phone's heading, in the
/// order the PC's title bar has them. He looks over the heading's foot, and a
/// tap on the name is one on him.
class PhoneBrand extends StatelessWidget {
  const PhoneBrand({super.key, this.wordmark, this.cloud});

  final Widget? wordmark;
  final Widget? cloud;

  @override
  Widget build(BuildContext context) => SizedBox(
    // the whole heading, whose foot he holds
    height: double.infinity,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          children: [
            const Positioned.fill(
              child: NekomimiLogo(size: Tokens.phoneMarkSize),
            ),
            Padding(
              padding: const EdgeInsets.only(
                left: Tokens.phoneMarkSize + Tokens.space2,
              ),
              child: _word(context),
            ),
          ],
        ),
        ?cloud,
      ],
    ),
  );

  // the wordmark's own place whatever it says, so the cloud never moves
  Widget _word(BuildContext context) => SizedBox(
    width: measureText(
      WindowConfig.title,
      AppText.heading,
      textScaler: MediaQuery.textScalerOf(context),
    ).width,
    child: Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(top: Tokens.wordmarkDrop),
        child:
            wordmark ??
            IgnorePointer(
              child: Text(WindowConfig.title, style: AppText.heading),
            ),
      ),
    ),
  );
}
