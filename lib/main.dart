import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:window_manager/window_manager.dart';

import 'app/add_old_list.dart';
import 'app/appearance_choice.dart';
import 'app/build_updater.dart';
import 'app/daily_copy.dart';
import 'app/keys.dart';
import 'app/library_providers.dart';
import 'app/load_wordmark.dart';
import 'app/open_browser.dart';
import 'app/providers.dart';
import 'app/quick_search_providers.dart';
import 'app/routes.dart';
import 'app/secure_token_store.dart';
import 'app/scene_look.dart';
import 'app/services.dart';
import 'app/share_text.dart';
import 'app/sync_cloud_key.dart';
import 'app/system_back.dart';
import 'app/system_file_windows.dart';
import 'app/toast_host.dart';
import 'app/toast_words.dart';
import 'app/uncaught_errors.dart';
import 'app/update_providers.dart';
import 'app/window_log.dart';
import 'components/app_scroll_behavior.dart';
import 'components/touch_target.dart';
import 'data/damaged_record.dart';
import 'data/databases.dart';
import 'design/timings.dart';
import 'design/tokens.dart';
import 'net/log.dart';
import 'net/log_header.dart';
import 'shell/maximize_button_link.dart';
import 'shell/native_window.dart';
import 'shell/shell_scene.dart';
import 'shell/window_config.dart';
import 'shell/window_memory.dart';

/// Opens the window, log and databases, starts the services, runs the app.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // before anything is drawn, so the wrong colors never show
  final appearance = await readAppearance();
  Tokens.palette = appearance.paletteAt(
    DateTime.now(),
    deviceIsLight: AppearanceChoice.deviceIsLight,
  );
  if (Platform.isWindows) await _setUpWindow();
  if (Platform.isAndroid) {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }
  final folder = await getApplicationSupportDirectory();
  final package = await PackageInfo.fromPlatform();
  await openLog(
    folder,
    header: logHeader(
      version: '${package.version}+${package.buildNumber}',
      system: Platform.operatingSystemVersion,
      start: DateTime.now(),
    ),
  );
  logUncaughtErrors();
  WindowLog().start();
  log('app', 'start');
  final repair = restoreDamagedRecord(folder, DateTime.now());
  if (repair != null) {
    log(
      'data',
      'konsou.db was damaged and set aside, '
          '${repair.savedAt == null ? 'no copy read' : 'a copy put back'}',
    );
  }
  final databases = await openDatabases(folder);
  if (databases.detailsRebuilt) {
    log('data', 'details.db failed its check and was rebuilt');
  }
  final tab = await readLibraryTab();
  final brought = await addOldList(databases, findOldList());
  final client = http.Client();
  final services = Services(
    databases: databases,
    coversFolder: Directory('${folder.path}${Platform.pathSeparator}covers'),
    keys: const Keys.fromBuild(),
    client: client,
    tokenStore: SecureTokenStore(),
    openBrowser: openBrowser,
    openSignIn: Platform.isAndroid ? openSignInTab : null,
    closeSignInTab: Platform.isAndroid ? closeSignInTab : null,
    openOverApp: Platform.isAndroid ? openBrowserSheet : null,
    shareText: Platform.isAndroid ? shareText : null,
    fileWindows: buildFileWindows(),
    updater: buildUpdater(client, folder, package.version),
  );
  final container = ProviderContainer(
    overrides: [
      servicesProvider.overrideWithValue(services),
      savedAppearanceProvider.overrideWithValue(appearance),
      savedLibraryTabProvider.overrideWithValue(tab),
    ],
  );
  container.read(appearanceChoiceProvider.notifier).refresh();
  // from the first sync on, before any list is drawn
  container.listen(unseenNewsProvider, (_, _) {});
  // asked for now, so the first names do not wait for it
  container.listen(hiddenTitlesProvider, (_, _) {});
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: KonsouApp(
        router: buildRouter(
          beforeClose: services.stop,
          onFocus: services.comeBack,
          // built anew with a phone's page, so it starts at what loads now
          wordmark: Builder(
            builder: (_) => LoadWordmark(
              progress: services.progress,
              updates: services.loadProgress,
            ),
          ),
          cloud: const SyncCloudKey(),
          scene: Consumer(
            builder: (context, ref, _) =>
                ShellScene(look: ref.watch(sceneLookProvider)),
          ),
        ),
      ),
    ),
  );
  // started ahead of sync, and nothing waits for it
  unawaited(startDailyCopy(folder, DateTime.now()));
  services.start();
  container.read(appUpdateProvider.notifier).start();
  final toasts = container.read(toastHostProvider.notifier);
  if (brought != null) toasts.show(ToastMessage.of(brought));
  if (repair != null) {
    toasts.show(
      ToastMessage.of(formatRecordRepaired(repair.savedAt, DateTime.now())),
    );
  }
  Timer(
    Timings.quickWarmDelay,
    () => container.read(quickSearchProvider.notifier).warm(),
  );
}

Future<void> _setUpWindow() async {
  await windowManager.ensureInitialized();
  final saved = await WindowMemory.load();
  final options = WindowOptions(
    size: saved?.size ?? WindowConfig.startSize,
    center: saved == null,
    minimumSize: WindowConfig.minSize,
    titleBarStyle: TitleBarStyle.hidden,
    backgroundColor: Tokens.ground,
    title: WindowConfig.title,
  );
  await windowManager.waitUntilReadyToShow(options);
  // every way of closing goes through the shell, which saves and syncs first
  await windowManager.setPreventClose(true);
  await linkMaximizeButton();
  // a first start is centred, which can be too tall for a small screen, so it
  // goes through the same fit
  final place = saved ?? readWindowPlacement();
  if (place == null) return;
  // The window is still hidden. Give it its place now and let the runner show
  // it on the first drawn frame, so nothing flashes and Windows keeps it on a
  // connected screen.
  final placed = restoreWindowPlacement(
    place,
    scale: windowManager.getDevicePixelRatio(),
  );
  if (!placed) {
    await windowManager.setPosition(place.position);
    if (place.maximized) await windowManager.maximize();
  }
}

/// The app root: the router with the app's look.
class KonsouApp extends StatelessWidget {
  const KonsouApp({super.key, required this.router});

  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    return WidgetsApp.router(
      color: Tokens.ground,
      title: WindowConfig.title,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
      onNavigationNotification: TouchTarget.active ? holdSystemBack : null,
      // one scroll behavior for every page, so there is one scrollbar
      builder: (context, child) => ScrollConfiguration(
        behavior: const AppScrollBehavior(),
        child: DefaultTextStyle(
          style: TextStyle(
            fontFamily: Tokens.sans,
            fontSize: Tokens.text2,
            color: Tokens.ink,
          ),
          // tells a field that the page scrolls, so its tools leave meanwhile
          child: ScrollNotificationObserver(child: child!),
        ),
      ),
    );
  }
}
