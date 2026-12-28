import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../components/app_button.dart';
import '../components/search_side.dart';
import '../components/touch_target.dart';
import '../gallery/gallery_screen.dart';
import '../library/library_row.dart';
import '../screens/detail/detail_screen.dart';
import '../screens/discover/discover_screen.dart';
import '../screens/library/library_screen.dart';
import '../screens/settings/settings_parts.dart'
    show dataPartLabel, syncPartLabel;
import '../screens/settings/settings_screen.dart';
import '../screens/support/support_page.dart';
import '../screens/support/support_panel.dart';
import '../screens/watching/watching_screen.dart';
import '../shell/app_rail.dart';
import '../shell/app_shell.dart';
import '../shell/support_scene.dart';
import 'goodbye_place.dart';
import 'library_providers.dart';
import 'open_settings.dart';
import 'open_support.dart';
import 'panel_page.dart';
import 'phone_frame.dart';
import 'quick_search_bar.dart';
import 'quick_search_layer.dart';
import 'quick_search_providers.dart';
import 'quiet_page.dart';
import 'scene_look.dart';
import 'shortcuts.dart';
import 'system_back.dart';
import 'title_page.dart';
import 'toast_layer.dart';

/// Route of the component gallery.
const _galleryPath = '/gallery';

/// Route of a title's page by MAL id, with the entry to show if given.
String buildTitlePath(int malId, {String? entryId}) => Uri(
  path: '/title/$malId',
  queryParameters: entryId == null ? null : {'entry': entryId},
).toString();

/// Route of an entry's own page, for an entry with no MAL page.
String buildEntryPath(String entryId) => '/entry/$entryId';

/// A title's page when it has a MAL page, else the entry's own page.
String _detailPath({int? malId, String? entryId}) => switch (malId) {
  final malId? => buildTitlePath(malId, entryId: entryId),
  null => buildEntryPath(entryId!),
};

/// The page route for a Library row.
String buildDetailPath(LibraryRow row) =>
    _detailPath(malId: row.malId, entryId: row.entryId);

DetailScreen _detailScreen(BuildContext context, GoRouterState state) {
  void back() => goBack(context);
  void openTitle(int malId, {String? entryId}) =>
      context.push(buildTitlePath(malId, entryId: entryId));
  // the picker takes this page's place, so Back does not return to a title
  // the entry no longer belongs to
  void showPicker(String entryId) =>
      context.pushReplacement(buildEntryPath(entryId));
  final entryId = state.pathParameters['entryId'];
  return entryId != null
      ? DetailScreen.entry(
          entryId,
          onBack: back,
          onOpenTitle: openTitle,
          onShowPicker: showPicker,
        )
      : DetailScreen.title(
          int.parse(state.pathParameters['malId']!),
          entryId: state.uri.queryParameters['entry'],
          onBack: back,
          onOpenTitle: openTitle,
          onShowPicker: showPicker,
        );
}

/// The app's routes: the shell and its pages, title pages and the gallery.
GoRouter buildRouter({
  Future<void> Function()? beforeClose,
  VoidCallback? onFocus,
  Widget? wordmark,
  Widget? cloud,
  Widget? scene,
}) {
  Widget framed(String location, Widget page, {String? part}) => PhoneFrame(
    location: location,
    settingsPart: part,
    wordmark: wordmark,
    cloud: cloud,
    child: page,
  );
  return GoRouter(
    initialLocation: libraryPath,
    routes: [
      ShellRoute(
        builder: (context, state, child) => AppShortcuts(
          libraryOpen: state.matchedLocation == libraryPath,
          settingsOpen: state.matchedLocation == settingsPath,
          // pushed over a page, which the state here still names
          supportOpen: GoRouter.of(context).state.uri.path == supportPath,
          child: _backed(
            AppShell(
              // a removal still waiting on its toast is finished before the
              // last sync
              beforeClose: () async {
                try {
                  final actions = ProviderScope.containerOf(
                    context,
                    listen: false,
                  ).read(entryActionsProvider);
                  await actions.finishEdits();
                  await actions.finishRemovals();
                } finally {
                  // the last sync runs whatever happened above
                  await beforeClose?.call();
                }
              },
              onFocus: onFocus,
              openSupport: () => openSupport(context),
              wordmark: wordmark,
              cloud: cloud,
              scene: scene,
              search: const QuickSearchBar(),
              rail: AppRail(
                location: state.matchedLocation,
                onSelect: (path) => context.go(path),
              ),
              overlay: (inset) => Stack(
                children: [
                  QuickSearchLayer(
                    onOpen: (row) => context.push(
                      _detailPath(malId: row.malId, entryId: row.entryId),
                    ),
                    onMore: (words) => _searchAll(context, words),
                  ),
                  const Positioned.fill(child: GoodbyePlace()),
                  _ToastPlace(
                    leftInset: inset,
                    onDiscover: state.matchedLocation == discoverPath,
                  ),
                ],
              ),
              child: child,
            ),
          ),
        ),
        routes: [
          for (final destination in [
            ...railDestinations,
            ...hiddenDestinations,
            settingsDestination,
          ])
            GoRoute(
              path: destination.path,
              pageBuilder: (context, state) => QuietPage(
                // on a phone a part lies over the front of Settings
                key: TouchTarget.active && destination.path == settingsPath
                    ? state.pageKey
                    : null,
                child: framed(
                  destination.path,
                  part: _readPart(state),
                  switch (destination.path) {
                    libraryPath => LibraryScreen(
                      onOpen: (row) => context.push(buildDetailPath(row)),
                      onImport: () => openSettings(context, dataPartLabel),
                      onSignIn: () => openSettings(context, syncPartLabel),
                      onSearch: (words) => _searchAll(context, words),
                    ),
                    watchingPath => WatchingScreen(
                      onOpen: (row) => context.push(buildDetailPath(row)),
                      onDiscover: () => context.go(discoverPath),
                    ),
                    discoverPath => DiscoverScreen(
                      onOpen: (row) => context.push(
                        _detailPath(malId: row.malId, entryId: row.entryId),
                      ),
                    ),
                    settingsPath => SettingsScreen(
                      startAt: _readPart(state),
                      foot: kDebugMode ? const _OpenGallery() : null,
                    ),
                    _ => TitlePage(destination.label),
                  },
                ),
              ),
            ),
          for (final path in ['/title/:malId', '/entry/:entryId'])
            GoRoute(
              path: path,
              pageBuilder: (context, state) => QuietPage(
                // a page pushed over another of its kind is a new page
                key: state.pageKey,
                fades: true,
                child: framed(
                  state.matchedLocation,
                  _detailScreen(context, state),
                ),
              ),
            ),
          GoRoute(
            path: supportPath,
            pageBuilder: (context, state) => TouchTarget.active
                ? PanelPage(key: state.pageKey, child: const _Support())
                : QuietPage(
                    key: state.pageKey,
                    fades: true,
                    child: const _Support(),
                  ),
          ),
          if (kDebugMode)
            GoRoute(
              path: _galleryPath,
              pageBuilder: (context, state) =>
                  QuietPage(child: framed(_galleryPath, const GalleryScreen())),
            ),
        ],
      ),
    ],
  );
}

// the part of Settings asked for
String? _readPart(GoRouterState state) => state.uri.queryParameters['part'];

// a phone has its Back key; on the PC Back is one of the shortcuts
Widget _backed(Widget shell) =>
    TouchTarget.active ? SystemBack(child: shell) : shell;

// the toasts clear of the rail, or of a phone's frame round the page on top
class _ToastPlace extends ConsumerWidget {
  const _ToastPlace({required this.leftInset, required this.onDiscover});

  final double leftInset;

  /// The one page with the search key, on a phone.
  final bool onDiscover;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!TouchTarget.active) {
      return ToastLayer(room: EdgeInsets.only(left: leftInset));
    }
    final side = ref.watch(searchSideChoiceProvider).value ?? SearchSide.right;
    final key = onDiscover ? side : null;
    return ToastLayer(
      room: PhoneFrame.getToastRoom(context, key: key),
      wideRoom: PhoneFrame.getToastRoom(context, key: key, wide: true),
    );
  }
}

// Support as this device shows it, on its picture
class _Support extends ConsumerWidget {
  const _Support();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final season = ref.watch(sceneSeasonProvider);
    if (!TouchTarget.active) {
      return SupportPage(
        picture: SupportScene(shape: SupportSceneShape.wide, season: season),
      );
    }
    final up = SupportPanel.isUp(context);
    return SupportPanel(
      up: up,
      picture: SupportScene(
        shape: up ? SupportSceneShape.up : SupportSceneShape.side,
        season: season,
      ),
    );
  }
}

// all anime for [words]: on a phone the search itself, on the PC Discover's
void _searchAll(BuildContext context, String words) {
  final container = ProviderScope.containerOf(context, listen: false);
  if (TouchTarget.active) {
    unawaited(container.read(quickSearchProvider.notifier).openWith(words));
    return;
  }
  container.read(discoverSearchProvider.notifier).take(words);
  context.go(discoverPath);
}

class _OpenGallery extends StatelessWidget {
  const _OpenGallery();

  @override
  Widget build(BuildContext context) => AppButton(
    label: 'Open gallery',
    onPressed: () => context.go(_galleryPath),
  );
}
