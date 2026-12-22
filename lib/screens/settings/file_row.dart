import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/list_files.dart';
import 'file_key.dart';
import 'setting_text.dart';
import 'settings_row.dart';

/// A setting whose [action] runs [job] on the list's files, its key reading
/// [busy] while it does, with [below] the box of what came of it.
class FileRow extends ConsumerWidget {
  const FileRow({
    super.key,
    required this.text,
    required this.action,
    required this.busy,
    required this.job,
    required this.onPressed,
    this.below,
  });

  final SettingText text;
  final String action;
  final String busy;
  final ListJob job;
  final VoidCallback onPressed;
  final Widget? below;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final running = ref.watch(
      listFilesProvider.select((files) => files.job == job),
    );
    return SettingsRow(
      text: text,
      keys: [FileKey(running ? busy : action, onPressed: onPressed)],
      below: below,
    );
  }
}
