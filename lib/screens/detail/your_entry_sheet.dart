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
  // what the fields held before anything was changed in them here
  late String _savedNote = _noteOf(widget.entry);
  late DateTime? _savedStart = _startedOf(widget.entry);

  late final _note = TextEditingController(text: _savedNote);
  late DateTime? _started = _savedStart;
  var _saving = false;

  static String _noteOf(TitleEntry entry) => entry.notes ?? '';

  static DateTime? _startedOf(TitleEntry entry) => switch (entry.startedAt) {
    final at? => DateTime.fromMillisecondsSinceEpoch(at),
    null => null,
  };

  String get _id => widget.entry.entryId;

  bool get _noteChanged => _note.text != _savedNote;
  bool get _startedChanged => _started != _savedStart;
  bool _changed() => _noteChanged || _startedChanged;

  // a sync can bring a newer note or date while the sheet is open: a field
  // nobody touched shows it, one that was changed keeps what was put in
  @override
  void didUpdateWidget(YourEntrySheet old) {
    super.didUpdateWidget(old);
    final note = _noteOf(widget.entry);
    if (note != _noteOf(old.entry) && !_noteChanged) {
      _note.text = _savedNote = note;
    }
    final started = _startedOf(widget.entry);
    if (started != _startedOf(old.entry) && !_startedChanged) {
      _started = _savedStart = started;
    }
  }

  EntryActions get _actions => ref.read(entryActionsProvider);

  // false when something could not be saved
  Future<bool> _save() async {
    // read first: the note is saved even if the sheet goes meanwhile
    final (actions, id, started, note) = (_actions, _id, _started, _note.text);
    final noteChanged = _noteChanged;
    if (_startedChanged) {
      if (!await actions.setStartedDate(id, started)) return false;
      _savedStart = started;
    }
    if (noteChanged) {
      if (!await actions.setNotes(id, note)) return false;
      _savedNote = note;
    }
    return true;
  }

  // the sheet has the only copy of what was typed, so it stays until that is
  // saved. Rewatch and Wrong title keep it too; Remove has nothing to keep
  Future<void> _saveAndClose([VoidCallback? then]) async {
    if (_saving) return;
    _saving = true;
    final saved = await _save();
    _saving = false;
    // typed on while it was saved: not closed over that either
    if (!mounted || !saved || _changed()) return;
    widget.onClose();
    then?.call();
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
      onDone: _saveAndClose,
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
