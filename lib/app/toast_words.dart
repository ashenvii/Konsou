import '../backup/list_file_refused.dart';
import '../library/count_format.dart';
import '../library/entry_copies.dart';
import '../library/entry_edits.dart';
import '../library/entry_status.dart';
import '../library/when_format.dart';
import '../sync/drive_sync.dart' show StopReason;
import 'links.dart';

/// What a toast says: what happened in [text], what follows from it in
/// [detail], and whether something [failed].
typedef ToastWords = ({String text, String? detail, bool failed});

/// Toast text after +1.
String formatEpisodeAdded(int number) => 'Episode $number';

/// Why an edit was refused, or null when it went through.
String? formatRefusal(EditResult result) => switch (result) {
  EditResult.done => null,
  EditResult.notAiredYet => 'Not aired yet',
  EditResult.stillAiring => 'Still airing',
  EditResult.notWatching => 'Set it to Watching first',
  EditResult.notCompleted => 'Not completed yet',
};

/// The toast's line over Review when a finish leaves earlier titles unmarked.
String formatReviewOffered(int count) =>
    '${formatCountOf(count, 'earlier title')} not marked';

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
const reviewSavedForLater = 'Saved for later';

/// Toast text when the review is put off with every title on the list already.
const reviewLeftText = 'Left as they are';

/// Toast text after a title's reminder of earlier titles is closed.
const reminderRemovedText = 'Reminder removed';

/// The line on a title's page for the [count] earlier titles kept for later.
String formatReminder(int count) => count == 1
    ? '1 earlier title is not on your list'
    : '$count earlier titles are not on your list';

/// The close key of that line.
const removeReminderLabel = 'Remove reminder';

/// Toast text when an edit could not be saved and was taken back.
const saveFailedText = "Couldn't save";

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
const changedSinceText = 'Changed since then, left as it is';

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

/// The key that brings the stars out, before and after there is a score.
String formatRateLabel(int? score) => score == null ? 'Rate' : 'Change';

/// A score as a finished title's small line says it.
String formatYourScore(int score) => 'your score $score';

/// Label of the rating's clear action.
const clearRatingLabel = 'Clear';

/// Heading of the earlier titles review.
const reviewHeading = 'Mark earlier titles';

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

/// The toast's key to Settings.
const openSettingsLabel = 'Open Settings';

/// After a sync went through, with [titles] titles on both sides.
ToastWords formatSynced(int titles) =>
    (text: 'Synced', detail: _sayBothHold(titles), failed: false);

// said after every sign-in and Sync now, so nobody has to wonder
String _sayBothHold(int titles) =>
    '${formatCountOf(titles, 'title')}, here and in your Google Drive.';

/// Google did not answer.
const ToastWords googleAwayToast = (
  text: 'Google Drive did not answer',
  detail: 'Konsou keeps trying by itself.',
  failed: true,
);

/// Google did not answer during a sign-in, so nothing was kept.
const ToastWords signInAwayToast = (
  text: "Couldn't sign in",
  detail: 'Google Drive did not answer. Try again.',
  failed: true,
);

/// Google's box for Konsou's file was left empty.
const ToastWords driveNotAllowedToast = (
  text: "Couldn't sign in",
  detail: 'Tick the box for Google Drive on the page with Continue.',
  failed: true,
);

/// Sync stopped, and why.
ToastWords formatSyncStopped(StopReason? reason) => (
  text: 'Sync has stopped',
  detail: switch (reason) {
    StopReason.updateKonsou => 'Another device has a newer Konsou.',
    StopReason.driveFull => 'Your Google storage is full.',
    _ => 'Google needs you to sign in again.',
  },
  failed: true,
);

/// The sign-in was closed or refused.
const ToastWords signInCancelledToast = (
  text: 'Not signed in',
  detail: null,
  failed: false,
);

/// The sign-in broke for another reason.
const ToastWords signInFailedToast = (
  text: "Couldn't sign in",
  detail: 'Try again.',
  failed: true,
);

/// After signing out.
const ToastWords signedOutToast = (
  text: 'Signed out',
  detail: 'Your library stays on this device.',
  failed: false,
);

/// After a sign-in and its first sync, with [titles] titles on both sides.
ToastWords formatSignedIn(int titles) =>
    (text: 'Signed in and synced', detail: _sayBothHold(titles), failed: false);

/// A chosen file could not be opened.
const ToastWords readFailedToast = (
  text: "Couldn't open that file",
  detail: null,
  failed: true,
);

/// Why a chosen file was not read, and what to do about it.
ToastWords formatRefusedFile(RefusedFile reason) {
  final (text, detail) = switch (reason) {
    RefusedFile.notAList => (
      'No list in that file',
      'Choose one from MyAnimeList or Konsou.',
    ),
    RefusedFile.mangaList => (
      'That is a manga list',
      'Choose your anime list.',
    ),
    RefusedFile.cutOff => (
      'That file is cut off',
      'Save it again, then import it.',
    ),
    RefusedFile.newerKonsou => (
      'That backup is from a newer Konsou',
      'Update this one, then import it.',
    ),
  };
  return (text: text, detail: detail, failed: true);
}

const _asItWas = 'Your library is as it was.';

/// A list's titles could not be added.
const ToastWords addFailedToast = (
  text: "Couldn't add the titles",
  detail: _asItWas,
  failed: true,
);

/// After a list was added.
ToastWords formatTitlesAdded(int count) => (
  text: '${formatCountOf(count, 'title')} added',
  detail: null,
  failed: false,
);

/// A list or a backup could not be written.
const ToastWords fileFailedToast = (
  text: "Couldn't save the file",
  detail: 'Try another folder.',
  failed: true,
);

/// A name typed without its ending belongs to a file that is there already.
const ToastWords nameTakenToast = (
  text: "Couldn't save the file",
  detail: 'One with that name is there already. Try another name.',
  failed: true,
);

/// After a full backup.
const ToastWords backupSavedToast = (
  text: 'Backup saved',
  detail: null,
  failed: false,
);

/// Going back to a copy did not work.
const ToastWords restoreFailedToast = (
  text: "Couldn't restore that version",
  detail: _asItWas,
  failed: true,
);

/// The library could not be deleted.
const ToastWords deleteFailedToast = (
  text: "Couldn't delete your library",
  detail: _asItWas,
  failed: true,
);

/// After the library was deleted.
const ToastWords libraryDeletedToast = (
  text: 'Library deleted',
  detail: 'You can restore it in Settings.',
  failed: false,
);

/// After restoring a version of [titles] titles.
ToastWords formatRestored(int titles) => (
  text: 'Library restored',
  detail: '${formatCountOf(titles, 'title')}.',
  failed: false,
);

/// After clearing [size] of covers.
ToastWords formatCoversCleared(String size) =>
    (text: 'Covers cleared', detail: '$size freed.', failed: false);

/// A newer Konsou is downloaded and waits for this one to close.
ToastWords formatUpdateReady(String version) => (
  text: 'Konsou $version is ready',
  detail: 'It goes in when you close Konsou.',
  failed: false,
);

/// "Restart now" when the list cannot be saved first.
const ToastWords cannotRestartToast = (
  text: "Couldn't update Konsou",
  detail: 'A version of your list has to be saved first. Is the disk full?',
  failed: true,
);

/// After the list was found damaged at a start and the copy of [savedAt] took
/// its place, or none could be read.
ToastWords formatRecordRepaired(DateTime? savedAt, DateTime now) => (
  text: 'Your list was damaged',
  detail: savedAt == null
      ? 'No saved version could be read, so it starts empty. The damaged '
            'file is kept.'
      : 'Konsou put back the version from '
            '${formatDay(savedAt, now, inSentence: true)}. The damaged file '
            'is kept.',
  failed: true,
);

/// After the first start brought over the list of the old Konsou.
ToastWords formatOldListAdded(int titles) => (
  text: 'Your list is here',
  detail: '${formatCountOf(titles, 'title')} from the old Konsou.',
  failed: false,
);

/// The old Konsou's list was found but could not be read.
const ToastWords oldListFailedToast = (
  text: "Couldn't bring over your old list",
  detail: 'It is still there. Konsou tries again at the next start.',
  failed: true,
);

/// After copying the log.
const ToastWords logCopiedToast = (
  text: 'Log copied',
  detail: 'Paste it into your report.',
  failed: false,
);

/// What is shared about Konsou, with the link to its page.
final shareLine =
    'Konsou, a free anime tracker that keeps your list on your own device: '
    '${Links.repository}';

/// After copying the link to Konsou's page.
const ToastWords linkCopiedToast = (
  text: 'Link copied',
  detail: null,
  failed: false,
);

/// [page] would not open. Its address is there to type.
ToastWords formatPageNotOpened(Uri page) => (
  text: "Couldn't open your browser",
  detail: 'The page is ${Links.formatAddress(page)}',
  failed: true,
);

/// There is no log to copy.
const ToastWords noLogToast = (
  text: 'Nothing in the log yet',
  detail: null,
  failed: false,
);
