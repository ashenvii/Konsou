import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'countdown.dart';
import 'countdown_builder.dart';

/// The toast's bar of time left, dimmer while it is held.
class ToastTimer extends StatelessWidget {
  const ToastTimer({super.key, required this.countdown});

  final Countdown countdown;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: Tokens.toastBarHeight,
      child: CountdownBuilder(
        countdown: countdown,
        builder: (context, share, running) {
          // a toast fading out has none left
          if (share <= 0) return const SizedBox.shrink();
          final color = running ? Tokens.inkMuted : Tokens.line;
          return Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: share,
              heightFactor: 1,
              child: ColoredBox(color: color),
            ),
          );
        },
      ),
    );
  }
}
