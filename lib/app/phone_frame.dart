import 'dart:math' show max;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../components/page_title.dart';
import '../components/phone_window.dart';
import '../components/search_side.dart';
import '../components/touch_target.dart';
import '../design/tokens.dart';
import '../icons/app_icons.dart';
import '../library/count_format.dart';
import '../screens/library/library_filters.dart';
import '../screens/settings/settings_parts.dart';
import '../screens/settings/sync_words.dart';
import '../shell/app_rail.dart';
import '../shell/floating_search.dart';
import '../shell/phone_opened_page.dart';
import '../shell/phone_page.dart';
import '../shell/shell_scene.dart';
import '../shell/side_menu.dart';
import 'library_providers.dart';
import 'open_settings.dart';
import 'open_support.dart';
import 'quick_search_providers.dart';
import 'saved_choice.dart';
import 'settings_providers.dart';
import 'shortcuts.dart';
import 'scene_look.dart';
import 'sync_account.dart';

part 'phone_frame.g.dart';

const _searchSideKey = 'phone.searchSide';

/// The side a phone's search key floats on, kept on this device.
@Riverpod(keepAlive: true)
class SearchSideChoice extends _$SearchSideChoice {
  @override
  Future<SearchSide> build() =>
      readChoice(_searchSideKey, SearchSide.values, SearchSide.right);

  Future<void> pick(SearchSide side) async {
    state = AsyncData(side);
    await saveChoice(_searchSideKey, side);
  }
}

/// What a phone puts round each page; on the PC the page alone, whose window
/// frame is the shell's. The pages of the bar have the whole frame, Settings
/// and each of its parts a heading with a key back, and a title's page only
/// the search key.
class PhoneFrame extends ConsumerWidget {
  const PhoneFrame({
    super.key,
    required this.location,
    required this.child,
    this.settingsPart,
    this.wordmark,
    this.cloud,
  });

  /// The page's own route.
  final String location;
  final Widget child;

  /// The part of Settings asked for, when that is the page.
  final String? settingsPart;
  final Widget? wordmark;
  final Widget? cloud;

  /// Whether [location] has the search key over it.
  static bool hasSearchKey(String location) =>
      _isInBar(location) ||
      location.startsWith('/title/') ||
      location.startsWith('/entry/');

  static bool _isInBar(String location) => [
    ...railDestinations,
    ...hiddenDestinations,
  ].any((page) => page.path == location);

  /// The room a toast keeps at each side of any page, the same whether the
  /// page has a bar or not, so a toast never moves as one page gives way to
  /// another: on the bar and beside the search key, on an upright phone and on
  /// its side, and always over the keyboard. A [wide] one stands over the key
  /// of an upright phone, for the room its stars need.
  static EdgeInsets getToastRoom(
    BuildContext context,
    SearchSide side, {
    bool wide = false,
  }) {
    final upright = isUpright(context);
    final bars = MediaQuery.paddingOf(context);
    final beside =
        (upright ? Tokens.space4 : FloatingSearch.getInset(context)) +
        Tokens.searchKeySize;
    final over = upright && wide;
    final left = !over && side == SearchSide.left;
    final right = !over && side == SearchSide.right;
    final room =
        bars +
        EdgeInsets.only(
          left:
              (upright ? 0 : Tokens.phoneRailWidth) +
              (left
                  ? (upright ? beside : Tokens.space4 + Tokens.searchKeySize)
                  : 0),
          right: right ? beside : 0,
          bottom: !upright
              ? 0
              // the toast's own margin is part of the key's room
              : Tokens.phoneBarHeight +
                    (over ? FloatingSearch.room - Tokens.space4 : 0),
        );
    return room.copyWith(
      bottom: max(room.bottom, MediaQuery.viewInsetsOf(context).bottom),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!TouchTarget.active) return child;
    if (!hasSearchKey(location)) {
      return PhoneOpenedPage(
        title: location == settingsPath ? _SettingsTitle(settingsPart) : null,
        onBack: () => goBack(context),
        child: child,
      );
    }
    final side = ref.watch(searchSideChoiceProvider).value ?? SearchSide.right;
    void search() => ref.read(quickSearchProvider.notifier).open();
    if (!_isInBar(location)) {
      return PhoneOpenedPage(
        onBack: () => goBack(context),
        child: FloatingSearch(onPressed: search, side: side, child: child),
      );
    }
    final look = ref.watch(sceneLookProvider);
    // the filters beside the Library reach down to where the key floats
    final filtering =
        location == libraryPath &&
        ref.watch(libraryFilterOpenProvider) &&
        !hasFilterSheet(context);
    return PhonePage(
      location: location,
      onSelect: (path) => context.go(path),
      // Discover has the search on its page
      onSearch: filtering || location == discoverPath ? null : search,
      searchSide: side,
      look: look,
      wordmark: wordmark,
      cloud: cloud,
      menu: ({required open, required close}) =>
          _Menu(open: open, onClose: close, look: look),
      child: child,
    );
  }
}

// "Settings", or on a phone the name of the part that has the page
class _SettingsTitle extends ConsumerWidget {
  const _SettingsTitle(this.part);

  final String? part;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listParts = readSettingsParts(ref);
    final shown = isPhone(context)
        ? findSettingsPart(listParts(phone: true), part)
        : null;
    return Semantics(
      header: true,
      // its capitals level with the arrow
      child: Padding(
        padding: const EdgeInsets.only(top: Tokens.wordmarkDrop),
        child: PageTitle(shown?.label ?? settingsDestination.label),
      ),
    );
  }
}

// the side menu fed by the app. What it opens is pushed over the page, so
// Back finds the menu as it was left
class _Menu extends ConsumerWidget {
  const _Menu({required this.open, required this.onClose, required this.look});

  final bool open;
  final VoidCallback onClose;
  final SceneLook look;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final titles = ref.watch(titleCountProvider).value;
    final account = ref.watch(syncAccountProvider);
    void show([String? part]) => openSettings(context, part);
    return SideMenu(
      open: open,
      onClose: onClose,
      scene: PhoneScene(look: look),
      count: [
        if (titles != null) formatCountOf(titles, 'title'),
        if (isSignedIn(account)) formatSyncPhase(account?.status.phase),
      ].join('\n'),
      onSupport: () => openSupport(context),
      items: [
        (
          label: 'Import and export',
          icon: AppIcons.data,
          onPressed: () => show(dataPartLabel),
        ),
        (
          label: 'Google Drive',
          icon: AppIcons.sync,
          onPressed: () => show(syncPartLabel),
        ),
        (
          label: settingsDestination.label,
          icon: settingsDestination.icon,
          onPressed: show,
        ),
        (
          label: "About and what's new",
          icon: AppIcons.about,
          onPressed: () => show(aboutPartLabel),
        ),
      ],
    );
  }
}
