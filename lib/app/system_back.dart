import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../components/back_guard.dart';
import '../shell/app_rail.dart' show libraryPath;
import 'library_providers.dart';
import 'providers.dart';
import 'shortcuts.dart';

/// Has Android send every Back to the app, which knows better than the page
/// stack what is open: left to itself Flutter gives Back away on the first
/// page, and a menu open there would close the app.
bool holdSystemBack([NavigationNotification? _]) {
  SystemNavigator.setFrameworkHandlesBack(true);
  return true;
}

/// Android's Back: what is open over the page closes first, then the
/// Library's filters and its search, then the page before. On the Library
/// with nothing open it leaves the app.
class SystemBack extends ConsumerStatefulWidget {
  const SystemBack({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<SystemBack> createState() => _SystemBackState();
}

class _SystemBackState extends ConsumerState<SystemBack> {
  // the engine is not listening until the app is up. Out of sight Android may
  // end the app without a word, so what still waits is saved then
  late final _life = AppLifecycleListener(onResume: _resume, onHide: _finish);

  void _resume() {
    holdSystemBack();
    ref.read(servicesProvider).comeBack();
  }

  Future<void> _finish() async {
    final services = ref.read(servicesProvider);
    final actions = ref.read(entryActionsProvider);
    final covers = ref.read(coverStoreProvider);
    await actions.finishEdits();
    await actions.finishRemovals();
    unawaited(services.syncBeforeLeaving());
    await covers?.saveShown();
  }

  @override
  void initState() {
    super.initState();
    _life;
    holdSystemBack();
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  Future<bool> _back() async {
    if (BackGuard.takeBack()) return true;
    final router = GoRouter.of(context);
    if (router.canPop() || router.state.uri.path != libraryPath) {
      goBack(context);
      return true;
    }
    if (ref.read(libraryFilterOpenProvider)) {
      ref.read(libraryFilterOpenProvider.notifier).close();
      return true;
    }
    if (ref.read(libraryFindChoiceProvider) != null) {
      ref.read(libraryFindChoiceProvider.notifier).close();
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) =>
      BackButtonListener(onBackButtonPressed: _back, child: widget.child);
}
