import 'dart:async';

import 'package:flutter/gestures.dart'
    show kBackMouseButton, kForwardMouseButton;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../components/back_guard.dart';
import '../components/is_typing.dart';
import '../components/open_layer.dart';
import '../library/library_view.dart';
import '../screens/library/library_keys.dart';
import '../screens/library/status_keys.dart';
import '../shell/app_rail.dart' show railDestinations, settingsPath;
import 'forward_pages.dart';
import 'library_providers.dart';
import 'quick_search_providers.dart';
import 'settings_providers.dart';
import 'sync_cloud_key.dart' show startSync;
import 'toast_host.dart';

/// Where a shortcut works, the headings of the shortcuts list.
enum ShortcutPlace {
  anywhere('Anywhere'),
  title('On a title in a list'),
  library('Library'),
  tabs('Library tabs');

  const ShortcutPlace(this.label);

  final String label;
}

/// One keyboard shortcut as the shortcuts list shows it: name, keys, where.
class AppShortcut {
  const AppShortcut(this.name, this.keys, this.place, {this.otherKeys});

  final String name;
  final String keys;
  final ShortcutPlace place;

  /// A second way to do the same, such as a mouse key.
  final String? otherKeys;
}

/// Every shortcut, in the order the list shows them.
const appShortcuts = [
  AppShortcut('Quick search', 'Ctrl+K', ShortcutPlace.anywhere),
  AppShortcut('Library', 'Ctrl+1', ShortcutPlace.anywhere),
  AppShortcut('Watching', 'Ctrl+2', ShortcutPlace.anywhere),
  AppShortcut('Discover', 'Ctrl+3', ShortcutPlace.anywhere),
  AppShortcut('Settings', 'Ctrl+,', ShortcutPlace.anywhere),
  AppShortcut('Undo', 'Ctrl+Z', ShortcutPlace.anywhere),
  AppShortcut(
    'Redo',
    'Ctrl+Y',
    ShortcutPlace.anywhere,
    otherKeys: 'Ctrl+Shift+Z',
  ),
  AppShortcut(
    'Back',
    'Alt+Left',
    ShortcutPlace.anywhere,
    otherKeys: 'Mouse back',
  ),
  AppShortcut(
    'Forward',
    'Alt+Right',
    ShortcutPlace.anywhere,
    otherKeys: 'Mouse forward',
  ),
  AppShortcut(
    'Find in the Library or Settings',
    'Ctrl+F',
    ShortcutPlace.anywhere,
  ),
  AppShortcut('Sync now', 'F5', ShortcutPlace.anywhere, otherKeys: 'Ctrl+R'),
  AppShortcut('Close a menu', 'Esc', ShortcutPlace.anywhere),
  AppShortcut('Full screen', 'F11', ShortcutPlace.anywhere),
  AppShortcut('Watching', '1', ShortcutPlace.title),
  AppShortcut('Planned', '2', ShortcutPlace.title),
  AppShortcut('Completed', '3', ShortcutPlace.title),
  AppShortcut('On hold', '4', ShortcutPlace.title),
  AppShortcut('Dropped', '5', ShortcutPlace.title),
  AppShortcut('Add an episode', '+', ShortcutPlace.title),
  AppShortcut(
    'Quick panel',
    'Menu',
    ShortcutPlace.title,
    otherKeys: 'Shift+F10',
  ),
  AppShortcut('Clear or close Find', 'Esc', ShortcutPlace.library),
  AppShortcut('Filters', 'Shift+F', ShortcutPlace.library),
  AppShortcut('Next view', 'V', ShortcutPlace.library),
  AppShortcut('Display', 'Shift+V', ShortcutPlace.library),
  AppShortcut('Jump to a letter', 'A to Z', ShortcutPlace.library),
  AppShortcut('All', 'Alt+1', ShortcutPlace.tabs),
  AppShortcut('Watching', 'Alt+2', ShortcutPlace.tabs),
  AppShortcut('Planned', 'Alt+3', ShortcutPlace.tabs),
  AppShortcut('Completed', 'Alt+4', ShortcutPlace.tabs),
  AppShortcut('On hold', 'Alt+5', ShortcutPlace.tabs),
  AppShortcut('Dropped', 'Alt+6', ShortcutPlace.tabs),
];

/// Handles the app-wide keys around the shell, those of the title under the
/// pointer, and the Library's when open.
class AppShortcuts extends ConsumerStatefulWidget {
  const AppShortcuts({
    super.key,
    required this.child,
    this.libraryOpen = false,
    this.settingsOpen = false,
    this.supportOpen = false,
  });

  final Widget child;

  final bool libraryOpen;
  final bool settingsOpen;

  /// Escape goes back from Support, which lies over the page it was opened on.
  final bool supportOpen;

  @override
  ConsumerState<AppShortcuts> createState() => _AppShortcutsState();
}

class _AppShortcutsState extends ConsumerState<AppShortcuts> {
  final _node = FocusNode(skipTraversal: true);

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_keepKeys);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_keepKeys);
    _node.dispose();
    super.dispose();
  }

  // a field that closes can leave the keyboard with nothing under here, and
  // the app would hear no key at all until something is clicked
  void _keepKeys() {
    final focus = FocusManager.instance.primaryFocus;
    if (focus is FocusScopeNode && _node.ancestors.contains(focus)) {
      _node.requestFocus();
    }
  }

  static const _numberKeys = [...digitKeys, LogicalKeyboardKey.digit6];

  @override
  Widget build(BuildContext context) {
    final AppShortcuts(:child, :libraryOpen, :settingsOpen, :supportOpen) =
        widget;
    // the Library's keys wait while the review or Quick search is open over it
    final covered =
        ref.watch(toastHostProvider.select((state) => state.reviewOpen)) ||
        ref.watch(quickSearchProvider.select((state) => state.open));
    final libraryActive = libraryOpen && !covered;
    // and while a menu or a panel is, asked as the key is pressed
    VoidCallback onPage(VoidCallback run) => () {
      if (!OpenLayer.isAnyOpen) run();
    };
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true): () =>
            _back(context),
        const SingleActivator(LogicalKeyboardKey.arrowRight, alt: true): () =>
            _forward(context, covered: covered),
        const SingleActivator(LogicalKeyboardKey.keyK, control: true): () =>
            _toggleSearch(ref),
        const SingleActivator(
          LogicalKeyboardKey.f5,
          includeRepeats: false,
        ): () =>
            startSync(context, ref),
        const SingleActivator(
          LogicalKeyboardKey.keyR,
          control: true,
          includeRepeats: false,
        ): () =>
            startSync(context, ref),
        if (!covered) ...{
          const SingleActivator(LogicalKeyboardKey.comma, control: true):
              onPage(() => GoRouter.maybeOf(context)?.go(settingsPath)),
          for (final (index, page) in railDestinations.indexed)
            for (final keys in [digitKeys, numpadKeys])
              SingleActivator(keys[index], control: true): onPage(
                () => GoRouter.maybeOf(context)?.go(page.path),
              ),
        },
        // Escape closes it wherever the keyboard is
        if (ref.watch(quickSearchProvider.select((state) => state.open)))
          const SingleActivator(LogicalKeyboardKey.escape): () =>
              ref.read(quickSearchProvider.notifier).escape()
        else if (supportOpen)
          const SingleActivator(LogicalKeyboardKey.escape): () =>
              _back(context),
        if (libraryActive || (settingsOpen && !covered))
          const SingleActivator(LogicalKeyboardKey.keyF, control: true): onPage(
            () => libraryOpen
                ? ref.read(libraryFindChoiceProvider.notifier).open()
                : ref.read(settingsFindRequestProvider.notifier).open(),
          ),
        if (libraryActive)
          for (final (index, tab) in LibraryTab.values.indexed)
            SingleActivator(_numberKeys[index], alt: true): onPage(
              () => ref.read(libraryTabChoiceProvider.notifier).select(tab),
            ),
      },
      // something always holds focus, so the keys are heard on a bare page
      child: Focus(
        focusNode: _node,
        autofocus: true,
        // keys no text field below has used
        onKeyEvent: (node, event) {
          var result = _handleUndoKey(ref, event, covered: covered);
          if (result == KeyEventResult.ignored && libraryActive) {
            result = handleLibraryKey(ref, event);
          }
          return result == KeyEventResult.ignored && !covered
              ? handleRowKey(ref, event)
              : result;
        },
        child: Listener(
          onPointerDown: (event) {
            if (event.buttons & kBackMouseButton != 0) _back(context);
            if (event.buttons & kForwardMouseButton != 0) {
              _forward(context, covered: covered);
            }
          },
          child: child,
        ),
      ),
    );
  }
}

// an open review is over everything, so it closes for the search
void _toggleSearch(WidgetRef ref) {
  ref.read(toastHostProvider.notifier).setReviewOpen(false);
  ref.read(quickSearchProvider.notifier).toggle();
}

// Back from a key or the mouse: what is open over the page closes first
void _back(BuildContext context) {
  if (!BackGuard.takeBack()) goBack(context);
}

// Forward waits while anything is open over the page
void _forward(BuildContext context, {required bool covered}) {
  if (covered || OpenLayer.isAnyOpen || BackGuard.isAnyShown) return;
  if (GoRouter.maybeOf(context) case final router?) {
    ForwardPages.of(router).forward();
  }
}

// Ctrl+Z, and Ctrl+Y or Ctrl+Shift+Z. A text field keeps them for its text
KeyEventResult _handleUndoKey(
  WidgetRef ref,
  KeyEvent event, {
  required bool covered,
}) {
  final keys = HardwareKeyboard.instance;
  final key = event.logicalKey;
  final z = key == LogicalKeyboardKey.keyZ;
  if (event is! KeyDownEvent ||
      !(z || key == LogicalKeyboardKey.keyY) ||
      !keys.isControlPressed ||
      keys.isAltPressed ||
      (!z && keys.isShiftPressed) ||
      isTyping()) {
    return KeyEventResult.ignored;
  }
  final host = ref.read(toastHostProvider.notifier);
  final toast = ref.read(toastHostProvider).shown;
  final actions = ref.read(entryActionsProvider);
  if (!z || keys.isShiftPressed) {
    if (!covered) unawaited(actions.redoLast());
    return KeyEventResult.handled;
  }
  // the toast's own Undo, unless an edit was made since that has no toast, as
  // a score has none. Over the page only the toast's works
  final step = toast?.step ?? toast?.newest;
  if (toast?.undo != null &&
      (covered || step == null || step == actions.history.lastDone)) {
    unawaited(host.undoNewest());
  } else if (!covered) {
    unawaited(actions.undoLast());
  }
  return KeyEventResult.handled;
}

/// Back by the router; with nothing behind, the Library.
void goBack(BuildContext context) {
  if (GoRouter.maybeOf(context) case final router?) {
    ForwardPages.of(router).back();
  }
}
