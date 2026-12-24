import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/list_files.dart';
import '../../components/app_button.dart';
import '../../library/count_format.dart';
import 'file_box.dart';
import 'file_key.dart';
import 'file_row.dart';
import 'setting_text.dart';

/// Brings a list in: a file is chosen, then what the file would add and the key
/// that adds it.
class ImportRow extends ConsumerWidget {
  const ImportRow({super.key, this.phone = false});

  final bool phone;

  static const text = SettingText(
    'Import a list',
    description:
        'Add titles from a MyAnimeList or Konsou file. Titles already in your '
        "library won't change.",
    words: 'bring in mal xml json restore file',
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = ref.read(listFilesProvider.notifier);
    final (:job, :chosen, saved: _) = ref.watch(listFilesProvider);
    return FileRow(
      text: text,
      action: 'Import file...',
      busy: 'Importing',
      job: ListJob.reading,
      onPressed: actions.choose,
      below: chosen == null ? null : _box(chosen, actions, job),
    );
  }

  Widget _box(ChosenList chosen, ListFiles actions, ListJob? job) {
    final counts = chosen.counts;
    final hasNew = counts.added > 0;
    return FileBox(
      title: chosen.fileName,
      lines: [
        ('New to your library', formatCount(counts.added)),
        // a zero says nothing next to what there is
        if (counts.kept > 0)
          (
            phone
                ? 'Already there, kept as is'
                : 'Already in your library, kept as they are',
            formatCount(counts.kept),
          ),
        if (counts.unread > 0)
          ('Could not be read', formatCount(counts.unread)),
      ],
      keys: [
        if (hasNew)
          FileKey(
            job == ListJob.adding
                ? 'Adding'
                : 'Add ${formatCountOf(counts.added, 'title')}',
            onPressed: actions.add,
            kind: ButtonKind.primary,
          ),
        FileKey(hasNew ? 'Cancel' : 'Done', onPressed: actions.close),
      ],
    );
  }
}
