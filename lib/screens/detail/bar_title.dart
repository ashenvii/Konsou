import 'package:flutter/widgets.dart';

import '../../app/cover_view.dart';
import '../../app/providers.dart';
import '../../components/cap_centered.dart';
import '../../components/cover_image.dart';
import '../../components/flat_key.dart';
import '../../components/one_line_text.dart';
import '../../components/pressable.dart';
import '../../components/touch_target.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';

/// The title as a flat key, the small cover at its left: a click goes back
/// to the top of the page. With no room for it, it is not there.
class BarTitle extends StatelessWidget {
  const BarTitle({
    super.key,
    required this.title,
    required this.onPressed,
    this.malId,
    this.showCover = true,
  });

  final String title;
  final VoidCallback onPressed;

  /// The title whose cover it shows; a blank one when null.
  final int? malId;
  final bool showCover;

  static const _coverWidth = Tokens.space5;

  @override
  Widget build(BuildContext context) {
    final style = AppText.label(Tokens.ink, bold: true);
    return LayoutBuilder(
      builder: (context, constraints) =>
          constraints.maxWidth < TouchTarget.keyHeight + _coverWidth
          ? const SizedBox.shrink()
          : _key(style),
    );
  }

  Widget _key(TextStyle style) {
    return Pressable(
      label: title,
      onPressed: onPressed,
      builder: (context, state) => FlatKey(
        words: true,
        lit: state.hovered,
        sunk: state.pressed,
        child: SizedBox(
          height: TouchTarget.keyHeight,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showCover)
                ClipRRect(
                  borderRadius: Tokens.coverCorners,
                  child: SizedBox(
                    width: _coverWidth,
                    height: TouchTarget.keyHeight,
                    child: OverflowBox(
                      maxHeight: CoverImage.heightFor(_coverWidth),
                      child: CoverView(
                        malId: malId,
                        width: _coverWidth,
                        lane: Lane.page,
                      ),
                    ),
                  ),
                ),
              Flexible(
                child: Padding(
                  padding: EdgeInsets.only(
                    left: showCover ? Tokens.space3 : Tokens.space2,
                    right: Tokens.space2,
                  ),
                  child: CapCentered(
                    style: style,
                    child: OneLineText(title, style: style),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
