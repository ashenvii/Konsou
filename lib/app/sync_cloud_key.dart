import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../components/ago_refresh.dart';
import '../screens/settings/settings_parts.dart' show syncPartLabel;
import '../screens/settings/sync_words.dart';
import '../shell/sync_cloud.dart';
import 'open_settings.dart';
import 'settings_providers.dart';
import 'sync_account.dart';

/// The sync cloud in the title bar, fed by the real sync. A press opens
/// Settings at Sync. Its place stays empty until the state is known.
class SyncCloudKey extends ConsumerStatefulWidget {
  const SyncCloudKey({super.key});

  @override
  ConsumerState<SyncCloudKey> createState() => _SyncCloudKeyState();
}

class _SyncCloudKeyState extends ConsumerState<SyncCloudKey> with AgoRefresh {
  void _openSync() {
    openSettings(context, syncPartLabel);
    // for a page already open further down
    ref.read(settingsSyncRequestProvider.notifier).open();
  }

  @override
  Widget build(BuildContext context) {
    final cue = ref.watch(syncCloudStateProvider);
    final status = ref.watch(syncAccountProvider)?.status;
    if (cue == null) return const SizedBox.shrink();
    return SyncCloud(
      cue: cue,
      label: formatSyncCue(cue, status, clock.now()),
      onPressed: _openSync,
    );
  }
}
