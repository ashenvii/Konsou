import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../components/close_only_guard.dart';
import '../../app/score_key.dart';
import '../../app/toast_host.dart';
import '../../components/app_menu.dart';
import '../../components/cap_centered_text.dart';
import '../../components/nekomimi_peek.dart';
import '../../components/one_line_text.dart';
import '../../components/panel_frame.dart';
import '../../components/foot_sheet.dart';
import '../../components/hairline.dart';
import '../../components/hover_tip.dart';
import '../../components/episode_control.dart';
import '../../components/pressable.dart';
import '../../components/flat_key.dart';
import '../../components/status_mark.dart';
import '../../components/touch_target.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../icons/app_icon.dart';
import '../../library/entry_status.dart';
import '../../library/library_row.dart';
import '../../library/row_labels.dart';
import 'card_details.dart';
import 'status_keys.dart';

/// What right click (or the three dots, or the Menu key) opens on a Library
/// title, one height for every title (DECISIONS "A calmer look, round 4",
/// option C): the title page made small. Its picture and name on top
/// ([details]); then the edits, the five statuses as keys with their words and
/// the current one lit, the only place that says it, the episode with minus
/// and plus, and your score; then Open details, and Remove from list last, in
/// red. Shortcuts show at the rows' ends, but not on a touch screen: Enter opens, Delete removes, 1 to 5
/// set the statuses. An edit keeps the panel open, so the change shows in it;
/// Open details and Remove close it, as do Escape and a click outside.
class QuickPanel extends StatelessWidget {
  const QuickPanel({
    super.key,
    required this.row,
    required this.details,
    required this.onStatus,
    required this.onMinus,
    required this.onPlus,
    required this.onSetEpisodes,
    required this.onOpen,
    required this.onRemove,
    required this.onClose,
    this.listed = true,
    this.sheet = false,
    this.onWrongTitle,
    this.insideRegion,
  });

  /// The [TapRegion] group the panel opened inside, which its submenus join
  /// too, so a pick in one is not a click outside.
  final Object? insideRegion;

  /// Unlinks the title from its page, as the Detail page's Wrong title
  /// does; set only on the page's own title, which shows it over Remove.
  final VoidCallback? onWrongTitle;

  /// A sheet up from the bottom of a phone: the window's full width, up to
  /// the bar's height from its top, clear of the system's bar at its foot.
  final bool sheet;

  final LibraryRow row;

  /// False for a title not on the list yet: no status is lit, a status key
  /// adds it, and the episode, your score and Remove wait, greyed, for it to
  /// be added.
  final bool listed;

  /// The top ([CardDetails]).
  final Widget details;
  final ValueChanged<EntryStatus> onStatus;

  /// Episodes less, told how many when held; null at none.
  final ValueChanged<int>? onMinus;
  final ValueChanged<int> onPlus;

  /// The count typed into the display.
  final ValueChanged<int> onSetEpisodes;

  /// Opens the title's page; null on the page itself, which hides Open
  /// details and Enter.
  final VoidCallback? onOpen;
  final VoidCallback onRemove;
  final VoidCallback onClose;

  /// The statuses with keys, which keys 1 to 5 also set while it is open.
  static const keyed = [
    EntryStatus.watching,
    EntryStatus.planned,
    EntryStatus.completed,
    EntryStatus.onHold,
    EntryStatus.dropped,
  ];

  static const openKeys = 'Enter';
  static const removeKeys = 'Delete';

  void _closeAfter(VoidCallback action) {
    action();
    onClose();
  }

  @override
  Widget build(BuildContext context) {
    final current = listed ? row.status : null;
    final onOpen = this.onOpen;
    void open() => _closeAfter(onOpen!);
    void remove() => _closeAfter(onRemove);
    final bindings = <SingleActivator, VoidCallback>{
      for (final (index, status) in keyed.indexed) ...{
        SingleActivator(digitKeys[index]): () => onStatus(status),
        SingleActivator(numpadKeys[index]): () => onStatus(status),
      },
      if (onOpen != null)
        for (final key in _openKeys) key: open,
      if (listed) _removeKey: remove,
    };
    final panel = Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        final run = _matching(bindings, event);
        // Enter on a focused key or row presses it; it opens only from the
        // panel itself
        if (run == null ||
            (_openKeys.any((key) => _accepts(key, event)) &&
                !node.hasPrimaryFocus)) {
          return KeyEventResult.ignored;
        }
        run();
        return KeyEventResult.handled;
      },
      child: PanelFrame(
        sheet: sheet,
        width: Tokens.titlePanelWidth,
        maxHeight: sheet ? getFootSheetHeight(context) : null,
        liftForKeyboard: true,
        gripOver: true,
        child: PanelScroll(
          children: [
            details,
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Tokens.space4,
                // room for the Nekomimi over the status
                Tokens.peekRoom + Tokens.space1,
                Tokens.space4,
                Tokens.space4,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CloseOnlyGuard(
                    child: Row(
                      children: [
                        for (final (index, status) in keyed.indexed) ...[
                          if (index > 0) const SizedBox(width: Tokens.space1),
                          Expanded(
                            child: _StatusKey(
                              // the first of them says which kind of watching
                              index == 0 && current == EntryStatus.rewatching
                                  ? EntryStatus.rewatching
                                  : status,
                              number: index + 1,
                              current: index == 0
                                  ? current?.isWatching ?? false
                                  : status == current,
                              onPressed: () => onStatus(status),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: Tokens.space4),
                  _Line(
                    'Episode',
                    listed: listed,
                    says: true,
                    // not on the list: nothing to count yet, so it is off
                    control: EpisodeControl(
                      count: countLibraryRow(row),
                      progress: getWatchedShare(row),
                      onSet: listed ? onSetEpisodes : null,
                      onMinus: listed ? onMinus : null,
                      onPlus: listed ? onPlus : null,
                    ),
                  ),
                  const SizedBox(height: Tokens.space2),
                  _Line(
                    'Your score',
                    listed: listed,
                    control: ScoreKey(
                      entryId: row.entryId,
                      score: listed ? row.score : null,
                      enabled: listed,
                      wrapStars: _holdKeys,
                    ),
                  ),
                ],
              ),
            ),
            const Hairline.inPanel(),
            if (onOpen != null) ...[
              CloseOnlyGuard(
                child: _rows([
                  MenuEntry(
                    label: 'Open details',
                    shortcut: openKeys,
                    showKeys: !TouchTarget.active,
                    onPressed: open,
                  ),
                ]),
              ),
              const Hairline.inPanel(),
            ],
            CloseOnlyGuard(
              child: _rows([
                if (onWrongTitle case final wrong?)
                  MenuEntry(
                    label: 'Wrong title',
                    onPressed: () => _closeAfter(wrong),
                  ),
                MenuEntry(
                  label: 'Remove from list',
                  destructive: true,
                  shortcut: removeKeys,
                  showKeys: !TouchTarget.active,
                  onPressed: listed ? remove : null,
                ),
              ]),
            ),
          ],
        ),
      ),
    );
    // named by the title at its top (CardDetails)
    return Semantics(scopesRoute: true, explicitChildNodes: true, child: panel);
  }

  static const _openKeys = [
    SingleActivator(LogicalKeyboardKey.enter),
    SingleActivator(LogicalKeyboardKey.numpadEnter),
  ];
  static const _removeKey = SingleActivator(LogicalKeyboardKey.delete);

  /// The panel's own keys but Enter, which the ten stars keep from reaching
  /// it: Delete or a number there must not remove the title or set a status.
  static final _panelOnlyKeys = [
    _removeKey,
    for (final key in [...digitKeys, ...numpadKeys]) SingleActivator(key),
  ];

  static bool _accepts(SingleActivator key, KeyEvent event) =>
      key.accepts(event, HardwareKeyboard.instance);

  static VoidCallback? _matching(
    Map<SingleActivator, VoidCallback> bindings,
    KeyEvent event,
  ) {
    for (final MapEntry(:key, :value) in bindings.entries) {
      if (_accepts(key, event)) return value;
    }
    return null;
  }

  // focus moves into the stars, so Escape closes them before the panel, and a
  // key of the panel's does nothing while they are open
  Widget _holdKeys(Widget stars) {
    final region = insideRegion;
    return Focus(
      autofocus: true,
      onKeyEvent: (_, event) =>
          _panelOnlyKeys.any((key) => _accepts(key, event))
          ? KeyEventResult.skipRemainingHandlers
          : KeyEventResult.ignored,
      child: region == null ? stars : TapRegion(groupId: region, child: stars),
    );
  }

  // menu rows sit a step in from the panel's edge, as in a menu, so their
  // text lines up with the rest at the panel's padding
  static Widget _rows(List<MenuEntry> entries) => Padding(
    padding: const EdgeInsets.all(Tokens.space1),
    child: AppMenu(entries: entries, panel: false),
  );
}

/// What a control sets, in label type, with the control at the right.
class _Line extends StatelessWidget {
  const _Line(
    this.label, {
    required this.listed,
    required this.control,
    this.says = false,
  });

  /// Whether [label] makes way for why an edit did not go through, so nothing
  /// lies over the panel's keys and nothing in it moves.
  final bool says;

  final String label;
  final bool listed;
  final Widget control;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: says
            ? Consumer(
                builder: (context, ref, _) =>
                    switch (ref.watch(panelNoticeProvider)) {
                      final notice? => _Notice(notice.text, notice.failed),
                      null => _name,
                    },
              )
            : _name,
      ),
      const SizedBox(width: Tokens.space3),
      control,
    ],
  );

  // the control says it to a screen reader
  Widget get _name => ExcludeSemantics(
    child: CapCenteredText(
      label,
      style: AppText.label(listed ? Tokens.ink : Tokens.inkMuted),
    ),
  );
}

class _Notice extends StatelessWidget {
  const _Notice(this.text, this.failed);

  final String text;
  final bool failed;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    // as tall as the line it stands in for, so the row keeps its height
    child: SizedBox(
      height: TouchTarget.keyHeight,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: CapCenteredText(
          text,
          style: AppText.label(failed ? Tokens.red : Tokens.pop, bold: true),
        ),
      ),
    ),
  );
}

/// A status's key: its icon over its word. The current one is on, with the
/// Nekomimi looking over it, and does nothing. It says its [number] key on a
/// short hover.
class _StatusKey extends StatelessWidget {
  const _StatusKey(
    this.status, {
    required this.number,
    required this.current,
    required this.onPressed,
  });

  final EntryStatus status;
  final int number;
  final bool current;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final ink = current ? Tokens.onPop : Tokens.ink;
    return HoverTip(
      label: status.label,
      keys: '$number',
      child: Pressable(
        label: status.label,
        selected: current,
        onPressed: current ? () {} : onPressed,
        cursor: current ? SystemMouseCursors.basic : SystemMouseCursors.click,
        builder: (context, state) => NekomimiPeek(
          up: current,
          child: FlatKey(
            words: true,
            face: true,
            on: current,
            lit: state.hovered && !current,
            sunk: state.pressed && !current,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: Tokens.space1,
                vertical: Tokens.space2,
              ),
              child: Column(
                children: [
                  AppIcon(
                    StatusMark.iconFor(status),
                    size: Tokens.iconSize,
                    color: ink,
                  ),
                  const SizedBox(height: Tokens.space2),
                  // the key says it to a screen reader; on a narrow phone the
                  // longest words shrink to fit
                  ExcludeSemantics(
                    child: SizedBox(
                      height: MediaQuery.textScalerOf(context)
                          .scale(Tokens.text1),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: OneLineText(
                          status.label,
                          style: AppText.label(ink, size: Tokens.text1),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
