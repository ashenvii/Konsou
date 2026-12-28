import 'dart:math' show max;

import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../components/ago_refresh.dart';
import '../components/page_title.dart';
import '../components/phone_window.dart';
import '../components/search_side.dart';
import '../components/touch_target.dart';
import '../design/tokens.dart';
import '../icons/app_icons.dart';
import '../library/when_format.dart';
import '../screens/settings/settings_parts.dart';
import '../screens/settings/sync_words.dart';
import '../shell/app_rail.dart';
import '../shell/floating_search.dart';
import '../shell/phone_opened_page.dart';
import '../shell/phone_page.dart';
import '../shell/side_menu.dart';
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
/// frame is the shell's. The pages of the bar have the whole frame, with the
/// search key on Discover alone. Settings and each of its parts have a heading
/// with a key back, and a title's page has its own.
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

  static bool _isInBar(String location) => [
    ...railDestinations,
    ...hiddenDestinations,
  ].any((page) => page.path == location);

  /// The room a toast keeps at each side of the screen, so a page pushed over
  /// another never moves it: over an upright phone's bar or beside its rail,
  /// always over the keyboard, and on Discover beside the search key on
  /// [key]'s side. A [wide] one stands over the key of an upright phone, for
  /// the room its stars need.
  static EdgeInsets getToastRoom(
    BuildContext context, {
    required SearchSide? key,
    bool wide = false,
  }) {
    final upright = isUpright(context);
    final over = upright && wide && key != null;
    const beside = Tokens.space4 + Tokens.searchKeySize;
    final room =
        MediaQuery.paddingOf(context) +
        EdgeInsets.only(
          left:
              (upright ? 0 : Tokens.phoneRailWidth) +
              (!over && key == SearchSide.left ? beside : 0),
          right: !over && key == SearchSide.right ? beside : 0,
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
    if (!_isInBar(location)) {
      return PhoneOpenedPage(
        title: location == settingsPath ? _SettingsTitle(settingsPart) : null,
        onBack: () => goBack(context),
        child: child,
      );
    }
    final look = ref.watch(sceneLookProvider);
    return PhonePage(
      location: location,
      onSelect: (path) => context.go(path),
      look: look,
      wordmark: wordmark,
      cloud: cloud,
      menu: ({required open, required close}) =>
          _Menu(open: open, onClose: close),
      child: location == discoverPath ? _DiscoverSearchKey(child) : child,
    );
  }
}

// the search over the list and all anime, from the page for finding anime
class _DiscoverSearchKey extends ConsumerWidget {
  const _DiscoverSearchKey(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) => FloatingSearch(
    onPressed: ref.read(quickSearchProvider.notifier).open,
    side: ref.watch(searchSideChoiceProvider).value ?? SearchSide.right,
    child: child,
  );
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
class _Menu extends ConsumerStatefulWidget {
  const _Menu({required this.open, required this.onClose});

  final bool open;
  final VoidCallback onClose;

  @override
  ConsumerState<_Menu> createState() => _MenuState();
}

class _MenuState extends ConsumerState<_Menu> with AgoRefresh {
  @override
  Widget build(BuildContext context) {
    final version = ref.watch(appVersionProvider).value;
    void show([String? part]) => openSettings(context, part);
    return SideMenu(
      open: widget.open,
      onClose: widget.onClose,
      onSupport: () => openSupport(context),
      groups: [
        (
          name: 'Your list',
          count: ref.watch(titleCountProvider).value,
          items: [
            (
              label: 'Google Drive',
              line: _describeSync(ref.watch(syncAccountProvider)),
              icon: AppIcons.sync,
              onPressed: () => show(syncPartLabel),
            ),
            (
              label: 'Import and export',
              line: null,
              icon: AppIcons.data,
              onPressed: () => show(dataPartLabel),
            ),
          ],
        ),
        (
          name: 'The app',
          count: null,
          items: [
            (
              label: settingsDestination.label,
              line: null,
              icon: settingsDestination.icon,
              onPressed: show,
            ),
            (
              label: "About and what's new",
              line: version == null ? null : 'Version $version',
              icon: AppIcons.about,
              onPressed: () => show(aboutPartLabel),
            ),
          ],
        ),
      ],
    );
  }

  // how sync stands, and since when while it is in step
  static String _describeSync(SyncAccountState? account) =>
      switch (account?.status) {
        SyncStatus(phase: SyncPhase.synced, lastSyncedAt: final at?) =>
          'Synced ${formatWhen(at, clock.now())}',
        final status => formatSyncPhase(status?.phase),
      };
}
