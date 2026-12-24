import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/providers.dart';
import '../components/app_menu.dart';
import '../components/app_sheet.dart';
import '../components/date_field.dart';
import '../components/star_rating.dart';
import '../components/status_menu_entries.dart';
import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../detail/provider_page.dart';
import '../detail/recommended_titles.dart';
import '../detail/strip_title.dart';
import '../detail/missing_info.dart';
import '../detail/title_details.dart';
import '../detail/watch_order.dart';
import '../library/entry_status.dart';
import '../library/row_labels.dart';
import '../screens/detail/airing_tag.dart';
import '../screens/detail/detail_header.dart';
import '../screens/detail/missing_panel.dart';
import '../screens/detail/detail_band.dart';
import '../screens/detail/detail_top.dart';
import '../screens/detail/entry_controls.dart';
import '../screens/detail/jump_bar.dart';
import '../detail/theme_song.dart';
import '../screens/detail/detail_facts.dart';
import '../screens/detail/music_part.dart';
import '../screens/detail/overview_part.dart';
import '../screens/detail/stats_part.dart';
import '../screens/detail/page_picker.dart';
import '../screens/detail/recommendations_part.dart';
import '../screens/detail/franchise_section.dart';

const _sparseDetails = TitleDetails(
  malId: 1,
  name: 'Kaze no Todoku Machi',
  isFull: true,
  fetchedAt: 0,
  airingStatus: 'finished_airing',
  popularity: 14208,
  scoredBy: 21,
);

/// Sample title details the gallery draws with.
const sampleDetails = TitleDetails(
  malId: 52991,
  name: 'Sousou no Frieren',
  otherName: 'Frieren: Beyond Journey\'s End',
  englishName: 'Frieren: Beyond Journey\'s End',
  japaneseName: '葬送のフリーレン',
  synonyms: ['Frieren at the Funeral', 'Journey\'s End'],
  isFull: true,
  fetchedAt: 0,
  mediaType: 'tv',
  airingStatus: 'finished_airing',
  episodes: 28,
  startDate: '2023-09-29',
  endDate: '2024-03-22',
  season: 'fall',
  seasonYear: 2023,
  broadcastDay: 'friday',
  broadcastTime: '23:00',
  secondsPerEpisode: 1560,
  source: 'manga',
  rating: 'pg_13',
  studios: ['Madhouse'],
  genres: ['Adventure', 'Drama', 'Fantasy'],
  score: 9.3,
  rank: 1,
  popularity: 232,
  listUsers: 1100000,
  listCounts: ListCounts(
    watching: 180000,
    completed: 620000,
    onHold: 22000,
    dropped: 9000,
    planned: 270000,
  ),
  scoredBy: 950000,
  // made-up songs and links, so the repo carries no MAL text
  openings: [
    ThemeSong(
      number: '1',
      name: 'Morning Road',
      nativeName: '朝の道',
      artist: 'Paper Lanterns',
      episodes: 'eps 1-16',
    ),
    ThemeSong(
      number: '2',
      name: 'Long Winter',
      artist: 'Mira',
      episodes: 'eps 17-28',
    ),
  ],
  endings: [
    ThemeSong(
      number: '1',
      name: 'Small Hours',
      artist: 'Mira',
      episodes: 'eps 1-28',
    ),
  ],
  pictures: [
    'https://example.com/one.jpg',
    'https://example.com/two.jpg',
    'https://example.com/three.jpg',
  ],
);

/// Sample watch order the gallery draws with.
final sampleWatchOrder = WatchOrder([
  const WatchOrderRow(
    malId: 1,
    name: 'Sousou no Frieren',
    isExtra: false,
    isOpenTitle: true,
    mediaType: 'tv',
    startDate: '2023-09-29',
    episodes: 28,
    malScore: 9.29,
    entryId: 'a',
    status: EntryStatus.watching,
    episodesWatched: 4,
  ),
  const WatchOrderRow(
    malId: 2,
    name: 'Sousou no Frieren: Marumaru no Mahou',
    isExtra: true,
    mediaType: 'ona',
    startDate: '2024-01-12',
    episodes: 12,
    malScore: 7.81,
    entryId: 'b',
    status: EntryStatus.completed,
    episodesWatched: 12,
  ),
  const WatchOrderRow(
    malId: 3,
    name: 'Sousou no Frieren Season 2',
    isExtra: false,
    isNotAired: true,
    mediaType: 'tv',
    startDate: '2026-01-16',
  ),
  const WatchOrderRow(
    malId: 4,
    name: '',
    isExtra: true,
    isLoadingDetails: true,
    mediaType: 'special',
  ),
]);

/// Recommendations as the strip cards draw them: one on the list, one airing
/// and one finished off the list.
const sampleRecommended = [
  RecommendedTitle(
    title: StripTitle(
      malId: 11,
      name: 'Mushoku Tensei: Jobless Reincarnation',
      mediaType: 'tv',
      startDate: '2021-01-11',
      episodes: 11,
      malScore: 8.36,
      entryId: 'c',
      status: EntryStatus.completed,
      episodesWatched: 11,
    ),
    note: '412 users',
  ),
  RecommendedTitle(
    title: StripTitle(
      malId: 12,
      name: 'Dungeon Meshi',
      mediaType: 'tv',
      startDate: '2024-01-04',
      episodes: 24,
      malScore: 8.6,
      airedEpisodes: 8,
    ),
    note: '96 users',
  ),
  RecommendedTitle(
    title: StripTitle(
      malId: 13,
      name: 'Mahoutsukai no Yome',
      mediaType: 'tv',
      startDate: '2017-10-08',
      episodes: 24,
      malScore: 8.07,
    ),
    note: '12 users',
  ),
];

const _suggestions = [
  ProviderPage(
    malId: 52991,
    name: 'Sousou no Frieren',
    mediaType: 'tv',
    startDate: '2023-09-29',
    episodes: 28,
  ),
  ProviderPage(
    malId: 59978,
    name: 'Sousou no Frieren 2nd Season',
    mediaType: 'tv',
    startDate: '2026-01-16',
  ),
  ProviderPage(
    malId: 56805,
    name: 'Sousou no Frieren: Marumaru no Mahou',
    mediaType: 'ona',
    startDate: '2024-01-12',
    episodes: 12,
  ),
];

List<MenuEntry> _statusEntries() =>
    buildStatusMenuEntries(current: EntryStatus.watching, onPick: (_) {});

/// The Detail page's parts as the page will draw them: the jump bar in both
/// states, the top, the rating and date controls, the entry controls in each
/// state, the watch order strip, the page picker and the overview info.
class DetailPartsSection extends StatefulWidget {
  const DetailPartsSection({super.key});

  @override
  State<DetailPartsSection> createState() => _DetailPartsSectionState();
}

class _DetailPartsSectionState extends State<DetailPartsSection> {
  int? _score = 8;
  DateTime? _started = DateTime(2023, 10, 6);
  int _watched = 4;

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(top: Tokens.space4, bottom: Tokens.space2),
    child: Text(text, style: AppText.caption(Tokens.inkMuted)),
  );

  @override
  Widget build(BuildContext context) {
    // the page is built for a desktop window; on a narrow screen the gallery
    // scrolls it sideways instead of squeezing it
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: constraints.maxWidth < _stageWidth
              ? _stageWidth
              : constraints.maxWidth,
          child: _page(),
        ),
      ),
    );
  }

  static const _stageWidth = 760.0;

  Widget _controls(int watched, int? total) => EntryControls(
    statusEntries: _statusEntries(),
    status: EntryStatus.watching,
    watched: watched,
    total: total,
    onMinus: (by) => setState(() => _watched = (_watched - by).clamp(0, 28)),
    onPlus: (by) => setState(() => _watched = (_watched + by).clamp(0, 28)),
    onSetEpisodes: (count) => setState(() => _watched = count.clamp(0, 28)),
  );

  Widget _page() {
    return ProviderScope(
      overrides: [coverStoreProvider.overrideWithValue(null)],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _label('Jump bar, under the top and stuck at the top'),
          for (final stuck in [false, true]) ...[
            JumpBar(
              title: sampleDetails.name,
              labels: const [
                'About',
                'Watch order',
                'Trailers',
                'Pictures',
                'Music',
                'What people think',
                'If you liked this',
                'Your entry',
              ],
              active: stuck ? 2 : 0,
              stuck: stuck,
              onJump: (_) {},
              onBack: () {},
              onTop: () {},
              malId: sampleDetails.malId,
              status: EntryControls(
                statusEntries: _statusEntries(),
                status: EntryStatus.watching,
                statusOnly: true,
              ),
            ),
            const SizedBox(height: Tokens.space3),
          ],
          _label('Top: picture, title, facts and controls'),
          DetailTop(
            malId: sampleDetails.malId,
            header: DetailHeader(
              name: sampleDetails.name,
              otherNames: joinParts([
                sampleDetails.otherName,
                sampleDetails.japaneseLine,
              ]),
              details: sampleDetails,
              tag: const AiringTag(rest: 'EP 8 · NEXT IN 3 DAYS'),
            ),
            controls: _controls(_watched, 28),
          ),
          _label('Band: MAL score, rank, popularity, finish rate'),
          const DetailBand(details: sampleDetails),
          _label('Band and panel: a title with little on MyAnimeList'),
          const DetailBand(details: _sparseDetails),
          const SizedBox(height: Tokens.space3),
          MissingPanel(
            title: 'Nothing here yet',
            text:
                describeEmptySections(
                  _sparseDetails,
                  DetailsLoad.loaded,
                  hidden: false,
                ) ??
                '',
          ),
          _label('Facts column'),
          const SizedBox(
            width: Tokens.detailFactsWidth,
            child: DetailFacts(sampleDetails),
          ),
          _label('Star rating and date field'),
          Row(
            children: [
              StarRating(
                value: _score,
                onChanged: (v) => setState(() => _score = v),
                labelFor: (score) => 'Rate $score',
                clearLabel: 'Clear',
              ),
              const SizedBox(width: Tokens.space5),
              DateField(
                value: _started,
                onChanged: (v) => setState(() => _started = v),
              ),
            ],
          ),
          _label('Entry controls: 1000 episodes, no total, off the list'),
          _controls(4, 1000),
          const SizedBox(height: Tokens.space3),
          _controls(4, null),
          const SizedBox(height: Tokens.space3),
          EntryControls(statusEntries: _statusEntries()),
          _label('Watch order'),
          FranchiseSection(order: sampleWatchOrder, onOpen: (_) {}),
          _label('If you liked this'),
          RecommendationsPart(titles: sampleRecommended, onOpen: (_) {}),
          _label('Page picker'),
          PagePicker(
            suggestions: _suggestions,
            onPick: (_) {},
            onNone: () {},
            onSearch: (_) {},
          ),
          _label('About'),
          const OverviewPart(
            details: sampleDetails,
            hidden: false,
            fetching: false,
          ),
          _label('Sheet, as Your entry opens in'),
          SizedBox(
            width: Tokens.sheetWidth,
            child: SheetPanel(
              title: 'Your entry',
              onCancel: () {},
              onDone: () {},
              child: Text(
                'Started, the note, finished watches and the ways out',
                style: AppText.paragraph(Tokens.inkSoft),
              ),
            ),
          ),
          _label('What people think'),
          const StatsPart(details: sampleDetails, yours: EntryStatus.watching),
          _label('Music'),
          const MusicPart(details: sampleDetails),
        ],
      ),
    );
  }
}
