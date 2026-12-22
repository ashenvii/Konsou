import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/links.dart';
import '../../app/providers.dart';
import '../../app/sync_account.dart';
import '../../components/app_button.dart';
import '../../design/timings.dart';
import 'settings_row.dart';
import 'sync_words.dart';

/// Where sync stands, and the one key that helps.
class SyncRow extends ConsumerStatefulWidget {
  const SyncRow({super.key, this.phone = false});

  final bool phone;

  @override
  ConsumerState<SyncRow> createState() => _SyncRowState();
}

class _SyncRowState extends ConsumerState<SyncRow> {
  // "2 minutes ago" moves on while the page stays open
  late final Timer _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(Timings.agoRefresh, (_) => setState(() {}));
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  Widget? _key(SyncAccountState? account) {
    if (account == null) return null;
    final actions = ref.read(syncAccountProvider.notifier);
    final (label, onPressed, primary) = switch (account.status) {
      SyncStatus(phase: SyncPhase.off) => (
        'Sign in with Google',
        actions.signIn,
        true,
      ),
      SyncStatus(
        phase: SyncPhase.stopped,
        stopReason: StopReason.updateKonsou,
      ) =>
        (
          'Get the update',
          () => ref.read(openLinkProvider)(Links.releases),
          true,
        ),
      SyncStatus(phase: SyncPhase.stopped) => (
        'Sign in again',
        actions.signIn,
        true,
      ),
      SyncStatus(phase: SyncPhase.waiting) => (
        'Try now',
        actions.syncNow,
        false,
      ),
      SyncStatus(phase: SyncPhase.syncing) => ('Sync now', null, false),
      SyncStatus(phase: SyncPhase.synced) => (
        'Sync now',
        actions.syncNow,
        false,
      ),
    };
    return AppButton(
      label: label,
      kind: primary ? ButtonKind.primary : ButtonKind.secondary,
      onPressed: onPressed,
    );
  }

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(syncAccountProvider);
    final phase = account?.status.phase;
    final key = _key(account);
    return SettingsRow(
      text: describeSync(account, clock.now()),
      lead: isSignedIn(account) ? buildSyncLamp(phase) : null,
      keys: [?key],
      // a phone has no room for these beside what they say
      stacks: widget.phone && phase != SyncPhase.synced ? true : null,
    );
  }
}
