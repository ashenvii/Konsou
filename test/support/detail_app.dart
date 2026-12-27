import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/picture_crop.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:go_router/go_router.dart';
import 'package:konsou/app/detail_providers.dart';
import 'package:konsou/app/entry_actions.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/routes.dart';
import 'package:konsou/app/shown_entries.dart';
import 'package:konsou/app/sync_account.dart';
import 'package:konsou/design/timings.dart';
import 'package:konsou/detail/title_details.dart';
import 'package:konsou/detail/title_entry.dart';
import 'package:konsou/detail/recommended_titles.dart';
import 'package:konsou/detail/watch_order.dart';
import 'package:konsou/gallery/detail_parts_section.dart';
import 'package:konsou/library/earlier_titles.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_row.dart';
import 'package:konsou/main.dart';

const frierenId = 52991;

/// Pumps [app] on a fresh router, lets the window settle, then pushes [path].
/// Returns the router; the test pumps on until the page is drawn.
Future<GoRouter> pushInApp(
  WidgetTester tester,
  String path,
  Widget Function(GoRouter router) app, {
  Widget? scene,
}) async {
  final router = buildRouter(scene: scene);
  addTearDown(router.dispose);
  await tester.pumpWidget(app(router));
  await tester.pump(Timings.windowRestoreSettle);
  router.push(path);
  return router;
}

const sampleSynopsis =
    'During their decade-long quest to defeat the Demon King, the members of '
    'the hero\'s party forge bonds through adventures and battles, creating '
    'unforgettable precious memories for most of them.\n\n'
    'However, the time that Frieren spends with her comrades is equivalent to '
    'merely a fraction of her life, which has lasted over a thousand years.';

/// The gallery's sample title with the prose the Overview shows.
/// [airingStatus] and [startDate] stand in for the sample's own, for a title
/// still on the air, and [name] and [otherName] for a long one.
TitleDetails frierenDetails({
  String? name,
  String? otherName,
  String? airingStatus,
  String? startDate,
  List<TitleVideo> videos = const [],
  List<LinkedTitle> recommendations = const [],
}) => TitleDetails(
  malId: frierenId,
  name: name ?? sampleDetails.name,
  otherName: otherName ?? sampleDetails.otherName,
  englishName: sampleDetails.englishName,
  japaneseName: sampleDetails.japaneseName,
  synonyms: sampleDetails.synonyms,
  isFull: true,
  fetchedAt: 0,
  mediaType: sampleDetails.mediaType,
  airingStatus: airingStatus ?? sampleDetails.airingStatus,
  episodes: sampleDetails.episodes,
  startDate: startDate ?? sampleDetails.startDate,
  endDate: sampleDetails.endDate,
  season: sampleDetails.season,
  seasonYear: sampleDetails.seasonYear,
  broadcastDay: sampleDetails.broadcastDay,
  broadcastTime: sampleDetails.broadcastTime,
  secondsPerEpisode: sampleDetails.secondsPerEpisode,
  source: sampleDetails.source,
  rating: sampleDetails.rating,
  studios: sampleDetails.studios,
  genres: sampleDetails.genres,
  synopsis: sampleSynopsis,
  background:
      'Sousou no Frieren was released on Blu-ray and DVD in seven '
      'volumes from January 24, 2024, to July 17, 2024.',
  score: sampleDetails.score,
  rank: sampleDetails.rank,
  popularity: sampleDetails.popularity,
  listUsers: sampleDetails.listUsers,
  listCounts: sampleDetails.listCounts,
  scoredBy: sampleDetails.scoredBy,
  openings: sampleDetails.openings,
  endings: sampleDetails.endings,
  pictures: sampleDetails.pictures,
  videos: videos,
  recommendations: recommendations,
);

final frierenEntry = TitleEntry(
  entryId: 'a',
  status: EntryStatus.watching,
  episodesWatched: 4,
  malId: frierenId,
  score: 8,
  notes: 'Watch with the dub next time.',
  startedAt: DateTime(2023, 10, 6).millisecondsSinceEpoch,
  finishedWatches: const [],
);

const notLinkedEntry = TitleEntry(
  entryId: 'n',
  status: EntryStatus.planned,
  episodesWatched: 0,
  finishedWatches: [],
  name: 'Scott Pilgrim Takes Off',
);

/// The app with the Detail page's providers answered from memory: the title
/// page of [frierenId] shows [page], a future while it is still being read,
/// and the entry `n` is not linked. [order], a future while it is read, is
/// the franchise. Entry edits go to [actions] when given;
/// [cover], a large cover file read as [coverLook], lights the top. The
/// Library under it lists [rows]. [hidden] is Streamer mode on an adult title.
Widget detailApp(
  GoRouter router, {
  FutureOr<DetailPageData>? page,
  FutureOr<WatchOrder> order = const WatchOrder([]),
  EntryActions? actions,
  File? cover,
  PictureLook? coverLook,
  List<LibraryRow> rows = const [],
  List<EarlierTitle> reminders = const [],
  bool hidden = false,
}) => ProviderScope(
  overrides: [
    syncAccountProvider.overrideWithValue(null),
    ...buildDetailOverrides(
      page: page,
      order: order,
      actions: actions,
      cover: cover,
      coverLook: coverLook,
      reminders: reminders,
      hidden: hidden,
    ),
    libraryRowsProvider.overrideWith((ref) async => rows),
    coverStoreProvider.overrideWithValue(null),
  ],
  child: KonsouApp(router: router),
);

/// The Detail page's providers as [detailApp] answers them. [recommended] is
/// what stands under "If you liked this".
List<Override> buildDetailOverrides({
  FutureOr<DetailPageData>? page,
  FutureOr<WatchOrder> order = const WatchOrder([]),
  EntryActions? actions,
  File? cover,
  PictureLook? coverLook,
  List<EarlierTitle> reminders = const [],
  List<RecommendedTitle> recommended = const [],
  bool hidden = false,
}) => [
  hiddenTitlesProvider.overrideWithBuild(
    (ref, notifier) => {if (hidden) frierenId},
  ),
  if (cover != null) ...[
    largeCoverProvider(frierenId).overrideWith((ref) async => cover),
    pictureLookProvider(cover.path).overrideWith((ref) async => coverLook),
  ],
  if (actions != null) entryActionsProvider.overrideWithValue(actions),
  // never read here, so the page's own entry shows
  shownEntryProvider.overrideWithBuild(
    (ref, notifier) => Completer<ShownEntries>().future,
  ),
  pageLinkingProvider.overrideWithValue(null),
  detailPageProvider(frierenId).overrideWithBuild(
    (ref, notifier) => page ?? DetailPageData(details: frierenDetails()),
  ),
  watchOrderProvider(frierenId).overrideWith((ref) async => order),
  recommendedTitlesProvider(frierenId).overrideWith((ref) async => recommended),
  earlierRemindersProvider(frierenEntry.entryId)
      .overrideWith((ref) async => reminders),
  notLinkedPageProvider('n').overrideWith(
    (ref) async => const NotLinkedPage(entry: notLinkedEntry, suggestions: []),
  ),
];
