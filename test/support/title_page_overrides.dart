import 'package:flutter_riverpod/misc.dart';
import 'package:konsou/app/detail_providers.dart';
import 'package:konsou/detail/title_details.dart';
import 'package:konsou/detail/watch_order.dart';

/// Title 7's page with nothing but its name, read from nowhere.
List<Override> buildTitlePageOverrides() => [
  detailPageProvider(7).overrideWithBuild(
    (ref, notifier) => const DetailPageData(
      details: TitleDetails(
        malId: 7,
        name: 'Sousou no Frieren',
        isFull: true,
        fetchedAt: 1,
      ),
    ),
  ),
  watchOrderProvider(7).overrideWith((ref) async => const WatchOrder([])),
  pageLinkingProvider.overrideWithValue(null),
];
