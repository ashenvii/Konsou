import 'package:flutter/widgets.dart';

import '../../design/tokens.dart';

/// The line at the top of the filter bar: [line], the Presets key with its
/// chips, then [save]. In a narrow bar Save preset goes under the line.
class PresetsStrip extends StatelessWidget {
  const PresetsStrip({super.key, required this.line, required this.save});

  /// The Presets key with the chips beside it.
  final Widget line;

  /// The Save preset key.
  final Widget save;

  /// Narrower than this, Save preset goes under the line.
  static const _sideBySide = Tokens.popoverWidth * 2;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth < _sideBySide
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                line,
                const SizedBox(height: Tokens.space2),
                save,
              ],
            )
          : Row(
              children: [
                Expanded(child: line),
                const SizedBox(width: Tokens.space2),
                save,
              ],
            ),
    );
  }
}
