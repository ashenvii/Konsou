import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/tokens.dart';
import '../../app/list_files.dart';
import '../../app/settings_providers.dart';
import '../../app/sync_account.dart';
import '../../components/app_button.dart';
import '../../components/confirm_sheet.dart';
import '../../components/fading_portal.dart';
import '../../library/count_format.dart';
import 'copy_line.dart';
import 'settings_box.dart';
import 'setting_text.dart';
import 'settings_row.dart';

/// The versions of the library saved by themselves: when the newest was, and
/// the list to restore one from, asked about first.
class CopiesRow extends ConsumerStatefulWidget {
  const CopiesRow({super.key, this.phone = false});

  final bool phone;

  static const text = SettingText(
    'Restore an earlier version',
    description:
        'Something went wrong? Put your library back to how it was. Konsou '
        'saves a version each day you use it and before every large change.',
    words:
        'go back daily copy copies undo backup recover rollback roll back save '
        'point history previous',
  );

  @override
  ConsumerState<CopiesRow> createState() => _CopiesRowState();
}

class _CopiesRowState extends ConsumerState<CopiesRow> with FadingPortalOwner {
  var _open = false;
  LocalCopy? _asked;

  // what changed since each one is worked out again, as edits may have come
  void _toggle() {
    if (!_open) ref.invalidate(localCopiesProvider);
    setState(() => _open = !_open);
  }

  void _ask(LocalCopy copy) {
    setState(() => _asked = copy);
    openPortal();
  }

  void _restore() {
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
      title:
          'Restore the version from '
          '${formatCopyTime(copy, now, inSentence: true)}?',
      text: [
        'Your library goes back to how it was then, with '
            '${formatCountOf(copy.titles, 'title')}.',
        if (formatCopyChanges(copy.since) case final changes?)
          'This undoes what happened since: $changes.',
        'Konsou saves how it is now first, so you can undo this too.$syncs',
      ].join('\n\n'),
      action: 'Restore',
      onConfirm: _restore,
      onCancel: closePortal,
    );
  }

  @override
  Widget build(BuildContext context) {
    final copies = ref.watch(localCopiesProvider);
    final job = ref.watch(listFilesProvider.select((state) => state.job));
    final list = copies.value ?? const [];
    final now = clock.now();
    final restoring = job == ListJob.restoring;
    final row = SettingsRow(
      text: SettingText(
        CopiesRow.text.name,
        description: [
          CopiesRow.text.description!,
          if (list.isNotEmpty)
            'Last saved '
                '${formatCopyTime(list.first, now, inSentence: true)}.'
          else if (!copies.isLoading)
            'None saved yet.',
        ].join(' '),
        words: CopiesRow.text.words,
      ),
      // the key would leave a phone's words little room
      stacks: widget.phone ? true : null,
      keys: [
        if (list.isNotEmpty)
          AppButton(
            label: restoring ? 'Restoring' : (_open ? 'Hide' : 'Show'),
            kind: ButtonKind.secondary,
            onPressed: restoring ? null : _toggle,
          ),
      ],
      below: _open && list.isNotEmpty
          ? SettingsBox(
              children: [
                for (final (index, copy) in list.indexed) ...[
                  if (index > 0) const SizedBox(height: Tokens.space4),
                  CopyLine(
                    copy: copy,
                    now: now,
                    onRestore: job == null ? () => _ask(copy) : null,
                  ),
                ],
              ],
            )
          : null,
    );
    return FadingPortal(
      controller: portal,
      visible: portalOpen,
      ownLayer: true,
      overlay: (_) => switch (_asked) {
        final copy? => _question(copy),
        null => const SizedBox.shrink(),
      },
      child: row,
    );
  }
}
