import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../design/timings.dart';
import '../net/log.dart';
import 'links.dart';
import 'providers.dart';
import 'toast_host.dart';
import 'toast_words.dart';

part 'support_actions.g.dart';

/// What the keys of the Support page do.
class SupportActions {
  SupportActions({
    required this.openBrowser,
    required this.say,
    this.openOverApp,
    this.shareText,
    this.now = DateTime.now,
  });

  final Future<void> Function(Uri url) openBrowser;

  /// Opens a page over Konsou; null where only the browser can.
  final Future<void> Function(Uri url)? openOverApp;

  /// The phone's own share panel; null where there is none.
  final Future<void> Function(String text)? shareText;
  final ToastSink say;
  final DateTime Function() now;

  // when each page or the share panel opened, null while it is opening
  final _opened = <Object, DateTime?>{};

  /// Opens Ko-fi, where the donation is made. False when it did not open.
  Future<bool> donate() => _open(Links.kofi, openOverApp ?? openBrowser);

  /// Opens Konsou's page on GitHub, where it can be given a star.
  Future<bool> star() => _open(Links.repository, openBrowser);

  /// Shares Konsou's page, or copies its link where nothing can share it.
  Future<void> share() async {
    if (shareText case final shareText?) {
      if (_isComing(shareLine)) return;
      try {
        _opened[shareLine] = null;
        await shareText(shareLine);
        _opened[shareLine] = now();
        return;
      } catch (error) {
        _opened.remove(shareLine);
        logWarning('support', 'nothing shared: ${error.runtimeType}');
      }
    }
    await Clipboard.setData(ClipboardData(text: '${Links.repository}'));
    say(ToastMessage.of(linkCopiedToast));
  }

  // pressed a moment ago, and not up yet
  bool _isComing(Object what) {
    if (!_opened.containsKey(what)) return false;
    final at = _opened[what];
    return at == null || now().difference(at) < Timings.openAgainGap;
  }

  Future<bool> _open(Uri page, Future<void> Function(Uri url) open) async {
    if (_isComing(page)) return true;
    try {
      _opened[page] = null;
      await open(page);
      _opened[page] = now();
      return true;
    } catch (error) {
      _opened.remove(page);
      logWarning('support', 'page not opened: ${error.runtimeType}');
      say(ToastMessage.of(formatPageNotOpened(page)));
      return false;
    }
  }
}

/// The [SupportActions] of this device.
// kept, since it knows what is on its way up
@Riverpod(keepAlive: true)
SupportActions supportActions(Ref ref) {
  final services = ref.watch(servicesProvider);
  return SupportActions(
    openBrowser: services.openBrowser,
    openOverApp: services.openOverApp,
    shareText: services.shareText,
    say: ref.watch(toastHostProvider.notifier).show,
  );
}
