import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../components/app_button.dart';
import '../components/back_guard.dart';
import '../components/close_on_escape.dart';
import '../components/page_dim.dart';
import 'cover_view.dart';
import '../components/earlier_review.dart';
import '../components/open_layer.dart';
import '../components/presence.dart';
import '../components/star_rating.dart';
import '../components/swipe_away.dart';
import '../components/toast_timer.dart';
import '../components/toast_view.dart';
import '../components/touch_target.dart';
import '../design/tokens.dart';
import '../library/row_labels.dart';
import '../net/log.dart';
import 'library_providers.dart';
import 'open_settings.dart';
import 'providers.dart';
import 'rate_toggle.dart';
import 'toast_host.dart';
import 'toast_words.dart';

const _reviewWords = EarlierReviewWords(
  heading: reviewHeading,
  extrasHeading: extrasHeading,
  notNow: notNowLabel,
  mark: markButton,
  storiesHeading: storiesHeading,
  all: selectAllLabel,
  none: selectNoneLabel,
  selected: formatSelectedCount,
  mediaType: formatType,
  episodes: formatEpisodes,
  status: formatEarlierStatus,
  setTo: reviewSetTo,
);

// star taps are counted, so a failed save puts the stars back only when no
// tap came after it, and back to the last score that was saved on that toast
var _starTaps = 0;
ToastMessage? _starsToast;
int? _starsSaved;

/// Draws the toast host's toast over the page, clear of the frame.
class ToastLayer extends ConsumerWidget {
  const ToastLayer({super.key, this.room = EdgeInsets.zero, this.wideRoom});

  /// What it keeps clear of besides its own margin: the rail, or a phone's
  /// bars and search key. The same on every page, so a toast stays where it
  /// is when the page under it goes.
  final EdgeInsets room;

  /// The same for a toast with more on it than a line and a key; null when
  /// there is no difference.
  final EdgeInsets? wideRoom;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(toastHostProvider);
    final shown = state.shown;
    final host = ref.read(toastHostProvider.notifier);
    final review = shown?.review;
    final reviewOpen = review != null && state.reviewOpen;
    return Stack(
      children: [
        if (reviewOpen)
          Positioned.fill(
            // the layer is a sibling of the page, not a popover: the page is
            // out of a screen reader's tree while the review is open
            child: PageDim(
              onClose: () => host.setReviewOpen(false),
              blocksSemantics: true,
            ),
          ),
        Positioned.fill(
          child: Padding(
            padding:
                // the open review lies over a phone's frame, not beside it
                (reviewOpen && TouchTarget.active
                    ? MediaQuery.paddingOf(context)
                    : shown?.review != null ||
                          shown?.rateEntryId != null && !shown!.short
                    ? wideRoom ?? room
                    : room) +
                const EdgeInsets.all(Tokens.space4),
            // a toast fades out too, so it stays built while it leaves
            child: Presence(
              visible: shown != null,
              child: shown == null
                  ? null
                  : Align(
                      alignment: Alignment.bottomCenter,
                      child: MouseRegion(
                        onEnter: (_) => host.setPointerOver(true),
                        onExit: (_) => host.setPointerOver(false),
                        child: Focus(
                          canRequestFocus: false,
                          skipTraversal: true,
                          includeSemantics: false,
                          // held for the keyboard, not for a focus a click left
                          onFocusChange: (inside) => host.setFocusInside(
                            inside &&
                                HardwareKeyboard
                                    .instance
                                    .logicalKeysPressed
                                    .isNotEmpty,
                          ),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: Tokens.toastMaxWidth,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (reviewOpen) ...[
                                  Flexible(
                                    child: BackGuard(
                                      onBack: () => host.setReviewOpen(false),
                                      child: CloseOnEscape(
                                        onClose: () =>
                                            host.setReviewOpen(false),
                                        child: OpenLayer(
                                          child: EarlierReview(
                                            titles: review.titles,
                                            words: _reviewWords,
                                            names: (title) =>
                                                HiddenTitles.nameFor(
                                                  ref,
                                                  title.malId,
                                                  title.name,
                                                ),
                                            cover: (title, width) => CoverView(
                                              malId: title.malId,
                                              width: width,
                                            ),
                                            onMark: (chosen, status) => ref
                                                .read(entryActionsProvider)
                                                .acceptReview(
                                                  review,
                                                  chosen,
                                                  status: status,
                                                ),
                                            // a reminder is on its page already
                                            onNotNow: () => review.isReminder
                                                ? host.setReviewOpen(false)
                                                : ref
                                                      .read(
                                                        entryActionsProvider,
                                                      )
                                                      .notNow(review),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (!review.isReminder)
                                    const SizedBox(height: Tokens.space2),
                                ],
                                if (review == null || !review.isReminder)
                                  _buildToast(context, ref, state, shown, host),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildToast(
    BuildContext context,
    WidgetRef ref,
    ToastState state,
    ToastMessage shown,
    ToastHost host,
  ) {
    final rateEntryId = shown.rateEntryId;
    final subject = shown.subject;
    final review = shown.review;
    final touch = TouchTarget.active;
    final view = ToastView(
      message: shown.text,
      detail: switch (state.rating) {
        final score? when shown.short => capitalise(formatYourScore(score)),
        _ =>
          subject == null
              ? shown.detail
              : HiddenTitles.nameFor(ref, subject.malId, subject.name),
      },
      failed: shown.failed,
      cover: subject == null || touch
          ? null
          : CoverView(malId: subject.malId, width: ToastView.coverWidth),
      closeLabel: closeToastLabel,
      onClose: host.dismiss,
      actions: [
        if (shown.short && rateEntryId != null)
          RateToggle(
            score: state.rating,
            open: state.starsOpen,
            iconOnly: true,
            onToggle: host.setStarsOpen,
          ),
        if (shown.undo != null)
          AppButton(
            label: undoLabel,
            kind: ButtonKind.secondary,
            onPressed: host.undoNewest,
          ),
        if (shown.redo != null)
          AppButton(
            label: redoLabel,
            kind: ButtonKind.secondary,
            onPressed: host.redoNewest,
          ),
        if (shown.opensSettings)
          AppButton(
            label: openSettingsLabel,
            onPressed: () {
              host.dismiss();
              // a phone's search or sheet lies over every page, Settings too
              if (TouchTarget.active) BackGuard.takeBack();
              openSettings(context, shown.settingsPart);
            },
          ),
      ],
      // the open review asks it over the toast
      question: review == null || state.reviewOpen
          ? null
          : (
              formatReviewOffered(review.titles.length),
              AppButton(
                label: reviewLabel,
                onPressed: () => host.setReviewOpen(true),
              ),
            ),
      footer: rateEntryId == null || shown.short && !state.starsOpen
          ? null
          : StarRating(
              spread: true,
              oneRow: shown.short,
              value: state.rating,
              labelFor: formatRateStarLabel,
              clearLabel: clearRatingLabel,
              onChanged: (score) {
                if (!identical(_starsToast, shown)) {
                  _starsToast = shown;
                  _starsSaved = ref.read(toastHostProvider).rating;
                }
                final tap = ++_starTaps;
                host.rate(score);
                // a failed save keeps the toast, and its review or Undo, with
                // the stars back where they were unless another star or toast
                // came since
                ref
                    .read(entryActionsProvider)
                    .rate(rateEntryId, score, quietFailure: true)
                    .then(
                      (_) {
                        if (identical(_starsToast, shown)) _starsSaved = score;
                      },
                      onError: (Object error, StackTrace stack) {
                        logError('entries', 'score save failed', error, stack);
                        final now = ref.read(toastHostProvider);
                        if (tap == _starTaps && identical(now.shown, shown)) {
                          host.rate(_starsSaved);
                        }
                      },
                    );
              },
            ),
      timer: touch ? null : ToastTimer(countdown: host.time),
    );
    if (!touch) return view;
    return SwipeAway(
      key: ObjectKey(shown),
      onAway: host.dismiss,
      onHeld: host.setPointerOver,
      child: view,
    );
  }
}
