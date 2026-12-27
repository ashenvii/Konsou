import 'package:flutter/widgets.dart';

import '../components/measure_text.dart';
import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import 'window_config.dart';

/// The Nekomimi, the wordmark and the sync cloud in a phone's heading, in the
/// order the PC's title bar has them.
class PhoneBrand extends StatelessWidget {
  const PhoneBrand({super.key, this.wordmark, this.cloud});

  final Widget? wordmark;
  final Widget? cloud;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const AppIcon(
        AppIcons.nekomimi,
        size: Tokens.phoneMarkSize,
        color: Tokens.nekomimi,
        lineColor: Tokens.nekomimiLine,
      ),
      const SizedBox(width: Tokens.space2),
      // the wordmark's own place whatever it says, so the cloud never moves
      SizedBox(
        width: measureText(
          WindowConfig.title,
          AppText.heading,
          textScaler: MediaQuery.textScalerOf(context),
        ).width,
        child: Padding(
          padding: const EdgeInsets.only(top: Tokens.wordmarkDrop),
          child: Align(
            alignment: Alignment.centerLeft,
            widthFactor: 1,
            heightFactor: 1,
            child: wordmark ?? Text(WindowConfig.title, style: AppText.heading),
          ),
        ),
      ),
      ?cloud,
    ],
  );
}
