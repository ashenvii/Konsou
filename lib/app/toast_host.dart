import 'package:flutter/foundation.dart' show VoidCallback;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../design/tokens.dart';
import '../components/countdown.dart';
import '../components/touch_target.dart';
import '../library/earlier_titles.dart';
import 'edit_history.dart';
import 'toast_words.dart';

part 'toast_host.g.dart';

/// What a toast is for, which settles whether it is shown at all.
enum ToastKind {
  /// Something the screen does not show, or that can be lost: a removal,
  /// several titles changed at once, a failure.
  news,

  /// An edit that is seen where it was pressed. It is not said, and takes away
  /// what is showing, which is older.
  confirms,

  /// What Undo or Redo did. Keys say nothing by themselves, so it is said on
  /// the PC; on a phone it follows a press on the toast.
  undone,

  /// Why an edit was refused, or that it was not saved. An open panel says it
  /// itself.
  refusal,
}

/// Shows a toast.
typedef ToastSink = void Function(ToastMessage message);

/// Reverses an edit.
typedef Undo = Future<void> Function();

/// The earlier titles offered for marking after an entry is finished.
class ReviewOffer {
  const ReviewOffer({
    required this.entryId,
    required this.titles,
    this.undoFinish,
    this.finish,
    this.isReminder = false,
  });

  final String entryId;
  final List<EarlierTitle> titles;

  /// Opened from the title's page, where it was kept for later: it comes up
  /// on its own, and closing it leaves the reminder.
  final bool isReminder;

  final Undo? undoFinish;

  /// The finish in the history.
  final HistoryStep? finish;
}

/// The title a toast is about: its name, and its MAL id for the cover.
typedef ToastSubject = ({String name, int? malId});

/// One toast: its text and any undo, review or rating it carries.
class ToastMessage {
  ToastMessage(
    this.text, {
    this.undo,
    this.step,
    this.redo,
    this.review,
    this.rateEntryId,
    this.rating,
    this.onMissed,
    this.subject,
    this.detail,
    this.failed = false,
    this.settingsPart,
    this.newest,
    this.finishes,
    this.short = false,
    this.kind = ToastKind.news,
  });

  /// The finish [message] tells of, as a phone says it: a line and its keys,
  /// with the stars behind one of them. The earlier titles are asked about on
  /// the title's own page.
  ToastMessage.shortened(ToastMessage message)
    : this(
        message.text,
        subject: message.subject,
        undo: message.undo,
        step: message.step,
        rateEntryId: message.rateEntryId,
        rating: message.rating,
        finishes: message.finishes,
        short: true,
      );

  final ToastKind kind;

  /// The entry it says was completed just now.
  final String? finishes;

  /// Its stars are shown only once they are asked for.
  final bool short;

  /// A toast that only says [words], with a key to Settings when there is a
  /// [settingsPart].
  ToastMessage.of(ToastWords words, {String? settingsPart})
    : this(
        words.text,
        detail: words.detail,
        failed: words.failed,
        settingsPart: settingsPart,
      );

  final String text;

  /// What follows from it, under [text]; a toast about a title shows its name
  /// there.
  final String? detail;

  /// Whether it tells of something that did not work.
  final bool failed;

  /// The part of Settings it is about, null for one with no key to Settings.
  final String? settingsPart;

  /// The newest edit when it was made, for one whose [undo] the history does
  /// not hold: an edit after it goes first.
  final HistoryStep? newest;

  /// The one title it is about, shown with its cover under [text]; null
  /// for a toast about several titles or none.
  final ToastSubject? subject;
  final Undo? undo;

  /// The edit [undo] takes back, when the history holds it.
  final HistoryStep? step;

  /// Does an edit again, on the toast its Undo leaves.
  final Undo? redo;
  final ReviewOffer? review;
  final String? rateEntryId;

  final int? rating;

  /// Runs when the toast goes unanswered: it times out, is closed, or another
  /// toast takes its place. Not on Undo, and not when its review is answered.
  final VoidCallback? onMissed;

  bool get opensSettings => settingsPart != null;

  bool get hasAction =>
      undo != null || redo != null || review != null || opensSettings;
  Duration get lifetime =>
      hasAction ? Tokens.toastActionTime : Tokens.toastMessageTime;
}

/// The toast shown now, and whether the pointer, the keyboard or the review
/// holds it.
class ToastState {
  const ToastState({
    this.shown,
    this.rating,
    this.pointerOver = false,
    this.focusInside = false,
    this.reviewOpen = false,
    this.starsOpen = false,
  });

  final ToastMessage? shown;

  /// The stars of a short toast are out.
  final bool starsOpen;

  final int? rating;
  final bool pointerOver;

  /// One of its keys has the keyboard.
  final bool focusInside;
  final bool reviewOpen;

  bool get held => pointerOver || focusInside || reviewOpen || starsOpen;

  ToastState copyWith({
    int? rating,
    bool clearRating = false,
    bool? pointerOver,
    bool? focusInside,
    bool? reviewOpen,
    bool? starsOpen,
  }) => ToastState(
    shown: shown,
    rating: clearRating ? null : (rating ?? this.rating),
    pointerOver: pointerOver ?? this.pointerOver,
    focusInside: focusInside ?? this.focusInside,
    reviewOpen: reviewOpen ?? this.reviewOpen,
    starsOpen: starsOpen ?? this.starsOpen,
  );
}

/// What an open panel says in its own room, for as long as a toast would
/// stay: a toast would lie over its keys or under it.
@Riverpod(keepAlive: true)
class PanelNotice extends _$PanelNotice {
  late final _time = Countdown(onDone: clear);

  @override
  ({String text, bool failed})? build() {
    ref.onDispose(_time.dispose);
    return null;
  }

  void say(String text, {required bool failed}) {
    state = (text: text, failed: failed);
    _time.start(Tokens.toastMessageTime);
  }

  void clear() {
    _time.cancel();
    state = null;
  }
}

/// Shows one toast at a time and runs its timer, undo, review and rating.
@Riverpod(keepAlive: true)
class ToastHost extends _$ToastHost {
  late final Countdown time = Countdown(onDone: dismiss);

  // the newest message that came while a review was open. It waits until the
  // toast of the review is gone too, which can carry an Undo
  ToastMessage? _next;

  @override
  ToastState build() {
    ref.onDispose(time.dispose);
    return const ToastState();
  }

  /// Shows [words], with a key to [settingsPart] of Settings if one is given.
  void showWords(ToastWords words, {String? settingsPart}) =>
      show(ToastMessage.of(words, settingsPart: settingsPart));

  // panels open over the page
  var _panels = 0;

  /// A panel over the page opened, or starts to leave. While one is up
  /// nothing is shown: a toast waits until it has gone.
  void setPanelOpen({required bool open}) {
    // a panel reports after its frame, when the app may be gone
    if (!ref.mounted) return;
    _panels += open ? 1 : -1;
    if (_panels > 0) return;
    ref.read(panelNoticeProvider.notifier).clear();
    _showNext();
  }

  /// The entries the page in front says itself were completed, with their
  /// stars and Undo.
  Set<String> saidOnPage = const {};

  /// Shows [message] in place of the one showing. An open review is never
  /// replaced: the message waits for it.
  void show(ToastMessage message) {
    if (TouchTarget.active) {
      final said = saidOnPage.contains(message.finishes);
      if (said || message.finishes != null && message.review != null) {
        // its earlier titles are kept for the title's page
        message.onMissed?.call();
        if (said) return _replaceByNothing();
        return show(ToastMessage.shortened(message));
      }
    }
    final notice = ref.read(panelNoticeProvider.notifier);
    switch (message.kind) {
      case ToastKind.confirms:
        notice.clear();
        // one still waiting is older too
        _next?.onMissed?.call();
        _next = null;
        return _replaceByNothing();
      case ToastKind.undone when TouchTarget.active:
        return _replaceByNothing();
      case ToastKind.refusal when _panels > 0 && message.undo == null:
        return notice.say(message.text, failed: message.failed);
      case _:
        break;
    }
    if (state.reviewOpen || _panels > 0) {
      _next?.onMissed?.call();
      _next = message;
      return;
    }
    _settleMissed();
    _replaceWith(message, message.rating);
  }

  void _replaceByNothing() {
    if (state.shown != null && !state.reviewOpen) dismiss();
  }

  /// Shows what came of the open review in its place.
  void answerReview(ToastMessage message) =>
      _replaceWith(message, message.rating ?? state.rating);

  void _replaceWith(ToastMessage message, int? rating) {
    state = ToastState(
      shown: message,
      rating: rating,
      pointerOver: state.pointerOver,
      focusInside: state.focusInside,
      reviewOpen: message.review?.isReminder ?? false,
    );
    _restart(message);
  }

  void dismiss({bool missed = true}) {
    if (missed) _settleMissed();
    _clear();
    _showNext();
  }

  void _clear() {
    time.cancel();
    state = const ToastState();
  }

  void _showNext() {
    final next = _next;
    if (next == null || state.shown != null || _panels > 0) return;
    _next = null;
    show(next);
  }

  void setPointerOver(bool over) {
    if (state.shown == null || state.pointerOver == over) return;
    state = state.copyWith(pointerOver: over);
    _followHold();
  }

  void setFocusInside(bool inside) {
    if (state.shown == null || state.focusInside == inside) return;
    state = state.copyWith(focusInside: inside);
    _followHold();
  }

  void setReviewOpen(bool open) {
    if (state.shown == null || state.reviewOpen == open) return;
    if (!open && state.shown!.review!.isReminder) return dismiss();
    state = state.copyWith(reviewOpen: open);
    _followHold();
  }

  void setStarsOpen(bool open) {
    if (state.shown == null || state.starsOpen == open) return;
    state = state.copyWith(starsOpen: open);
    _followHold();
  }

  void rate(int? score) {
    final shown = state.shown;
    if (shown == null) return;
    state = score == null
        ? state.copyWith(clearRating: true, starsOpen: false)
        : state.copyWith(rating: score, starsOpen: false);
    _restart(shown);
  }

  Future<bool> undoNewest() => _answer(state.shown?.undo);

  /// Runs the Redo of the toast showing. False when it has none.
  Future<bool> redoNewest() => _answer(state.shown?.redo);

  Future<bool> _answer(Undo? action) async {
    if (action == null) return false;
    _clear();
    try {
      await action();
    } finally {
      // behind the toast that says what came of it
      _showNext();
    }
    return true;
  }

  void _settleMissed() => state.shown?.onMissed?.call();

  void _restart(ToastMessage message) {
    time.start(message.lifetime);
    _followHold();
  }

  void _followHold() {
    if (state.shown == null) return;
    state.held ? time.pause() : time.resume();
  }
}
