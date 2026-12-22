import '../backup/list_file_refused.dart';
import '../library/count_format.dart';
import '../library/entry_copies.dart';
import '../library/entry_edits.dart';
import '../library/entry_status.dart';

/// Toast text after +1.
String formatEpisodeAdded(int number) => 'Episode $number';

/// Why an edit was refused, or null when it went through.
String? formatRefusal(EditResult result) => switch (result) {
  EditResult.done => null,
  EditResult.notAiredYet => 'Not aired yet.',
  EditResult.stillAiring => 'Still airing.',
  EditResult.notWatching => 'Set it to Watching first.',
  EditResult.notCompleted => 'Not completed yet.',
};

/// Toast text when a finish leaves earlier titles unmarked.
String formatReviewOffered(int count) =>
    'Completed. $count earlier not marked.';

/// The toast after a review's mark. Completed keeps the old wording.
String formatReviewMarked(int count, EntryStatus status) {
  if (count == 0) return 'Nothing changed';
  if (status == EntryStatus.completed) return 'Marked $count earlier';
  return 'Marked $count as ${status.label.toLowerCase()}';
}

/// Review label in front of the status the titles are set to.
const reviewSetTo = 'Set to';

/// Toast text after adding an entry with a status.
String formatAddedAs(EntryStatus status) => 'Added as ${status.label}';

/// Toast text when earlier titles were marked without asking.
String formatAutoMarked(int count) => 'Also marked $count earlier';

/// Toast text when the review is put off.
const reviewSavedForLater = 'Saved for later.';

/// Toast text when an edit could not be saved and was taken back.
const saveFailedText = "Couldn't save.";

/// Toast text after removing one or more entries.
String formatRemoved(int count) => count == 1 ? 'Removed' : 'Removed $count';

/// The toast's Undo action.
const undoLabel = 'Undo';

/// The toast's action that does an edit again after its Undo.
const redoLabel = 'Redo';

/// Toast text after Undo took a status back to [status].
String formatBackToStatus(EntryStatus status) => 'Back to ${status.label}';

/// Toast text after Undo took the count back to [episode].
String formatBackToEpisode(int episode) => 'Back to episode $episode';

/// Toast text after Undo put [count] removed titles back.
String formatBackOnList(int count) =>
    count == 1 ? 'Back on your list' : '$count back on your list';

/// Toast text when an edit cannot be taken back or done again, because the
/// title was changed after it.
const changedSinceText = 'Changed since then. Left as it is.';

/// Toast text after Undo ([back]) or Redo changed several titles.
String formatManyPutBack(int count, {required bool back}) => back
    ? '${formatCountOf(count, 'title')} put back'
    : '${formatCountOf(count, 'title')} changed again';

/// Toast text after Undo ([back]) or Redo took one title from [from] to [to].
String formatPutBack(EntryCopy? from, EntryCopy? to, {required bool back}) {
  if (to == null) return formatRemoved(1);
  final status = EntryStatus.parse(to.entry.status);
  if (from == null) return back ? formatBackOnList(1) : formatAddedAs(status);
  final parts = findChangedParts(from, to);
  if (parts.contains(EntryPart.status)) {
    return back ? formatBackToStatus(status) : status.label;
  }
  if (parts.contains(EntryPart.episodes)) {
    final episode = to.entry.episodesWatched;
    return back ? formatBackToEpisode(episode) : formatEpisodeAdded(episode);
  }
  if (parts.contains(EntryPart.score)) {
    final score = to.entry.score;
    if (score == null) return back ? 'Back to no score' : 'Score cleared';
    return back ? 'Back to score $score' : 'Score $score';
  }
  final what = parts.contains(EntryPart.notes) ? 'Note' : 'Start date';
  return back ? '$what put back' : '$what changed again';
}

/// The toast's action that opens the earlier titles review.
const reviewLabel = 'Review';

/// The toast's close button.
const closeToastLabel = 'Close';

/// Label of the star that rates [score].
String formatRateStarLabel(int score) => 'Rate $score';

/// Label of the rating's clear action.
const clearRatingLabel = 'Clear';

/// Heading of the earlier titles review.
const reviewHeading = 'Mark earlier titles as completed';

/// Review heading over titles outside the main story.
const extrasHeading = 'Extras';

/// Review action that puts it off.
const notNowLabel = 'Not now';

/// Review button that marks the chosen titles.
String markButton(int count) => 'Mark $count';

/// Review heading over the story titles in watch order.
const storiesHeading = 'In watch order';

/// Review action that selects every title.
const selectAllLabel = 'All';

/// Review action that clears the selection.
const selectNoneLabel = 'None';

/// Status shown for a title not on the user's list.
const _notOnListLabel = 'Not on your list';

/// How many titles the review has selected.
String formatSelectedCount(int count, int total) => '$count of $total selected';

/// A stored status as the review shows it.
String formatEarlierStatus(String? stored) {
  if (stored == null) return _notOnListLabel;
  try {
    return EntryStatus.parse(stored).label;
  } on StateError {
    return stored;
  }
}

/// Toast text when a sync went through.
const syncedText = 'Synced';

/// Toast text when Google did not answer.
const googleAwayText = 'Google Drive cannot be reached';

/// Toast text when the sign-in was closed or refused.
const signInCancelledText = 'Not signed in';

/// Toast text when the sign-in broke for another reason.
const signInFailedText = "Couldn't sign in. Try again.";

/// Toast text after signing out.
const signedOutText = 'Signed out';

/// Toast text after a sign-in and its first sync.
String formatSignedIn(int cameIn) => cameIn == 0
    ? 'Signed in and synced'
    : 'Signed in. ${formatCountOf(cameIn, 'title')} came in.';

/// Toast text when a chosen file could not be opened.
const readFailedText = "Couldn't open that file.";

/// Why a chosen file was not read.
String formatRefusedFile(RefusedFile reason) => switch (reason) {
  RefusedFile.notAList => 'Konsou cannot read a list in that file.',
  RefusedFile.mangaList => 'That is a manga list. Choose your anime list.',
  RefusedFile.cutOff => 'That file is cut off. Save it again and retry.',
  RefusedFile.newerKonsou => 'That backup needs a newer Konsou.',
};

/// Toast text when a list's titles could not be added.
const addFailedText = "Couldn't add them. Your library is as it was.";

/// Toast text after a list was added.
String formatTitlesAdded(int count) => '${formatCountOf(count, 'title')} added';

/// Toast text after a full backup.
const backupSavedText = 'Backup saved';

/// Toast text when going back to a copy did not work.
const restoreFailedText = "Couldn't go back. Your library is as it was.";

/// Toast text when the library could not be deleted.
const deleteFailedText = "Couldn't delete it. Your library is as it was.";

/// Toast text after the library was deleted.
const libraryDeletedText = 'Library deleted';

/// Toast text after restoring a version of [titles] titles.
String formatRestored(int titles) =>
    'Library restored, ${formatCountOf(titles, 'title')}';

/// Toast text after clearing [size] of covers.
String formatCoversCleared(String size) => '$size cleared';

/// Toast text after copying the log.
const logCopiedText = 'Log copied';

/// Toast text when there is no log to copy.
const noLogText = 'There is no log to copy.';
