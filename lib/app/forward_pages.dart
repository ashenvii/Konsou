import 'package:go_router/go_router.dart';

import '../shell/app_rail.dart' show libraryPath;

/// The pages Back has just left, so Forward can open them again. Going
/// anywhere else forgets them, as a browser does.
class ForwardPages {
  ForwardPages._(this._router) {
    _router.routerDelegate.addListener(_follow);
  }

  /// The one of [router].
  factory ForwardPages.of(GoRouter router) =>
      _all[router] ??= ForwardPages._(router);

  static final _all = Expando<ForwardPages>();

  final GoRouter _router;
  final _pages = <({String location, bool pushed})>[];

  // the place Back or Forward went to, null while it is on its way there
  String? _at;

  String get _place {
    final shown = _router.routerDelegate.currentConfiguration;
    return '${shown.matches.length} ${shown.isEmpty ? '' : _location}';
  }

  String get _location => _router.state.uri.toString();

  void _follow() {
    if (_pages.isEmpty) return;
    final place = _place;
    _at ??= place;
    if (_at != place) _pages.clear();
  }

  /// Back by the router; with nothing behind, the Library.
  void back() {
    final location = _location;
    final pushed = _router.canPop();
    if (!pushed && location == libraryPath) return;
    _pages.add((location: location, pushed: pushed));
    _at = null;
    pushed ? _router.pop() : _router.go(libraryPath);
  }

  /// Opens the page Back left last, if any.
  void forward() {
    if (_pages.isEmpty) return;
    final page = _pages.removeLast();
    _at = null;
    page.pushed ? _router.push(page.location) : _router.go(page.location);
  }
}
