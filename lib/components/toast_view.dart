import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'floating_panel.dart';
import '../icons/app_icons.dart';
import 'hairline.dart';
import 'icon_square_button.dart';

/// One toast's look, the same size and in the same place for each: the
/// title's [cover] when it is about one title, what happened over the title's
/// name or what follows, the actions and the close key. Where the actions
/// leave the words no room they stand on a line of their own. Under them any
/// [footer], any [question] with its own key, and the time left along the
/// foot.
class ToastView extends StatelessWidget {
  const ToastView({
    super.key,
    required this.message,
    this.onClose,
    required this.closeLabel,
    this.detail,
    this.failed = false,
    this.cover,
    this.actions = const [],
    this.footer,
    this.question,
    this.timer,
  });

  final String message;

  /// Null leaves the close key out, where a swipe does it.
  final VoidCallback? onClose;

  final String closeLabel;

  /// Under [message]: the title it is about, or what follows.
  final String? detail;

  /// Something did not work, so [message] is red.
  final bool failed;

  /// The title's cover, [coverWidth] wide, at the toast's left.
  final Widget? cover;
  final List<Widget> actions;
  final Widget? footer;

  /// Something left to decide, and the key that does.
  final (String, Widget)? question;

  final Widget? timer;

  /// How wide a toast's cover is.
  static const coverWidth = Tokens.space5 + Tokens.space2;

  // what the words and each action need beside each other, with ordinary text
  static const _wordRoom = 96.0;
  static const _actionRoom = 72.0;

  bool _fitsBeside(BuildContext context, double width) =>
      width >=
      Tokens.touchTarget +
          MediaQuery.textScalerOf(context)
              .scale(_wordRoom + _actionRoom * actions.length);

  Widget _actions() => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: Tokens.space1,
    children: actions,
  );

  @override
  Widget build(BuildContext context) {
    final cover = this.cover;
    final words = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          message,
          style: AppText.label(
            failed ? Tokens.red : Tokens.ink,
            bold: true,
          ).wrapped,
        ),
        if (detail case final detail?)
          Text(
            detail,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.caption(Tokens.inkMuted).wrapped,
          ),
      ],
    );
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            cover == null ? Tokens.space4 : Tokens.space3,
            Tokens.space3,
            Tokens.space3,
            Tokens.space3,
          ),
          child: LayoutBuilder(
            builder: (context, room) {
              final beside = _fitsBeside(context, room.maxWidth);
              final line = Row(
                children: [
                  if (cover != null) ...[
                    SizedBox(width: coverWidth, child: cover),
                    const SizedBox(width: Tokens.space3),
                  ],
                  Expanded(
                    // announced when it appears, without taking focus
                    child: Semantics(liveRegion: true, child: words),
                  ),
                  if (beside && actions.isNotEmpty) ...[
                    const SizedBox(width: Tokens.space3),
                    _actions(),
                  ],
                  if (onClose case final close?) ...[
                    SizedBox(
                      width: beside && actions.isNotEmpty
                          ? Tokens.space1
                          : Tokens.space3,
                    ),
                    IconSquareButton(
                      icon: AppIcons.close,
                      label: closeLabel,
                      onPressed: close,
                      flat: true,
                    ),
                  ],
                ],
              );
              if (beside || actions.isEmpty) return line;
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: Tokens.space2,
                children: [line, _actions()],
              );
            },
          ),
        ),
        if (footer != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Tokens.space3,
              0,
              Tokens.space3,
              Tokens.space3,
            ),
            child: footer,
          ),
        if (question case (final asked, final key)?) ...[
          const Hairline.inPanel(),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Tokens.space4,
              Tokens.space3,
              Tokens.space3,
              Tokens.space3,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    asked,
                    style: AppText.label(Tokens.inkSoft).wrapped,
                  ),
                ),
                const SizedBox(width: Tokens.space3),
                key,
              ],
            ),
          ),
        ],
      ],
    );
    return FloatingPanel(
      child: Stack(
        children: [
          body,
          if (timer case final timer?)
            Positioned(left: 0, right: 0, bottom: 0, child: timer),
        ],
      ),
    );
  }
}
