import 'package:clock/clock.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/links.dart';
import '../../app/providers.dart';
import '../../app/sync_account.dart';
import '../../components/ago_refresh.dart';
import '../../components/app_button.dart';
import '../../components/check_row.dart';
import '../../components/confirm_sheet.dart';
import '../../components/fading_portal.dart';
import '../../library/count_format.dart';
import 'settings_row.dart';
import 'sync_words.dart';

/// Where sync stands, and the one key that helps.
class SyncRow extends ConsumerStatefulWidget {
  const SyncRow({super.key, this.phone = false});

  final bool phone;

  @override
  ConsumerState<SyncRow> createState() => _SyncRowState();
}

class _SyncRowState extends ConsumerState<SyncRow>
    with AgoRefresh, FadingPortalOwner {
  // the question as last asked, still shown while its sheet leaves
  ListsMet? _lists;
  var _takeDrives = false;

  @override
  void initState() {
    super.initState();
    // Settings was left while it was still asking
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted) _follow(ref.read(joinQuestionProvider));
    });
  }

  void _follow(ListsMet? lists) {
    if (lists == null) return closePortal();
    openPortal(() {
      _lists = lists;
      _takeDrives = false;
    });
  }

  void _answer(JoinAnswer answer) =>
      ref.read(joinQuestionProvider.notifier).answer(answer);

  Widget _question(ListsMet lists) =>
      lists.removed > 0 ? _removedQuestion(lists) : _listsQuestion(lists);

  Widget _removedQuestion(ListsMet lists) => ConfirmSheet(
    title: 'Bring back ${formatCountOf(lists.removed, 'title')}?',
    text: formatRemovedQuestion(lists.removed),
    action: 'Bring them back',
    onConfirm: () => _answer(JoinAnswer.bringBack),
    cancel: 'Leave them out',
    onCancel: () => _answer(JoinAnswer.leaveOut),
  );

  Widget _listsQuestion(ListsMet lists) => ConfirmSheet(
    title: 'You have two lists',
    text: formatJoinQuestion(lists, takeDrives: _takeDrives),
    choice: CheckRow(
      label: 'Use only the list from Google Drive',
      checked: _takeDrives,
      onPressed: () => setState(() => _takeDrives = !_takeDrives),
    ),
    action: _takeDrives ? 'Use that list' : 'Put them together',
    onConfirm: () =>
        _answer(_takeDrives ? JoinAnswer.takeDrives : JoinAnswer.together),
    onCancel: () => _answer(JoinAnswer.cancel),
  );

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
      SyncStatus(phase: SyncPhase.stopped, stopReason: StopReason.driveFull) =>
        ('Try now', actions.syncNow, true),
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
    ref.listen(joinQuestionProvider, (_, lists) => _follow(lists));
    final account = ref.watch(syncAccountProvider);
    final phase = account?.status.phase;
    final key = _key(account);
    return FadingPortal(
      controller: portal,
      visible: portalOpen,
      ownLayer: true,
      overlay: (_) => switch (_lists) {
        final lists? => _question(lists),
        null => const SizedBox.shrink(),
      },
      child: SettingsRow(
        text: describeSync(account, clock.now()),
        mark: isSignedIn(account) ? buildSyncLamp(phase) : null,
        keys: [?key],
        // a phone has no room for these beside what they say
        stacks: widget.phone && phase != SyncPhase.synced ? true : null,
      ),
    );
  }
}
