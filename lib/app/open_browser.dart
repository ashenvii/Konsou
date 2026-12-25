import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_custom_tabs/flutter_custom_tabs.dart' as tabs;
import 'package:url_launcher/url_launcher.dart';

import '../design/tokens.dart';

/// Opens [url] in the user's browser, and throws when it does not open.
Future<void> openBrowser(Uri url) async {
  if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
    throw PlatformException(code: 'browser', message: 'It did not open.');
  }
}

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
        colorSchemes: tabs.CustomTabsColorSchemes.defaults(
          colorScheme: tabs.CustomTabsColorScheme.dark,
          toolbarColor: Tokens.panelFill,
        ),
        browser: const tabs.CustomTabsBrowserConfiguration(
          prefersDefaultBrowser: true,
        ),
      ),
    );
  } on Exception {
    await openBrowser(url);
  }
}
