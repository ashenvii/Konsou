import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/list_files.dart';
import 'file_row.dart';
import 'setting_text.dart';

/// Saves everything in one file that comes back into Konsou.
class BackupRow extends ConsumerWidget {
  const BackupRow({super.key});

  static const text = SettingText(
    'Back up everything',
    description: 'Your whole library in one file you can import again.',
    words: 'save full export json copy file',
  );

  static const action = 'Back up...';

  @override
  Widget build(BuildContext context, WidgetRef ref) => FileRow(
    text: text,
    action: action,
    busy: 'Backing up',
    job: ListJob.backingUp,
    onPressed: ref.read(listFilesProvider.notifier).backUp,
  );
}
