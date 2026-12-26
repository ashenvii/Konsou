import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/list_files.dart';
import '../../library/count_format.dart';
import 'file_box.dart';
import 'file_key.dart';
import 'file_row.dart';
import 'setting_text.dart';

/// Saves the file MyAnimeList reads, then says what it left out.
class ExportRow extends ConsumerWidget {
  const ExportRow({super.key, this.phone = false});

  final bool phone;

  static const text = SettingText(
    'Export for MyAnimeList',
    description: 'MyAnimeList and most apps like it can read this file.',
    words: 'save list mal xml file',
  );

  static const action = 'Export...';

  // a list from the old app can leave out thousands
  static const _leftOutShown = 10;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = ref.read(listFilesProvider.notifier);
    final saved = ref.watch(listFilesProvider.select((files) => files.saved));
    return FileRow(
      text: text,
      action: action,
      busy: 'Exporting',
      job: ListJob.exporting,
      onPressed: actions.exportForMal,
      below: saved == null ? null : _box(saved, actions),
    );
  }

  Widget _box(SavedExport saved, ListFiles actions) => FileBox(
    stacks: phone,
    title:
        '${formatCountOf(saved.written, 'title')} written'
        '${saved.leftOut.isEmpty ? '' : ', '
                  '${formatCount(saved.leftOut.length)} left out'}',
    lines: [
      for (final title in saved.leftOut.take(_leftOutShown))
        (
          title.name.isEmpty ? 'No name' : title.name,
          switch (title.reason) {
            LeftOutReason.notLinked => 'No MyAnimeList page',
            LeftOutReason.samePage => 'Same page as another',
          },
        ),
      if (saved.leftOut.length > _leftOutShown)
        ('And ${formatCount(saved.leftOut.length - _leftOutShown)} more', ''),
    ],
    keys: [
      FileKey('Open folder', onPressed: actions.openFolder),
      FileKey('Done', onPressed: actions.close),
    ],
  );
}
