import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../shell/quick_search_field.dart';
import 'quick_search_providers.dart';

/// The title bar's search field wired to Quick search: a click opens it, the
/// words typed in the field search, and the arrow keys, Enter, Ctrl+Enter and
/// Escape drive the results under it.
class QuickSearchBar extends ConsumerWidget {
  const QuickSearchBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final open = ref.watch(quickSearchProvider.select((state) => state.open));
    final search = ref.read(quickSearchProvider.notifier);
    return QuickSearchField(
      open: open,
      onOpen: search.open,
      onClose: search.close,
      onWarm: search.warm,
      onChanged: search.setQuery,
      onKeyEvent: (node, event) {
        if (event is! KeyUpEvent &&
            event.logicalKey == LogicalKeyboardKey.escape) {
          search.escape();
          return KeyEventResult.handled;
        }
        return handleSearchKey(search, event);
      },
    );
  }
}

/// The keys that move through a search's rows from its field: the arrows,
/// Enter, Ctrl+Enter and the Menu key. Escape is the caller's.
KeyEventResult handleSearchKey(TitleSearch search, KeyEvent event) {
  if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
    return KeyEventResult.ignored;
  }
  final key = event.logicalKey;
  if (search.menuOpen) {
    // the open status menu has the keys
    return KeyEventResult.ignored;
  } else if (key == LogicalKeyboardKey.contextMenu) {
    search.askMenu();
  } else if (key == LogicalKeyboardKey.arrowDown) {
    search.moveFocus(1);
  } else if (key == LogicalKeyboardKey.arrowUp) {
    search.moveFocus(-1);
  } else if (key == LogicalKeyboardKey.enter ||
      key == LogicalKeyboardKey.numpadEnter) {
    HardwareKeyboard.instance.isControlPressed
        ? search.completeFocused()
        : search.activate();
  } else {
    return KeyEventResult.ignored;
  }
  return KeyEventResult.handled;
}
