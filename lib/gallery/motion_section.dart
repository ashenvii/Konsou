import 'package:flutter/widgets.dart';

import '../components/app_button.dart';
import '../components/app_menu.dart';
import '../components/app_popover.dart';
import '../components/app_sheet.dart';
import '../components/fading_portal.dart';
import '../components/hover_tip.dart';
import '../components/icon_square_button.dart';
import '../components/presence.dart';
import '../components/toast_view.dart';
import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../icons/app_icons.dart';
import 'gallery_panel.dart';

/// Things appearing and going, live: a menu, a sheet, a tip and a toast.
class MotionSection extends StatefulWidget {
  const MotionSection({super.key});

  @override
  State<MotionSection> createState() => _MotionSectionState();
}

class _MotionSectionState extends State<MotionSection> {
  var _toast = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GalleryPanel(
          child: Wrap(
            spacing: Tokens.space5,
            runSpacing: Tokens.space3,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AppPopover(
                builder: (context, handle) => AppButton(
                  label: 'Menu',
                  kind: ButtonKind.secondary,
                  opensMenu: true,
                  onPressed: handle.open,
                ),
                popoverBuilder: (context, handle) => AppMenu(
                  entries: [
                    MenuEntry(
                      label: 'Watching',
                      selected: true,
                      onPressed: handle.close,
                    ),
                    MenuEntry(label: 'Planned', onPressed: handle.close),
                    MenuEntry(label: 'Completed', onPressed: handle.close),
                  ],
                ),
              ),
              const _SheetKey(),
              HoverTip(
                label: 'Marked as seen',
                child: IconSquareButton(
                  icon: AppIcons.search,
                  label: 'Tip',
                  onPressed: () {},
                ),
              ),
              AppButton(
                label: _toast ? 'Hide the toast' : 'Show the toast',
                kind: ButtonKind.secondary,
                onPressed: () => setState(() => _toast = !_toast),
              ),
            ],
          ),
        ),
        const SizedBox(height: Tokens.space3),
        SizedBox(
          height: Tokens.space5 * 3,
          child: Presence(
            visible: _toast,
            child: Align(
              alignment: Alignment.bottomLeft,
              child: SizedBox(
                width: Tokens.toastMaxWidth,
                child: ToastView(
                  message: 'Completed',
                  detail: 'Sousou no Frieren',
                  closeLabel: 'Close',
                  onClose: () => setState(() => _toast = false),
                ),
              ),
            ),
          ),
        ),
        Text(
          'Menus and popovers grow out of what opened them on a spring, '
          'from 88% of their size as they fade in, and shrink back into it '
          'the same way; a click while one moves turns it straight round. '
          'The toast and tips only fade, ease-out in over 120 ms and ease-in '
          'out over 80 ms. A tip waits 400 ms. With reduced motion on, all of '
          'it is instant.',
          style: AppText.paragraph(Tokens.inkSoft),
        ),
      ],
    );
  }
}

/// Opens a real sheet over the gallery. It always counts as changed, so
/// Cancel asks first; Done closes it.
class _SheetKey extends StatefulWidget {
  const _SheetKey();

  @override
  State<_SheetKey> createState() => _SheetKeyState();
}

class _SheetKeyState extends State<_SheetKey>
    with FadingPortalOwner<_SheetKey> {
  @override
  Widget build(BuildContext context) => FadingPortal(
    controller: portal,
    visible: portalOpen,
    ownLayer: true,
    overlay: (context) => AppSheet(
      title: 'Sheet',
      changed: () => true,
      onCancel: closePortal,
      onDone: closePortal,
      child: Text(
        'Cancel, Escape, Back and a click on the dim ask first, as with an '
        'edit made. Done closes it.',
        style: AppText.paragraph(Tokens.inkSoft),
      ),
    ),
    child: AppButton(
      label: 'Open the sheet',
      kind: ButtonKind.secondary,
      onPressed: openPortal,
    ),
  );
}
