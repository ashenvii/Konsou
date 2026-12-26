import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter/widgets.dart';
import 'package:flutter_custom_tabs/flutter_custom_tabs.dart' as tabs;
import 'package:url_launcher/url_launcher.dart';

import '../design/tokens.dart';
import '../net/log.dart';

/// Opens [url] in the user's browser, and throws when it does not open.
Future<void> openBrowser(Uri url) async {
  if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
    throw PlatformException(code: 'browser', message: 'It did not open.');
  }
}

/// Opens [url] as a page of the phone's browser that lies in Konsou's own
/// window, so [closeSignInTab] can close it again.
Future<void> openSignInTab(Uri url) async {
  try {
    await tabs.launchUrl(
      url,
      customTabsOptions: tabs.CustomTabsOptions(
        colorSchemes: _sheetColors,
        showTitle: true,
        browser: _sheetBrowser,
      ),
    );
  } on Exception {
    await openBrowser(url);
  }
}

/// Closes the page [openSignInTab] opened, and is done once Konsou is in
/// front. Where the browser cannot be closed from here, that is when the user
/// comes back.
Future<void> closeSignInTab() async {
  try {
    await tabs.closeCustomTabs();
  } on Exception catch (error) {
    log('sync', 'google page not closed: ${error.runtimeType}');
  }
  await holdUntilInFront();
}

/// Done at once with Konsou in front, else when it comes back there.
Future<void> holdUntilInFront() {
  final state = WidgetsBinding.instance.lifecycleState;
  if (state == null || state == AppLifecycleState.resumed) {
    return Future.value();
  }
  final back = Completer<void>();
  final listener = AppLifecycleListener(onResume: back.complete);
  return back.future.whenComplete(listener.dispose);
}

final _sheetColors = tabs.CustomTabsColorSchemes.defaults(
  colorScheme: tabs.CustomTabsColorScheme.dark,
  toolbarColor: Tokens.panelFill,
);
const _sheetBrowser = tabs.CustomTabsBrowserConfiguration(
  prefersDefaultBrowser: true,
);

// how much of the screen the browser's sheet takes at first. A finger pulls
// it up to all of it
const _sheetShare = 0.72;

/// Opens [url] in the phone's own browser as a sheet up from the bottom, over
/// Konsou. A browser that has no such sheet opens it its own way.
Future<void> openBrowserSheet(Uri url) async {
  final view = PlatformDispatcher.instance.implicitView;
  final height = view == null
      ? null
      : view.physicalSize.height / view.devicePixelRatio * _sheetShare;
  try {
    await tabs.launchUrl(
      url,
      customTabsOptions: tabs.CustomTabsOptions.partial(
        configuration: tabs.PartialCustomTabsConfiguration.bottomSheet(
          initialHeight: height,
          cornerRadius: Tokens.wellRadius.toInt(),
        ),
        colorSchemes: _sheetColors,
        browser: _sheetBrowser,
      ),
    );
  } on Exception {
    await openBrowser(url);
  }
}
