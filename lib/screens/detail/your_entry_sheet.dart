import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/detail_providers.dart';
import '../../app/entry_actions.dart';
import '../../app/library_providers.dart';
import '../../components/app_menu.dart';
import '../../components/app_sheet.dart';
import '../../components/close_only_guard.dart';
import '../../components/date_field.dart';
import '../../components/notes_field.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../detail/title_entry.dart';
import '../../library/entry_status.dart';
import '../../library/row_labels.dart';
import 'detail_heading.dart';
import 'entry_ways.dart';

/// Everything about the user's entry that the Detail top does not show, in
/// one sheet: when they started, their note and their finished watches,
/// then Rewatch, Wrong title and Remove from list. Started and the note are
/// held until Done.
class YourEntrySheet extends ConsumerStatefulWidget {
  const YourEntrySheet({
    super.key,
    required this.entry,
    required this.onClose,
    required this.onUnlinked,
  });

  final TitleEntry entry;
  final VoidCallback onClose;

  /// "Wrong title" took the entry off this page: show its page picker.
  final VoidCallback onUnlinked;

  @override
  ConsumerState<YourEntrySheet> createState() => _YourEntrySheetState();
}

class _YourEntrySheetState extends ConsumerState<YourEntrySheet> {
  late final _note = TextEditingController(text: widget.entry.notes ?? '');
  late DateTime? _started = _startedOf(widget.entry);

  static DateTime? _startedOf(TitleEntry entry) => switch (entry.startedAt) {
    final at? => DateTime.fromMillisecondsSinceEpoch(at),
    null => null,
  };

  String get _id => widget.entry.entryId;

  bool get _noteChanged => _note.text != (widget.entry.notes ?? '');
  bool get _startedChanged => _started != _startedOf(widget.entry);
  bool _changed() => _noteChanged || _startedChanged;

  EntryActions get _actions => ref.read(entryActionsProvider);

  void _save() {
    if (_startedChanged) _actions.setStartedDate(_id, _started);
    if (_noteChanged) _actions.setNotes(_id, _note.text);
  }

  void _done() {
    _save();
    widget.onClose();
  }

  // Rewatch and Wrong title keep what was typed; Remove has nothing to keep
  void _saveAndClose(VoidCallback then) {
    _save();
    widget.onClose();
    then();
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final linking = ref.watch(pageLinkingProvider);
    final rewatch = entry.status == EntryStatus.completed;
    final wrongTitle = !entry.isNotLinked && linking != null;
    final ways = [
      if (rewatch)
        MenuEntry(
          label: 'Rewatch',
          onPressed: () => _saveAndClose(() => _actions.rewatch(_id)),
        ),
      if (wrongTitle)
        ?buildWrongTitleEntry(
          linking,
          _id,
          onUnlinked: widget.onUnlinked,
          then: (action) =>
              () => _saveAndClose(action),
        ),
      removeEntry(
        () => _actions,
        _id,
        hairlineAbove: rewatch || wrongTitle,
        before: widget.onClose,
      ),
    ];
    return AppSheet(
      title: 'Your entry',
      changed: _changed,
      onCancel: widget.onClose,
      onDone: _done,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const DetailHeading('Started'),
          const SizedBox(height: Tokens.space2),
          Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              label: 'Started',
              child: DateField(
                value: _started,
                latest: DateTime.now(),
                // fields sit on the ground, apart from the panel
                fill: Tokens.ground,
                onChanged: (date) => setState(() => _started = date),
              ),
            ),
          ),
          const SizedBox(height: Tokens.space4),
          const DetailHeading('Note'),
          const SizedBox(height: Tokens.space2),
          Semantics(
            label: 'Note',
            child: NotesField(
              controller: _note,
              hint: 'Anything you want to remember about it',
              fill: Tokens.ground,
            ),
          ),
          const SizedBox(height: Tokens.space4),
          const DetailHeading('Finished watches'),
          const SizedBox(height: Tokens.space2),
          _FinishedWatches(entry.finishedWatches),
          const SizedBox(height: Tokens.space4),
          DecoratedBox(
            decoration: const BoxDecoration(
              color: Tokens.ground,
              borderRadius: Tokens.wellCorners,
            ),
            child: Padding(
              padding: const EdgeInsets.all(Tokens.space1),
              child: CloseOnlyGuard(
                child: AppMenu(panel: false, entries: ways),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FinishedWatches extends StatelessWidget {
  const _FinishedWatches(this.watches);

  final List<FinishedWatch> watches;

  @override
  Widget build(BuildContext context) {
    if (watches.isEmpty) {
      return Text('None yet', style: AppText.paragraph(Tokens.inkMuted));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final watch in watches)
          Text(
            joinParts([
              watch.watchNumber == 0
                  ? 'First watch'
                  : 'Rewatch ${watch.watchNumber}',
              formatDate(
                DateTime.fromMillisecondsSinceEpoch(watch.completedAt),
              ),
              if (watch.isEstimated) 'date estimated',
            ]),
            style: AppText.paragraph(Tokens.ink),
          ),
      ],
    );
  }
}
