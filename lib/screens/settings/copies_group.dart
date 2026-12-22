import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/list_files.dart';
import '../../app/settings_providers.dart';
import '../../app/sync_account.dart';
import '../../components/app_button.dart';
import '../../components/confirm_sheet.dart';
import '../../components/fading_portal.dart';
import '../../library/count_format.dart';
import 'copy_line.dart';
import 'settings_box.dart';
import 'settings_group.dart';
import 'settings_row.dart';

/// The daily copies: the newest one's day, and the list to go back to one,
/// asked about first.
class CopiesGroup extends ConsumerStatefulWidget {
  const CopiesGroup({super.key, this.phone = false});

  final bool phone;

  @override
  ConsumerState<CopiesGroup> createState() => _CopiesGroupState();
}

class _CopiesGroupState extends ConsumerState<CopiesGroup>
    with FadingPortalOwner {
  var _open = false;
  LocalCopy? _asked;

  void _ask(LocalCopy copy) {
    setState(() => _asked = copy);
    openPortal();
  }

  void _goBack() {
    closePortal();
    setState(() => _open = false);
    if (_asked case final copy?) {
      ref.read(listFilesProvider.notifier).goBackTo(copy);
    }
  }

  Widget _question(LocalCopy copy) {
    final now = clock.now();
    final syncs = switch (ref.read(syncAccountProvider)?.status.phase) {
      null || SyncPhase.off => '',
      _ => ' Your other devices follow at the next sync.',
    };
    return ConfirmSheet(
      title: 'Go back to ${formatCopyTime(copy, now, inSentence: true)}?',
      text:
          'Your library becomes what it was then, '
          '${formatCountOf(copy.titles, 'title')}. Konsou first makes a copy '
          'of how it is now, so you can come back.$syncs',
      action: 'Go back to this copy',
      onConfirm: _goBack,
      onCancel: closePortal,
    );
  }

  @override
  Widget build(BuildContext context) {
    final copies = ref.watch(localCopiesProvider);
    final job = ref.watch(listFilesProvider.select((state) => state.job));
    final list = copies.value ?? const [];
    final now = clock.now();
    final group = SettingsGroup(
      note:
          'One for each day you use Konsou, the last 7 kept. Konsou also makes '
          'one before a large change, the last 3 kept.',
      rows: [
        SettingsRow(
          name: 'Daily copies',
          value: job == ListJob.restoring
              ? 'Going back'
              : list.isEmpty
              ? (copies.isLoading ? null : 'None yet')
              : formatCopyTime(list.first, now),
          keys: [
            if (list.isNotEmpty)
              AppButton(
                label: _open ? 'Hide' : 'Show',
                kind: ButtonKind.secondary,
                onPressed: () => setState(() => _open = !_open),
              ),
          ],
          below: _open && list.isNotEmpty
              ? SettingsBox(
                  children: [
                    for (final copy in list)
                      CopyLine(
                        copy: copy,
                        now: now,
                        phone: widget.phone,
                        onGoBack: job == null ? () => _ask(copy) : null,
                      ),
                  ],
                )
              : null,
        ),
      ],
    );
    return FadingPortal(
      controller: portal,
      visible: portalOpen,
      ownLayer: true,
      overlay: (_) => switch (_asked) {
        final copy? => _question(copy),
        null => const SizedBox.shrink(),
      },
      child: group,
    );
  }
}
