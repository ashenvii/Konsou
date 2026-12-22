import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/list_files.dart';
import '../../app/settings_providers.dart';
import '../../components/app_button.dart';
import '../../library/count_format.dart';
import 'file_box.dart';
import 'settings_group.dart';
import 'settings_row.dart';

/// Import and Export: a list file in, the MyAnimeList file and the full
/// backup out.
class ListFilesGroup extends ConsumerWidget {
  const ListFilesGroup({super.key, this.phone = false});

  final bool phone;

  // a list from the old app can leave out thousands
  static const _leftOutShown = 10;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(listFilesProvider);
    final actions = ref.read(listFilesProvider.notifier);
    final canSave = ref.watch(canSaveFilesProvider);
    final job = state.job;
    final chosen = state.chosen;
    final saved = state.saved;
    VoidCallback? unlessBusy(VoidCallback run) => job == null ? run : null;
    AppButton button(
      String label,
      VoidCallback run, {
      ButtonKind kind = ButtonKind.secondary,
    }) => AppButton(label: label, kind: kind, onPressed: unlessBusy(run));

    return SettingsGroup(
      note: canSave
          ? 'The MyAnimeList file goes both ways: bring yours in, or take this '
                'one to MyAnimeList or any app that reads it. A full backup '
                'holds everything and comes back into Konsou.'
          : 'Import reads a MyAnimeList export or a Konsou backup. Saving a '
                'file only works in Konsou for Windows for now.',
      rows: [
        SettingsRow(
          name: 'Import a list',
          keys: [
            button(
              job == ListJob.reading ? 'Reading' : 'Choose file',
              actions.choose,
            ),
          ],
          below: chosen == null
              ? null
              : FileBox(
                  title: chosen.fileName,
                  lines: [
                    ('New to your library', formatCount(chosen.counts.added)),
                    (
                      phone
                          ? 'Already there, kept as is'
                          : 'Already in your library, kept as they are',
                      formatCount(chosen.counts.kept),
                    ),
                    ('Could not be read', formatCount(chosen.counts.unread)),
                  ],
                  keys: [
                    if (chosen.counts.added > 0)
                      button(
                        job == ListJob.adding
                            ? 'Adding'
                            : 'Add '
                                  '${formatCountOf(chosen.counts.added, 'title')}',
                        actions.add,
                        kind: ButtonKind.primary,
                      ),
                    button(
                      chosen.counts.added > 0 ? 'Cancel' : 'Done',
                      actions.close,
                    ),
                  ],
                ),
        ),
        if (canSave)
          SettingsRow(
            name: 'Export',
            stacks: phone,
            keys: [
              button('For MyAnimeList', actions.exportForMal),
              button('Full backup', actions.backUp),
            ],
            below: saved == null
                ? null
                : FileBox(
                    stacks: phone,
                    title:
                        '${formatCountOf(saved.written, 'title')} written, '
                        '${formatCount(saved.leftOut.length)} left out',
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
                        (
                          'And ${formatCount(saved.leftOut.length - _leftOutShown)} more',
                          '',
                        ),
                    ],
                    keys: [
                      button('Open folder', actions.openFolder),
                      button('Done', actions.close),
                    ],
                  ),
          ),
      ],
    );
  }
}
