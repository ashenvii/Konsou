import 'dart:async';
import 'dart:io';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../backup/add_list.dart';
import '../backup/delete_library.dart';
import '../backup/export_mal_list.dart';
import '../backup/list_file.dart';
import '../backup/list_file_refused.dart';
import '../backup/restore_copy.dart';
import '../net/log.dart';
import '../sync/local_record.dart';
import 'file_windows.dart';
import 'library_providers.dart';
import 'providers.dart';
import 'services.dart';
import 'settings_providers.dart';
import 'sync_account.dart';
import 'toast_host.dart';
import 'toast_words.dart';

export '../backup/add_list.dart' show AddCounts;
export '../backup/export_mal_list.dart' show LeftOutReason, LeftOutTitle;

part 'list_files.g.dart';

/// What is being done with the list's files now.
enum ListJob { reading, adding, exporting, backingUp, restoring, deleting }

/// A list read from a file, waiting for the user's yes.
typedef ChosenList = ({String fileName, ListFile file, AddCounts counts});

/// A MyAnimeList file that was saved: where, and what it holds.
typedef SavedExport = ({String path, int written, List<LeftOutTitle> leftOut});

/// The import and export as Settings shows them: the [job] running, the list
/// [chosen] to be added, the file last [saved].
typedef ListFilesState = ({
  ListJob? job,
  ChosenList? chosen,
  SavedExport? saved,
});

/// Brings lists in, writes them out, and goes back to a saved copy.
@Riverpod(keepAlive: true)
class ListFiles extends _$ListFiles {
  static const ListFilesState _nothing = (job: null, chosen: null, saved: null);

  @override
  ListFilesState build() => _nothing;

  // the system's window is open: nothing is read yet, so no job shows
  var _choosing = false;

  Services get _services => ref.read(servicesProvider);

  void _say(ToastWords words) =>
      ref.read(toastHostProvider.notifier).show(ToastMessage.of(words));

  /// Closes the box of a chosen or a saved file.
  void close() {
    if (state.job == null) state = _nothing;
  }

  // one job at a time; a failure is logged and said in [failed]'s words
  Future<void> _run(
    ListJob job,
    ToastWords failed,
    Future<ListFilesState> Function() work,
  ) async {
    if (_choosing || state.job != null) return;
    final before = state;
    state = (job: job, chosen: before.chosen, saved: before.saved);
    var after = _nothing;
    try {
      after = await work();
    } on ListFileRefused catch (refused) {
      log('list', 'file refused: ${refused.reason.name}');
      _say(formatRefusedFile(refused.reason));
    } catch (error, stack) {
      logError('list', '${job.name} failed', error, stack);
      _say(error is FileNameTaken ? nameTakenToast : failed);
      after = (job: null, chosen: before.chosen, saved: before.saved);
    } finally {
      state = after;
    }
  }

  /// Lets the user choose a file and counts what it would add.
  Future<void> choose() async {
    if (_choosing || state.job != null) return;
    _choosing = true;
    final ChosenFile? chosen;
    try {
      chosen = await _services.fileWindows?.choose();
    } catch (error, stack) {
      logError('list', 'choosing a file failed', error, stack);
      _say(readFailedToast);
      return;
    } finally {
      _choosing = false;
    }
    if (chosen == null) return;
    final (:name, :bytes) = chosen;
    await _run(ListJob.reading, readFailedToast, () async {
      final file = await readListFile(bytes, DateTime.now());
      final counts = await countList(_services.databases, file);
      return (
        job: null,
        chosen: (fileName: name, file: file, counts: counts),
        saved: null,
      );
    });
  }

  /// Adds the chosen list's new titles.
  Future<void> add() async {
    final chosen = state.chosen;
    if (chosen == null) return;
    await _run(ListJob.adding, addFailedToast, () async {
      final counts = await _changeList(
        ListChange.add,
        () => addList(_services.databases, chosen.file),
      );
      _say(formatTitlesAdded(counts.added));
      return _nothing;
    });
  }

  /// Saves the file MyAnimeList reads.
  Future<void> exportForMal() =>
      _run(ListJob.exporting, fileFailedToast, () async {
        await _settleEdits();
        final export = await exportMalList(_services.databases);
        final path = await _services.fileWindows?.save?.call(
          'Konsou list ${_today()}.xml',
          export.text,
        );
        if (path == null) return _nothing;
        return (
          job: null,
          chosen: null,
          saved: (path: path, written: export.written, leftOut: export.leftOut),
        );
      });

  /// Saves everything in one file that comes back into Konsou.
  Future<void> backUp() => _run(ListJob.backingUp, fileFailedToast, () async {
    await _settleEdits();
    final record = await readLocalRecord(_services.databases.record);
    final path = await _services.fileWindows?.save?.call(
      'Konsou backup ${_today()}.json',
      record.toJson(),
    );
    if (path != null) _say(backupSavedToast);
    return _nothing;
  });

  /// Opens the folder the export was saved in.
  Future<void> openFolder() async {
    final saved = state.saved;
    if (saved == null) return;
    await _services.openBrowser(File(saved.path).parent.uri);
  }

  /// Makes the library what it was in [copy], on this device and at the next
  /// sync on the others.
  Future<void> goBackTo(LocalCopy copy) =>
      _run(ListJob.restoring, restoreFailedToast, () async {
        // what the other devices changed is in first, so it is taken back too
        await _services.syncBeforeChange();
        await _changeList(
          ListChange.restore,
          () => restoreCopy(_services.databases, copy.file, DateTime.now()),
          reads: copy.file,
        );
        _say(formatRestored(copy.titles));
        return _nothing;
      });

  /// Removes every title once a copy of the library is saved: [everywhere],
  /// or on this device alone, which signs it out so they stay away.
  Future<void> deleteLibrary({required bool everywhere}) =>
      _run(ListJob.deleting, deleteFailedToast, () async {
        final record = _services.databases.record;
        await _settleEdits();
        // Drive gets this device's last edits, or gives up what is new there
        await _services.syncBeforeChange();
        if (!everywhere) {
          await ref.read(syncAccountProvider.notifier).endSignIn();
        }
        await _changeList(
          ListChange.delete,
          () => everywhere
              ? removeEverywhere(record, DateTime.now())
              : removeHere(record),
        );
        _say(libraryDeletedToast);
        return _nothing;
      });

  Future<T> _changeList<T>(
    ListChange kind,
    Future<T> Function() change, {
    File? reads,
  }) async {
    await _settleEdits();
    final result = await _services.changeList(kind, change, reads: reads);
    ref
      ..invalidate(libraryRowsProvider)
      ..invalidate(localCopiesProvider);
    return result;
  }

  // edits and removals still waiting on their toast are saved first
  Future<void> _settleEdits() async {
    final actions = ref.read(entryActionsProvider);
    await actions.finishEdits();
    await actions.finishRemovals();
  }

  String _today() => DateTime.now().toIso8601String().substring(0, 10);
}
