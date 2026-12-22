import 'package:flutter/gestures.dart' show kBackMouseButton;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../components/back_guard.dart';
import '../components/open_layer.dart';
import '../library/library_view.dart';
import '../screens/library/library_keys.dart';
import '../shell/app_rail.dart' show libraryPath;
import 'library_providers.dart';
import 'quick_search_providers.dart';
import 'toast_host.dart';

/// One keyboard shortcut as the shortcuts list shows it: name, keys, where.
class AppShortcut {
  const AppShortcut(this.name, this.keys, this.where);

  final String name;
  final String keys;
  final String where;
}

/// Every shortcut, in the order the list shows them.
const appShortcuts = [
  AppShortcut('Undo', 'Ctrl+Z', 'While a toast with Undo shows'),
  AppShortcut('Quick search', 'Ctrl+K', 'Anywhere'),
  AppShortcut('Back', 'Alt+Left', 'Anywhere'),
  AppShortcut('Back', 'Mouse back button', 'Anywhere'),
  AppShortcut('Full screen', 'F11', 'Anywhere, on Windows'),
  AppShortcut('Find a title', 'Ctrl+F', 'Library'),
  AppShortcut('Clear Find, or close it when empty', 'Esc', 'Library, in Find'),
  AppShortcut('Show or hide filters', 'Shift+F', 'Library'),
  AppShortcut('Open Display', 'Shift+V', 'Library'),
  AppShortcut('Show All', 'Alt+1', 'Library'),
  AppShortcut('Show Watching', 'Alt+2', 'Library'),
  AppShortcut('Show Planned', 'Alt+3', 'Library'),
  AppShortcut('Show Completed', 'Alt+4', 'Library'),
  AppShortcut('Show On hold', 'Alt+5', 'Library'),
  AppShortcut('Show Dropped', 'Alt+6', 'Library'),
  AppShortcut('Show Not interested', 'Alt+7', 'Library'),
  AppShortcut('Set Watching', '1', 'Library, on the hovered or focused row'),
  AppShortcut('Set Planned', '2', 'Library, on the hovered or focused row'),
  AppShortcut('Set Completed', '3', 'Library, on the hovered or focused row'),
  AppShortcut('Set On hold', '4', 'Library, on the hovered or focused row'),
  AppShortcut('Add an episode', '+', 'Library, on a watched title'),
  AppShortcut('Close a menu or popover', 'Esc', 'Anywhere one is open'),
];

/// Handles the app-wide keys around the shell, and the Library's when open.
class AppShortcuts extends ConsumerWidget {
  const AppShortcuts({
    super.key,
    required this.child,
    this.libraryOpen = false,
  });

  final Widget child;

  final bool libraryOpen;

  static const _numberKeys = [
    LogicalKeyboardKey.digit1,
    LogicalKeyboardKey.digit2,
    LogicalKeyboardKey.digit3,
    LogicalKeyboardKey.digit4,
    LogicalKeyboardKey.digit5,
    LogicalKeyboardKey.digit6,
    LogicalKeyboardKey.digit7,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
        const SingleActivator(LogicalKeyboardKey.keyZ, control: true): () =>
            ref.read(toastHostProvider.notifier).undoNewest(),
        const SingleActivator(LogicalKeyboardKey.keyK, control: true): () =>
            ref.read(quickSearchProvider.notifier).toggle(),
        // Escape closes it wherever the keyboard is
        if (ref.watch(quickSearchProvider.select((state) => state.open)))
          const SingleActivator(LogicalKeyboardKey.escape): () =>
              ref.read(quickSearchProvider.notifier).escape(),
        if (libraryActive) ...{
          const SingleActivator(LogicalKeyboardKey.keyF, control: true): onPage(
            () => ref.read(libraryFindChoiceProvider.notifier).open(),
          ),
        },
        if (libraryActive)
          for (final (index, tab) in LibraryTab.values.indexed)
            SingleActivator(_numberKeys[index], alt: true): onPage(
              () => ref.read(libraryTabChoiceProvider.notifier).select(tab),
            ),
      },
      // something always holds focus, so the keys are heard on a bare page
      child: Focus(
        autofocus: true,
        skipTraversal: true,
        // keys on the Library's rows, which no text field below has used
        onKeyEvent: libraryActive
            ? (node, event) => handleLibraryKey(ref, event)
            : null,
        child: Listener(
          onPointerDown: (event) {
            if (event.buttons & kBackMouseButton != 0) _back(context);
          },
          child: child,
        ),
      ),
    );
  }
}

// Back from a key or the mouse: what is open over the page closes first
void _back(BuildContext context) {
  if (!BackGuard.takeBack()) goBack(context);
}

/// Back by the router; with nothing behind, the Library.
void goBack(BuildContext context) {
  final router = GoRouter.maybeOf(context);
  if (router == null) return;
  router.canPop() ? router.pop() : router.go(libraryPath);
}
