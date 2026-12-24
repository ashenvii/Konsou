import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:window_manager/window_manager.dart';

import '../net/log.dart';
import '../screens/settings/settings_parts.dart' show aboutPartLabel;
import '../update/app_updater.dart';
import 'providers.dart';
import 'toast_host.dart';
import 'toast_words.dart';

export '../update/app_updater.dart' show UpdatePhase, UpdateStatus;

part 'update_providers.g.dart';

/// Where updates stand, null when this Konsou does not update itself. Says
/// once when a version is ready.
@Riverpod(keepAlive: true)
class AppUpdate extends _$AppUpdate {
  String? _told;

  @override
  UpdateStatus? build() {
    final updater = ref.watch(servicesProvider).updater;
    if (updater == null) return null;
    final listener = updater.statuses.listen((status) {
      state = status;
      _tellReady(status);
    });
    ref.onDispose(listener.cancel);
    return updater.status;
  }

  void _tellReady(UpdateStatus status) {
    final version = status.version;
    if (status.phase != UpdatePhase.ready || version == null) return;
    if (_told == version) return;
    _told = version;
    ref
        .read(toastHostProvider.notifier)
        .show(
          ToastMessage.of(
            formatUpdateReady(version),
            settingsPart: aboutPartLabel,
          ),
        );
  }

  /// Checks now and then every day.
  void start() => ref.read(servicesProvider).updater?.start();

  Future<void> check() async => ref.read(servicesProvider).updater?.check();

  /// Closes Konsou the usual way, which saves and syncs, puts the update in
  /// and opens it again.
  Future<void> restart() async {
    final services = ref.read(servicesProvider);
    final updater = services.updater;
    if (updater == null) return;
    try {
      // what would stop the update has to show before the window is gone
      await services.saveUpdateCopy();
    } catch (error) {
      logWarning('update', 'cannot restart: ${error.runtimeType}');
      ref
          .read(toastHostProvider.notifier)
          .show(ToastMessage.of(cannotRestartToast));
      return;
    }
    if (!await updater.prepareRestart()) return;
    await ref.read(closeWindowProvider)();
  }
}

/// Closes the window as its close button does.
@riverpod
Future<void> Function() closeWindow(Ref ref) => windowManager.close;
