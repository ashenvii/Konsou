import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'floating_panel.dart';
import '../icons/app_icons.dart';
import 'icon_square_button.dart';
import 'one_line_text.dart';

/// One toast's look: the title's [cover] when it is about one title, what
/// happened over the title's name, the actions, the close key, any footer,
/// and the time left as a thin line along its foot.
class ToastView extends StatelessWidget {
  const ToastView({
    super.key,
    required this.message,
    required this.onClose,
    required this.closeLabel,
    this.title,
    this.cover,
    this.actions = const [],
    this.footer,
    this.timer,
    this.wide = false,
  });

  final String message;
  final VoidCallback onClose;

  final String closeLabel;

  /// The one title the toast is about, under [message].
  final String? title;

  /// That title's cover, [coverWidth] wide, at the toast's left.
  final Widget? cover;
  final List<Widget> actions;
  final Widget? footer;

  final Widget? timer;

  final bool wide;

  /// How wide a toast's cover is.
  static const coverWidth = Tokens.space5 + Tokens.space2;

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    final cover = this.cover;
    final words = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(message, style: AppText.label(Tokens.ink, bold: true).wrapped),
        if (title != null) ...[
          const SizedBox(height: Tokens.space1),
          OneLineText(title, style: AppText.caption(Tokens.inkMuted)),
        ],
      ],
    );
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            cover == null ? Tokens.space4 : Tokens.space2,
            Tokens.space2,
            Tokens.space1,
            Tokens.space2,
          ),
          child: Row(
            children: [
              if (cover != null) ...[
                SizedBox(width: coverWidth, child: cover),
                const SizedBox(width: Tokens.space3),
              ],
              Flexible(
                // announced when it appears, without taking focus
                child: Semantics(liveRegion: true, child: words),
              ),
              const SizedBox(width: Tokens.space3),
              for (final action in actions) ...[
                action,
                const SizedBox(width: Tokens.space1),
              ],
              IconSquareButton(
                icon: AppIcons.dropped,
                label: closeLabel,
                onPressed: onClose,
                flat: true,
              ),
            ],
          ),
        ),
        if (footer != null)
          Padding(
            padding: const EdgeInsets.only(
              left: Tokens.space4,
              right: Tokens.space4,
              bottom: Tokens.space2,
            ),
            child: footer,
          ),
        if (timer case final timer?)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Tokens.space2,
              0,
              Tokens.space2,
              Tokens.space2,
            ),
            child: timer,
          ),
      ],
    );
    // the layer holds the width to toastMaxWidth
    return FloatingPanel(child: wide ? body : IntrinsicWidth(child: body));
  }
}
