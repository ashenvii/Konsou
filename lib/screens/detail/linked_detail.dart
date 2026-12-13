import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/detail_providers.dart';
import '../../app/library_providers.dart';
import '../../components/message.dart';
import '../../components/page_frame.dart';
import '../../components/skeleton_lines.dart';
import '../../components/text_action.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../detail/watch_order.dart';
import 'detail_band.dart';
import 'detail_frame.dart';
import 'airing_tag.dart';
import 'detail_header.dart';
import 'detail_facts.dart';
import 'detail_top.dart';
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
/// top with the user's record first and a line for anything to note, then
/// the title's facts in a column beside every part MAL gives and the
/// franchise, each part reachable from the jump bar. The rest of the user's
/// entry is edited in a sheet from ⋯.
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = detailPageProvider(malId, entryId: entryId);
    final page = ref.watch(provider);
    final data = page.value;
    if (data == null) {
      return DetailFrame(
        title: '',
        onBack: onBack,
        top: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DetailTop(
              malId: malId,
              loading: !page.hasError,
              header: page.hasError
                  ? const SizedBox.shrink()
                  : const SkeletonLines(),
              entryId: entryId,
            ),
            if (page.hasError) const _Notice('This title could not be read.'),
          ],
        ),
      );
    }

    final details = data.details;
    // a removal waiting on its toast is off the list here at once, as in the
    // Library; Undo brings the entry back
    final removing = ref.watch(libraryRemovingProvider);
    final entry = switch (data.entry) {
      final entry? when !removing.contains(entry.entryId) => entry,
      _ => null,
    };
    final fetching = data.fetch == DetailFetch.running;
    final order = ref.watch(watchOrderProvider(malId)).value;
    final linking = ref.watch(pageLinkingProvider);
    final recommended = ref.watch(recommendedTitlesProvider(malId)).value;
    final name = switch (details?.name) {
      final name? when name.isNotEmpty => name,
      _ => entry?.name ?? '',
    };
    final hasControls = entry != null || details != null;
    void openRow(WatchOrderRow row) =>
        onOpenTitle(row.malId, entryId: row.entryId);
    final note = _savedNote(data.fetch);

    return DetailFrame(
      title: name,
      onBack: onBack,
      malId: malId,
      hideCover: data.isHidden,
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
            bannerUrl: details?.pictures.firstOrNull,
            hidden: data.isHidden,
            loading: details == null && fetching,
            header: name.isEmpty
                ? (fetching ? const SkeletonLines() : const SizedBox.shrink())
                : DetailHeader(
                    name: name,
                    otherName: details?.otherName,
                    japaneseName: details?.japaneseLine,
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
          if (details != null && DetailBand.hasAny(details))
            DetailBand(details: details, toneOf: data.isHidden ? null : malId),
          // the one place under the top for a line to note; the earlier
          // seasons banner goes here too
          if (details != null && note != null)
            _Notice(
              note,
              onRetry: data.fetch == DetailFetch.gone
                  ? null
                  : () => _retry(ref),
            ),
          if (details == null)
            Padding(
              padding: PageFrame.content,
              child: _missing(data.fetch, ref),
            ),
        ],
      ),
      facts: details != null && DetailFacts.hasAny(details)
          ? DetailFacts(details)
          : null,
      parts: [
        if (details != null &&
            OverviewPart.hasAny(
              details,
              fetching: fetching,
              note: entry?.notes,
            ))
          DetailPart(
            'Overview',
            OverviewPart(
              details: details,
              hidden: data.isHidden,
              fetching: fetching,
              note: entry?.notes,
            ),
          ),
        if (order != null && order.rows.isNotEmpty)
          DetailPart(
            'Franchise',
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
        if (details != null && details.videos.isNotEmpty)
          DetailPart(
            'Trailers',
            TrailersPart(malId: malId, videos: details.videos),
          ),
        if (details != null && details.pictures.isNotEmpty && !data.isHidden)
          DetailPart(
            'Pictures',
            PicturesPart(malId: malId, pictures: details.pictures),
          ),
        if (details != null && MusicPart.hasAny(details))
          DetailPart('Music', MusicPart(details: details)),
        if (details != null && StatsPart.hasAny(details))
          DetailPart(
            'Stats',
            StatsPart(details: details, yours: entry?.status),
          ),
        if (recommended != null && recommended.isNotEmpty)
          DetailPart(
            'Recommendations',
            RecommendationsPart(
              titles: recommended,
              onOpen: (id) => onOpenTitle(id),
            ),
          ),
        if (details != null && details.manga.isNotEmpty)
          DetailPart('Manga', MangaPart(titles: details.manga)),
      ],
      footer: details == null
          ? null
          : Text(
              'Data from MyAnimeList',
              style: AppText.caption(Tokens.inkMuted),
            ),
    );
  }

  void _retry(WidgetRef ref) =>
      ref.read(detailPageProvider(malId, entryId: entryId).notifier).retry();

  // the line over saved details that could not be refreshed
  static String? _savedNote(DetailFetch fetch) => switch (fetch) {
    DetailFetch.offline ||
    DetailFetch.failed => 'Offline, showing saved details',
    DetailFetch.gone =>
      'MyAnimeList no longer has this page, showing saved details',
    DetailFetch.idle || DetailFetch.running => null,
  };

  // nothing saved for the title
  Widget _missing(DetailFetch fetch, WidgetRef ref) => switch (fetch) {
    DetailFetch.running => const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SkeletonLines(),
        SizedBox(height: Tokens.space4),
        SkeletonLines(),
      ],
    ),
    DetailFetch.gone => const _Notice(
      'MyAnimeList no longer has this page.',
      inset: false,
    ),
    DetailFetch.idle || DetailFetch.offline || DetailFetch.failed => _Notice(
      "Can't reach MyAnimeList.",
      onRetry: () => _retry(ref),
      inset: false,
    ),
  };
}

class _Notice extends StatelessWidget {
  const _Notice(this.text, {this.onRetry, this.inset = true});

  final String text;
  final VoidCallback? onRetry;

  /// Off when the parent already keeps the page's side space.
  final bool inset;

  @override
  Widget build(BuildContext context) {
    return Message(
      text,
      padding: inset
          ? PageFrame.content.copyWith(top: Tokens.space4, bottom: 0)
          : const EdgeInsets.only(bottom: Tokens.space5),
      action: onRetry == null
          ? null
          : TextAction(label: 'Retry', onPressed: onRetry),
    );
  }
}
