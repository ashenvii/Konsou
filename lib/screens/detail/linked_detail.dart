import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/detail_providers.dart';
import '../../app/library_providers.dart';
import '../../app/providers.dart';
import '../../components/message.dart';
import '../../components/held_lines.dart';
import '../../components/phone_window.dart';
import '../../components/skeleton_lines.dart';
import '../../components/app_button.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../detail/missing_info.dart';
import '../../detail/title_details.dart';
import '../../detail/watch_order.dart';
import '../../library/row_labels.dart';
import 'missing_panel.dart';
import 'detail_section.dart';
import 'detail_frame.dart';
import 'airing_tag.dart';
import 'detail_header.dart';
import 'detail_facts.dart';
import 'detail_top.dart';
import 'earlier_reminder.dart';
import 'entry_more_key.dart';
import 'franchise_section.dart';
import 'live_entry_controls.dart';
import 'trailers_part.dart';
import 'pictures_part.dart';
import 'recommendations_part.dart';
import 'manga_part.dart';
import 'overview_part.dart';
import 'stats_part.dart';
import 'music_part.dart';
import 'your_score.dart';

/// The Detail page of a MAL title, on the list or not, as one scroll: the
/// top with what matters most and the user's record, a line for anything to
/// note, then every part MAL gives and the franchise beside a column of the
/// title's facts, each part reachable from the jump bar. What is missing says
/// why, and the parts with nothing in them share one [MissingPanel]. The
/// rest of the user's entry is edited in a sheet from ⋯.
class LinkedDetail extends ConsumerWidget {
  const LinkedDetail({
    super.key,
    required this.malId,
    required this.onBack,
    required this.onOpenTitle,
    required this.onShowPicker,
    this.entryId,
  });

  final int malId;

  /// The entry the page was opened from, when two share this title.
  final String? entryId;
  final VoidCallback onBack;
  final void Function(int malId, {String? entryId}) onOpenTitle;

  /// "Wrong title" unlinked this entry: go to its page picker.
  final ValueChanged<String> onShowPicker;

  // the newest trailers; an old one often has no large picture left
  static const _mostTrailers = 3;

  static List<String> _listBannerUrls(TitleDetails? details) => [
    for (final video in (details?.videos ?? const []).take(_mostTrailers))
      ?video.largePictureUrl,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = detailPageProvider(malId, entryId: entryId);
    final page = ref.watch(provider);
    final data = page.value;
    if (data == null) {
      return DetailFrame(
        title: '',
        onBack: onBack,
        malId: malId,
        bannerUrls: page.hasError ? const [] : null,
        top: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DetailTop(
              malId: malId,
              header: page.hasError
                  ? const SizedBox.shrink()
                  : const SkeletonLines(),
              entryId: entryId,
              bannerUrls: page.hasError ? const [] : null,
            ),
            if (page.hasError) const _Notice('This title could not be read.'),
          ],
        ),
      );
    }

    final details = data.details;
    // Streamer mode on an adult title; the page is read long after that is
    final hidden = HiddenTitles.watchFor(ref, malId) ?? false;
    // a removal waiting on its toast is off the list here at once, as in the
    // Library; Undo brings the entry back
    final removing = ref.watch(libraryRemovingProvider);
    final entry = switch (data.entry) {
      final entry? when !removing.contains(entry.entryId) => entry,
      _ => null,
    };
    final fetching = data.fetch == DetailFetch.running;
    final watchOrder = ref.watch(watchOrderProvider(malId));
    final order = watchOrder.value;
    final linking = ref.watch(pageLinkingProvider);
    final recommendations = ref.watch(recommendedTitlesProvider(malId));
    final recommended = recommendations.value;
    final reminders = entry == null
        ? null
        : ref.watch(earlierRemindersProvider(entry.entryId));
    final name = HiddenTitles.nameFor(ref, malId, switch (details?.name) {
      final name? when name.isNotEmpty => name,
      _ => entry?.name ?? '',
    });
    final hasControls = entry != null || details != null;
    void openRow(WatchOrderRow row) =>
        onOpenTitle(row.malId, entryId: row.entryId);
    final load = _loadOf(details, data.fetch);
    final loading = load == DetailsLoad.loading;
    // a title fetched for the first time stands as skeletons
    final shown =
        details ??
        (loading
            ? TitleDetails(malId: malId, name: '', isFull: false, fetchedAt: 0)
            : null);
    final note = load == DetailsLoad.loaded ? _savedNote(data.fetch) : null;
    final empty = shown == null
        ? null
        : describeEmptySections(shown, load, hidden: hidden);
    // with no name either, a phone on its side has it in the top itself: that
    // fills the screen, and the word would be under it
    final missingOnTop =
        shown == null && name.isEmpty && isPhoneOnSide(context);
    final closing = load == DetailsLoad.loaded ? empty : null;
    // the trailers only come with the full details
    final bannerUrls = fetching && !(details?.isFull ?? false)
        ? null
        : _listBannerUrls(details);

    return DetailFrame(
      title: name,
      onBack: onBack,
      // Streamer mode on an adult title shows no picture of it
      malId: hidden ? null : malId,
      bodyRead:
          (watchOrder.hasValue || watchOrder.hasError) &&
          (recommendations.hasValue || recommendations.hasError) &&
          (reminders == null || reminders.hasValue || reminders.hasError),
      bannerUrls: bannerUrls,
      status: hasControls
          ? LiveEntryControls(entry: entry, details: details, statusOnly: true)
          : null,
      more: entry == null
          ? null
          : EntryMoreKey(
              entry: entry,
              onUnlinked: () => onShowPicker(entry.entryId),
            ),
      top: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DetailTop(
            malId: malId,
            entryId: entryId,
            hidden: hidden,
            bannerUrls: bannerUrls,
            fills: shown != null || missingOnTop,
            header: name.isEmpty
                ? (fetching
                      ? const SkeletonLines()
                      : missingOnTop
                      ? _missing(load, ref)
                      : const SizedBox.shrink())
                : DetailHeader(
                    name: name,
                    otherNames: details == null || hidden
                        ? null
                        : _joinOtherNames(details),
                    details: details,
                    tag: details == null
                        ? null
                        : AiringTag.of(details, DateTime.now()),
                  ),
            controls: hasControls
                ? LiveEntryControls(
                    entry: entry,
                    details: details,
                    score: entry == null ? null : YourScore(entry: entry),
                    onUnlinked: entry == null
                        ? null
                        : () => onShowPicker(entry.entryId),
                  )
                : null,
          ),
          // the one place under the top for a line to note
          if (details != null && note != null)
            _Notice(
              note,
              onRetry: data.fetch == DetailFetch.gone
                  ? null
                  : () => _retry(ref),
            ),
          if (reminders?.value case final titles? when titles.isNotEmpty)
            DetailInset(
              top: 0,
              bottom: Tokens.space4,
              child: EarlierReminder(entryId: entry!.entryId, titles: titles),
            ),
          if (shown == null && !missingOnTop)
            DetailInset(
              top: Tokens.space5,
              bottom: Tokens.space5,
              child: _missing(load, ref),
            ),
        ],
      ),
      facts: shown == null
          ? null
          : DetailFacts(shown, load: load, hidden: hidden),
      lead: empty == null || load == DetailsLoad.loaded
          ? null
          : Padding(
              padding: const EdgeInsets.only(bottom: DetailSection.gap),
              child: MissingPanel(
                title: 'The rest has not loaded',
                text: empty,
                onRetry: load == DetailsLoad.gone ? null : () => _retry(ref),
              ),
            ),
      parts: [
        if (shown != null &&
            OverviewPart.hasAny(shown, fetching: loading, note: entry?.notes))
          DetailPart(
            'About',
            OverviewPart(
              details: shown,
              hidden: hidden,
              fetching: loading,
              note: entry?.notes,
            ),
            beforeFacts: true,
          ),
        if (order != null && order.rows.isNotEmpty)
          DetailPart(
            'Watch order',
            FranchiseSection(
              order: order,
              onOpen: openRow,
              onWrongTitle: linking == null
                  ? null
                  : (id) => linking.replaceWrongTitle(
                      id,
                      onUnlinked: () => onShowPicker(id),
                    ),
            ),
          ),
        if (details != null && details.videos.isNotEmpty && !hidden)
          DetailPart(
            'Trailers',
            TrailersPart(malId: malId, videos: details.videos),
          ),
        if (details != null && details.pictures.isNotEmpty && !hidden)
          DetailPart(
            'Pictures',
            PicturesPart(malId: malId, pictures: details.pictures),
          )
        else if (loading && !hidden)
          const DetailPart('Pictures', _WaitingSection('Pictures')),
        if (details != null && MusicPart.hasAny(details))
          DetailPart('Music', MusicPart(details: details)),
        if (shown != null && (loading || shown.hasNumbers))
          DetailPart(
            'What people think',
            StatsPart(details: shown, load: load, yours: entry?.status),
          ),
        if (recommended != null && recommended.isNotEmpty)
          DetailPart(
            'If you liked this',
            RecommendationsPart(
              titles: recommended,
              onOpen: (id) => onOpenTitle(id),
            ),
          ),
        if (details != null && details.manga.isNotEmpty && !hidden)
          DetailPart('Manga', MangaPart(titles: details.manga)),
      ],
      footer: details == null
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (closing != null) ...[
                  MissingPanel(title: 'Nothing here yet', text: closing),
                  const SizedBox(height: DetailSection.gap),
                ],
                Text(
                  'Data from MyAnimeList',
                  style: AppText.caption(Tokens.inkMuted),
                ),
              ],
            ),
    );
  }

  static String? _joinOtherNames(TitleDetails details) {
    final names = joinParts([details.otherName, details.japaneseLine]);
    return names.isEmpty ? null : names;
  }

  void _retry(WidgetRef ref) =>
      ref.read(detailPageProvider(malId, entryId: entryId).notifier).retry();

  static DetailsLoad _loadOf(TitleDetails? details, DetailFetch fetch) {
    if (details?.isFull ?? false) return DetailsLoad.loaded;
    return switch (fetch) {
      DetailFetch.running => DetailsLoad.loading,
      DetailFetch.offline => DetailsLoad.offline,
      DetailFetch.gone => DetailsLoad.gone,
      DetailFetch.idle || DetailFetch.failed => DetailsLoad.unreachable,
    };
  }

  // the line over saved details that could not be refreshed
  static String? _savedNote(DetailFetch fetch) => switch (fetch) {
    DetailFetch.offline ||
    DetailFetch.failed => 'Offline, showing saved details',
    DetailFetch.gone =>
      'MyAnimeList no longer has this page, showing saved details',
    DetailFetch.idle || DetailFetch.running => null,
  };

  // nothing saved for the title and nothing on its way
  Widget _missing(DetailsLoad load, WidgetRef ref) => switch (load) {
    DetailsLoad.gone => const MissingPanel(
      title: 'This page is gone',
      text: 'MyAnimeList no longer has this title.',
    ),
    _ => MissingPanel(
      title: 'This page has not loaded',
      text: '${load.reason}. Nothing is saved for this title yet.',
      onRetry: () => _retry(ref),
    ),
  };
}

/// A section whose content is on its way.
class _WaitingSection extends StatelessWidget {
  const _WaitingSection(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => DetailSection(
    title: title,
    child: HeldLines(
      '',
      style: AppText.paragraph(Tokens.inkSoft),
      lines: OverviewPart.lines,
      loading: true,
    ),
  );
}

class _Notice extends StatelessWidget {
  const _Notice(this.text, {this.onRetry});

  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return DetailInset(
      top: 0,
      bottom: Tokens.space4,
      child: Message(
        text,
        padding: EdgeInsets.zero,
        action: onRetry == null
            ? null
            : AppButton(
                label: 'Retry',
                kind: ButtonKind.secondary,
                onPressed: onRetry,
              ),
      ),
    );
  }
}
