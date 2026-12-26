import 'dart:math' show max;

import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'app_menu.dart';
import 'cap_centered_text.dart';
import 'floating_panel.dart';
import 'hairline.dart';
import 'open_layer.dart';
import 'presence.dart';
import 'pulled_sheet.dart';
import 'sheet_hold.dart';
import 'sheet_layer.dart';
import 'smooth_scroll.dart';
import 'text_action.dart';

/// A sheet over the dimmed page for editing one thing: [SheetPanel] centred
/// under the top when the window has room, else up from the bottom, full
/// width, on a [FadingPortal] that [comesUp]. Cancel, Escape, a click on the
/// dim, Back and a pull down close it at once when nothing [changed]; with changes they ask "Discard changes?" first. Done
/// saves (DECISIONS "Detail, the sheet's Cancel").
class AppSheet extends StatefulWidget {
  const AppSheet({
    super.key,
    required this.title,
    required this.changed,
    required this.onCancel,
    required this.onDone,
    required this.child,
  });

  final String title;

  /// Whether closing without Done would lose an edit.
  final ValueGetter<bool> changed;

  /// Closes without saving.
  final VoidCallback onCancel;

  /// Saves and closes.
  final VoidCallback onDone;
  final Widget child;

  /// Whether a sheet [width] wide fits in [room] with the page's margin on
  /// both sides; when not, it comes up from the bottom.
  static bool centres(double room, double width) =>
      room >= width + 2 * Tokens.space5;

  /// Whether it comes up from the bottom here, which its [FadingPortal] has to
  /// know: it is then on a spring and slides.
  static bool comesUp(BuildContext context) => !centres(
    MediaQuery.sizeOf(context).width -
        MediaQuery.paddingOf(context).horizontal,
    _widthFor(context),
  );

  static double _widthFor(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(Tokens.sheetWidth);

  @override
  State<AppSheet> createState() => _AppSheetState();
}

class _AppSheetState extends State<AppSheet> {
  var _asking = false;

  void _close() {
    if (_asking) {
      setState(() => _asking = false);
    } else if (widget.changed()) {
      setState(() => _asking = true);
    } else {
      widget.onCancel();
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = AppSheet._widthFor(context);
    final slides = Presence.holdOf(context) != null;
    return SheetLayer(
      onClose: _close,
      builder: (context, constraints) {
        final centres = AppSheet.centres(constraints.maxWidth, width);
        final held = SheetHold(
          child: SheetPanel(
            foot: centres ? 0 : MediaQuery.paddingOf(context).bottom,
            title: widget.title,
            onCancel: _close,
            onDone: widget.onDone,
            asking: _asking
                ? OpenLayer(
                    child: _Discard(
                      onDiscard: widget.onCancel,
                      onKeep: () => setState(() => _asking = false),
                    ),
                  )
                : null,
            child: widget.child,
          ),
        );
        final keyboard = MediaQuery.viewInsetsOf(context).bottom;
        if (!centres) {
          return Padding(
            padding: EdgeInsets.only(bottom: keyboard),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: max(
                    0,
                    constraints.maxHeight - keyboard - Tokens.barHeight,
                  ),
                ),
                child: slides ? _SlidesUp(onClose: _close, child: held) : held,
              ),
            ),
          );
        }
        final centred = Padding(
          padding: const EdgeInsets.all(Tokens.space5)
              .copyWith(bottom: max(Tokens.space5, keyboard)),
          child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(width: width, child: held),
          ),
        );
        // the phone was turned while it was up
        return slides
            ? FadeTransition(
                opacity: Presence.heldOf(context)!,
                child: centred,
              )
            : centred;
      },
    );
  }
}

// up from under the window's foot, and down again with a finger
class _SlidesUp extends StatelessWidget {
  const _SlidesUp({required this.onClose, required this.child});

  final VoidCallback onClose;
  final Widget child;

  @override
  Widget build(BuildContext context) => SlideTransition(
    position: Presence.heldOf(context)!
        .drive(Tween(begin: const Offset(0, 1), end: Offset.zero)),
    child: PresenceSheet(onClose: onClose, child: child),
  );
}

/// The sheet itself: Cancel, the title and Done along its top, a line, then
/// [child] scrolling under them. [asking] lies over it under Cancel.
class SheetPanel extends StatelessWidget {
  const SheetPanel({
    super.key,
    required this.title,
    required this.onCancel,
    required this.onDone,
    required this.child,
    this.asking,
    this.foot = 0,
  });

  /// Room under it for a phone's gesture bar.
  final double foot;

  final String title;
  final VoidCallback onCancel;
  final VoidCallback onDone;
  final Widget child;
  final Widget? asking;

  @override
  Widget build(BuildContext context) {
    final asking = this.asking;
    final top = Container(
      height: Tokens.barHeight,
      padding: const EdgeInsets.symmetric(horizontal: Tokens.space1),
      child: NavigationToolbar(
        middleSpacing: Tokens.space1,
        leading: Center(
          widthFactor: 1,
          child: TextAction(
            label: 'Cancel',
            quiet: true,
            bold: false,
            onPressed: onCancel,
          ),
        ),
        middle: Semantics(
          container: true,
          header: true,
          namesRoute: true,
          // with very large text the title shrinks, never the keys
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: CapCenteredText(
              title,
              style: AppText.label(Tokens.ink, bold: true),
            ),
          ),
        ),
        trailing: TextAction(label: 'Done', onPressed: onDone),
      ),
    );
    final pulls = SheetPull.maybeOf(context) != null;
    return FloatingPanel(
      child: Stack(
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PullArea(
                child: pulls
                    ? Stack(children: [top, const SheetGrip()])
                    : top,
              ),
              const Hairline.inPanel(),
              Flexible(
                child: SmoothScroll(
                  builder: (context, controller) => SingleChildScrollView(
                    controller: controller,
                    padding: const EdgeInsets.all(Tokens.space4)
                        .copyWith(bottom: Tokens.space4 + foot),
                    child: child,
                  ),
                ),
              ),
            ],
          ),
          if (asking != null) ...[
            // a click anywhere else on the sheet keeps editing
            Positioned.fill(child: asking),
          ],
        ],
      ),
    );
  }
}

/// "Discard changes?" under Cancel, with Discard and Keep editing. A click
/// beside it keeps editing.
class _Discard extends StatelessWidget {
  const _Discard({required this.onDiscard, required this.onKeep});

  final VoidCallback onDiscard;
  final VoidCallback onKeep;

  @override
  Widget build(BuildContext context) {
    final width = FloatingPanel.widthFor(MediaQuery.textScalerOf(context));
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onKeep,
      child: Align(
        alignment: Alignment.topLeft,
        child: Padding(
          padding: const EdgeInsets.only(
            left: Tokens.space1,
            top: Tokens.barHeight,
          ),
          child: SizedBox(
            width: width,
            child: FloatingPanel(
              child: Padding(
                padding: const EdgeInsets.all(Tokens.space1),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        Tokens.space3,
                        Tokens.space2,
                        Tokens.space3,
                        Tokens.space2,
                      ),
                      child: Text(
                        'Discard changes?',
                        style: AppText.caption(Tokens.inkMuted, bold: true),
                      ),
                    ),
                    AppMenu(
                      panel: false,
                      entries: [
                        MenuEntry(
                          label: 'Discard',
                          destructive: true,
                          onPressed: onDiscard,
                        ),
                        MenuEntry(label: 'Keep editing', onPressed: onKeep),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
