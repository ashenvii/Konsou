import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/list_files.dart';
import '../../app/settings_providers.dart';
import '../../app/sync_account.dart';
import '../../components/app_button.dart';
import '../../components/check_row.dart';
import '../../components/confirm_sheet.dart';
import '../../components/fading_portal.dart';
import '../../library/count_format.dart';
import 'copies_row.dart';
import 'file_key.dart';
import 'setting_text.dart';
import 'settings_row.dart';
import 'sync_words.dart';

/// Delete library, asked about first. Signed in, the question also asks
/// whether Google Drive and the other devices lose it.
class DeleteRow extends ConsumerStatefulWidget {
  const DeleteRow({super.key});

  static const text = SettingText(
    'Delete library',
    description:
        'From this device, and from Google Drive if you want. Konsou saves a '
        'version first.',
    words: 'remove erase reset clear account data wipe',
  );

  @override
  ConsumerState<DeleteRow> createState() => _DeleteRowState();
}

class _DeleteRowState extends ConsumerState<DeleteRow> with FadingPortalOwner {
  var _everywhere = false;

  void _delete() {
    closePortal();
    ref.read(listFilesProvider.notifier).deleteLibrary(everywhere: _everywhere);
  }

  Widget _question(int titles, {required bool signedIn}) => ConfirmSheet(
    title: 'Delete your library?',
    text: [
      '${formatCountOf(titles, 'title')}, with your scores, dates and notes. '
          'Konsou saves a version first, and you can bring it back with '
          '"${CopiesRow.text.name}".',
      if (signedIn && _everywhere)
        'Your other devices delete theirs at their next sync.',
      if (signedIn && !_everywhere)
        'Google Drive and your other devices keep theirs. This one signs '
            'out, or the next sync would bring it all back.',
    ].join('\n\n'),
    choice: signedIn
        ? CheckRow(
            label: 'Delete from Google Drive too',
            checked: _everywhere,
            onPressed: () => setState(() => _everywhere = !_everywhere),
          )
        : null,
    action: 'Delete library',
    kind: ButtonKind.danger,
    onConfirm: _delete,
    onCancel: closePortal,
  );

  @override
  Widget build(BuildContext context) {
    final titles = ref.watch(titleCountProvider).value ?? 0;
    final signedIn = ref.watch(syncAccountProvider.select(isSignedIn));
    final deleting = ref.watch(
      listFilesProvider.select((files) => files.job == ListJob.deleting),
    );
    return FadingPortal(
      controller: portal,
      visible: portalOpen,
      ownLayer: true,
      overlay: (_) => _question(titles, signedIn: signedIn),
      child: SettingsRow(
        text: DeleteRow.text,
        keys: [
          FileKey(
            deleting ? 'Deleting' : 'Delete library...',
            kind: ButtonKind.danger,
            onPressed: titles == 0
                ? null
                : () => openPortal(() => _everywhere = false),
          ),
        ],
      ),
    );
  }
}
