import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:clock/clock.dart';

import '../../app/update_providers.dart';
import '../../components/ago_refresh.dart';
import '../../components/app_button.dart';
import '../../library/when_format.dart';
import 'setting_text.dart';
import 'settings_row.dart';

/// The words of the updates row at [now].
SettingText describeUpdate(UpdateStatus status, DateTime now) => SettingText(
  'Updates',
  description: switch (status.phase) {
    UpdatePhase.checking => 'Looking for a newer Konsou.',
    UpdatePhase.downloading => 'Getting version ${status.version}.',
    UpdatePhase.ready =>
      'Version ${status.version} is ready. It goes in when you close Konsou.',
    UpdatePhase.failed =>
      "Couldn't look for a newer Konsou. It tries again on its own.",
    UpdatePhase.idle => switch (status.checkedAt) {
      final at? =>
        'You have the newest Konsou. Checked ${formatWhen(at, now)}.',
      null => 'Konsou updates itself.',
    },
  },
  words: 'check for update new version upgrade download install restart',
);

/// Whether there is a newer Konsou: a key to look now, or to restart into one
/// that is ready.
class UpdateRow extends ConsumerStatefulWidget {
  const UpdateRow({super.key});

  @override
  ConsumerState<UpdateRow> createState() => _UpdateRowState();
}

class _UpdateRowState extends ConsumerState<UpdateRow> with AgoRefresh {
  @override
  Widget build(BuildContext context) {
    final status = ref.watch(appUpdateProvider);
    if (status == null) return const SizedBox.shrink();
    final update = ref.read(appUpdateProvider.notifier);
    final (label, onPressed) = switch (status.phase) {
      UpdatePhase.checking => ('Checking', null),
      UpdatePhase.downloading => ('Downloading', null),
      UpdatePhase.ready => ('Restart now', update.restart),
      _ => ('Check now', update.check),
    };
    return SettingsRow(
      text: describeUpdate(status, clock.now()),
      keys: [
        AppButton(
          label: label,
          kind: ButtonKind.secondary,
          onPressed: onPressed,
        ),
      ],
    );
  }
}
