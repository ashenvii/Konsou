import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../app/rate_panel.dart';
import '../../components/app_menu.dart';
import '../../components/app_popover.dart';
import '../../components/cap_centered_text.dart';
import '../../components/floating_panel.dart';
import '../../components/hairline.dart';
import '../../components/hover_tip.dart';
import '../../components/episode_steppers.dart';
import '../../components/typed_count.dart';
import '../../components/popover_placement.dart';
import '../../components/pressable.dart';
import '../../components/raised_key.dart';
import '../../components/status_mark.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../icons/app_icon.dart';
import '../../library/entry_status.dart';
import '../../library/library_row.dart';
import '../../library/row_labels.dart';
import 'card_details.dart';
import 'status_keys.dart';
import '../../components/smooth_scroll.dart';

/// What right click (or the three dots, or the Menu key) opens on a Library
/// title, one height for every title, in three groups as a context menu
/// keeps them (owner picked F, 2026-12-03): a short preview ([details]) with
/// Open details first under it; then the quick edits, the four main statuses
/// as icon keys with the current one lit, the episode with minus and plus,
/// your score and More statuses, each opening beside the row; then Remove
/// from list last, in red. Shortcuts show at the rows' ends: Enter opens,
/// Delete removes, 1 to 4 set the statuses. An edit keeps the panel open, so
/// the change shows in it; Open details and Remove close it, as do Escape
/// and a click outside.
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
  });

  /// Unlinks the title from its page, as the Detail entry bar's Wrong title
  /// does; set only on the page's own title, which shows it under More
  /// statuses.
  final VoidCallback? onWrongTitle;

  /// A sheet up from the bottom of a phone: the window's full width, up to
  /// the bar's height from its top, clear of the system's bar at its foot.
  final bool sheet;

  final LibraryRow row;

  /// False for a title not on the list yet: no status is lit, a status key
  /// adds it, and the episode, your score and Remove wait, greyed, for it to
  /// be added.
  final bool listed;

  /// The preview on top ([CardDetails]).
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

  /// The statuses with keys, which keys 1 to 4 also set while it is open.
  static const keyed = [
    EntryStatus.watching,
    EntryStatus.planned,
    EntryStatus.completed,
    EntryStatus.onHold,
  ];

  /// The rarer statuses, under More statuses.
  static const more = [EntryStatus.dropped, EntryStatus.notInterested];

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
    return Focus(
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
      child: FloatingPanel(
        child: Container(
          width: sheet
              ? double.infinity
              : FloatingPanel.widthFor(MediaQuery.textScalerOf(context)),
          constraints: sheet
              ? BoxConstraints(
                  maxHeight:
                      MediaQuery.sizeOf(context).height - Tokens.barHeight,
                )
              : null,
          padding: sheet
              ? EdgeInsets.only(
                  bottom: MediaQuery.viewPaddingOf(context).bottom,
                )
              : null,
          // scrolls only in a window too short for it
          child: SmoothScroll(
            builder: (context, controller) => SingleChildScrollView(
              controller: controller,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(Tokens.space4),
                    child: details,
                  ),
                  const Hairline(),
                  if (onOpen != null) ...[
                    _rows([
                      MenuEntry(
                        label: 'Open details',
                        shortcut: openKeys,
                        showKeys: true,
                        onPressed: open,
                      ),
                    ]),
                    const Hairline(),
                  ],
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Tokens.space4,
                      Tokens.space4,
                      Tokens.space4,
                      Tokens.space2,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            for (final (index, status) in keyed.indexed) ...[
                              if (index > 0)
                                const SizedBox(width: Tokens.space2),
                              Expanded(
                                child: _StatusKey(
                                  status,
                                  current: status == current,
                                  onPressed: () => onStatus(status),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: Tokens.space3),
                        _EpisodeStep(
                          row: row,
                          listed: listed,
                          onMinus: onMinus,
                          onPlus: onPlus,
                          onSet: onSetEpisodes,
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Tokens.space1,
                      0,
                      Tokens.space1,
                      Tokens.space1,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Beside(
                          entry: (handle) => MenuEntry(
                            label: 'Your score',
                            count: row.score?.toString(),
                            value: row.score == null ? 'Rate' : null,
                            opensMenu: true,
                            onPressed: listed ? handle.open : null,
                          ),
                          menu: (handle) => RatePanel(
                            entryId: row.entryId,
                            score: row.score,
                            onPicked: handle.close,
                          ),
                        ),
                        _Beside(
                          entry: (handle) => MenuEntry(
                            label: 'More statuses',
                            value: current != null && more.contains(current)
                                ? current.label
                                : null,
                            opensMenu: true,
                            onPressed: handle.open,
                          ),
                          menu: (handle) => AppMenu(
                            entries: [
                              for (final status in more)
                                MenuEntry(
                                  label: status.label,
                                  selected: status == current,
                                  onPressed: () {
                                    if (status != current) onStatus(status);
                                    handle.close();
                                  },
                                ),
                            ],
                          ),
                        ),
                        if (onWrongTitle case final wrong?)
                          AppMenu(
                            entries: [
                              MenuEntry(
                                label: 'Wrong title',
                                onPressed: () => _closeAfter(wrong),
                              ),
                            ],
                            panel: false,
                          ),
                      ],
                    ),
                  ),
                  const Hairline(),
                  _rows([
                    MenuEntry(
                      label: 'Remove from list',
                      destructive: true,
                      shortcut: removeKeys,
                      showKeys: true,
                      onPressed: listed ? remove : null,
                    ),
                  ]),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static const _openKeys = [
    SingleActivator(LogicalKeyboardKey.enter),
    SingleActivator(LogicalKeyboardKey.numpadEnter),
  ];
  static const _removeKey = SingleActivator(LogicalKeyboardKey.delete);

  /// The panel's own keys but Enter, which a submenu keeps from reaching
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

  // menu rows sit a step in from the panel's edge, as in a menu, so their
  // text lines up with the rest at the panel's padding
  static Widget _rows(List<MenuEntry> entries) => Padding(
    padding: const EdgeInsets.all(Tokens.space1),
    child: AppMenu(entries: entries, panel: false),
  );
}

/// A menu row that opens [menu] beside it, its first row level with it.
class _Beside extends StatelessWidget {
  const _Beside({required this.entry, required this.menu});

  final MenuEntry Function(PopoverHandle handle) entry;
  final Widget Function(PopoverHandle handle) menu;

  @override
  Widget build(BuildContext context) {
    return AppPopover(
      gap: Tokens.space1,
      place: placeSubmenu,
      builder: (context, handle) =>
          AppMenu(entries: [entry(handle)], panel: false),
      // focus moves into it, so Escape closes it before the panel
      popoverBuilder: (context, handle) => Focus(
        autofocus: true,
        onKeyEvent: (_, event) =>
            QuickPanel._panelOnlyKeys.any(
              (key) => QuickPanel._accepts(key, event),
            )
            ? KeyEventResult.skipRemainingHandlers
            : KeyEventResult.ignored,
        child: menu(handle),
      ),
    );
  }
}

/// The episode you are on against the total, in the same count as the
/// title's card and list row, with minus and plus at the right as flat tools,
/// so the row reads as a menu row. Its name is in label type, as the menu rows under it are.
class _EpisodeStep extends StatelessWidget {
  const _EpisodeStep({
    required this.row,
    required this.listed,
    required this.onMinus,
    required this.onPlus,
    required this.onSet,
  });

  final LibraryRow row;
  final bool listed;
  final ValueChanged<int>? onMinus;
  final ValueChanged<int> onPlus;
  final ValueChanged<int> onSet;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: CapCenteredText(
            'Episode',
            style: AppText.label(listed ? Tokens.ink : Tokens.inkMuted),
          ),
        ),
        // not on the list: nothing to count yet, so it cannot be typed into
        IgnorePointer(
          ignoring: !listed,
          child: TypedCount(
            count: countLibraryRow(row),
            progress: getWatchedShare(row),
            onSet: onSet,
          ),
        ),
        const SizedBox(width: Tokens.space3),
        EpisodeSteppers(
          onMinus: listed ? onMinus : null,
          onPlus: listed ? onPlus : null,
          flat: true,
        ),
      ],
    );
  }
}

/// A status's icon key. The current one is lit in pop and does nothing. It
/// says its status and key on a short hover.
class _StatusKey extends StatelessWidget {
  const _StatusKey(
    this.status, {
    required this.current,
    required this.onPressed,
  });

  final EntryStatus status;
  final bool current;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final number = QuickPanel.keyed.indexOf(status) + 1;
    return HoverTip(
      label: status.label,
      keys: '$number',
      child: Pressable(
        label: status.label,
        selected: current,
        onPressed: current ? () {} : onPressed,
        cursor: current ? SystemMouseCursors.basic : SystemMouseCursors.click,
        builder: (context, state) => RaisedKey(
          primary: current,
          lit: state.hovered && !current,
          sunk: state.pressed && !current,
          child: SizedBox(
            height: Tokens.controlHeight,
            child: Center(
              child: AppIcon(
                StatusMark.iconFor(status),
                size: Tokens.iconSize,
                color: current ? Tokens.onPop : Tokens.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
