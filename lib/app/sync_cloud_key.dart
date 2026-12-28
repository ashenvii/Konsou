import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../components/ago_refresh.dart';
import '../components/touch_target.dart';
import '../screens/settings/settings_parts.dart' show syncPartLabel;
import '../screens/settings/sync_words.dart';
import '../shell/sync_cloud.dart';
import 'open_settings.dart';
import 'settings_providers.dart';
import 'sync_account.dart';

/// Syncs now and says how it went. Where a sync alone does not help, with no
/// account or once it has stopped, it opens Settings at Sync instead.
void startSync(BuildContext context, WidgetRef ref) {
  final cue = ref.read(syncCloudStateProvider);
  // the first run has yet to look for a sign-in
  if (cue == null) return;
  if (cue != SyncCue.off && cue != SyncCue.stopped) {
    unawaited(ref.read(syncAccountProvider.notifier).syncNow());
    return;
  }
  openSettings(context, syncPartLabel);
  // for a page already open further down
  ref.read(settingsSyncRequestProvider.notifier).open();
}

/// The sync cloud in the title bar, fed by the real sync. A press syncs now,
/// or opens Settings at Sync when that is where the trouble is. Its place
/// stays empty until the state is known.
class SyncCloudKey extends ConsumerStatefulWidget {
  const SyncCloudKey({super.key});

  @override
  ConsumerState<SyncCloudKey> createState() => _SyncCloudKeyState();
}

class _SyncCloudKeyState extends ConsumerState<SyncCloudKey> with AgoRefresh {
  @override
  Widget build(BuildContext context) {
    final cue = ref.watch(syncCloudStateProvider);
    final status = ref.watch(syncAccountProvider)?.status;
    if (cue == null) return const SizedBox.shrink();
    return SyncCloud(
      cue: cue,
      label: formatSyncTip(cue, status, clock.now()),
      keys: TouchTarget.active ? null : 'F5',
      onPressed: () => startSync(context, ref),
    );
  }
}
