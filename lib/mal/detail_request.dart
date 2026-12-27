import 'package:drift/drift.dart';
import 'package:http/http.dart' as http;

import '../data/details_database.dart';
import '../data/record_database.dart';
import 'mal_api.dart';
import 'request_gate.dart';
import 'saving_request.dart';
import 'save_details.dart';

// MAL always sends studios when asked, an empty list for none, so a saved
// title without them was fetched before they were asked for
const _listFields =
    'id,title,main_picture,alternative_titles,start_date,end_date,nsfw,'
    'media_type,status,num_episodes,average_episode_duration,start_season,'
    'broadcast,mean,num_scoring_users,genres,studios,source,rating,'
    'num_list_users';

const _pageFields = 'synopsis,rank,popularity,created_at,updated_at';

/// The MAL fields a list row, the Library's filters and the franchise scan
/// need, with each related title's format, status, start and episodes.
const shortDetailFields =
    '$_listFields,related_anime{media_type,status,start_date,num_episodes}';

/// Every MAL field a title page shows.
const fullDetailFields =
    '$shortDetailFields,$_pageFields,pictures,'
    'background,related_manga,recommendations,statistics,videos,'
    'opening_themes,ending_themes';

/// Every field MAL's search and lists can carry of a title: asking for one they ignore would clear it from a saved row.
const listFields = '$_listFields,$_pageFields';

/// The fields a search's row shows and its filters read, for the long lists:
/// MAL sends 500 titles with these in under a second (measured 2026-12-27).
const browseFields =
    'id,title,main_picture,alternative_titles,start_date,nsfw,media_type,'
    'status,num_episodes,average_episode_duration,start_season,mean,'
    'num_scoring_users,genres,studios,source,rating,num_list_users';

/// How a detail fetch went.
enum FetchOutcome {
  fetched,
  gone,
  offline,
  failed;

  bool get didFail => this == offline || this == failed;
}

/// How long a MAL page found gone waits before it is asked again.
const goneRecheck = Duration(days: 30);

/// The MAL pages found gone within the last [goneRecheck]; older ones are due
/// another look.
Future<Set<int>> readGonePages(RecordDatabase record, DateTime now) async {
  final rows = await record
      .customSelect(
        "SELECT provider_id FROM details.gone_page "
        "WHERE provider = 'mal' AND checked_at > ?",
        variables: [
          Variable.withInt(now.subtract(goneRecheck).millisecondsSinceEpoch),
        ],
      )
      .get();
  return {for (final row in rows) row.read<int>('provider_id')};
}

/// MAL airing statuses whose facts still change.
const changingStatuses = {'currently_airing', 'not_yet_aired'};

/// Sends one MAL detail request for [fields].
Future<http.Response> getDetail(
  http.Client client, {
  required String clientId,
  required int malId,
  required String fields,
}) => getMal(
  client,
  clientId: clientId,
  path: 'anime/$malId',
  query: {'fields': fields},
);

/// Fetches a title's details from MAL through the gate and saves them.
class DetailRequest extends SavingRequest {
  DetailRequest({
    required super.clientId,
    required super.client,
    required super.gate,
    required super.details,
    super.now,
  });

  Future<FetchOutcome> fetch(
    int malId, {
    required Lane lane,
    required bool full,
    bool Function()? wanted,
  }) async {
    // a full row is never swapped for a short one
    final keepFull = full || await _holdsFull(malId);
    final fields = keepFull ? fullDetailFields : shortDetailFields;
    final http.Response response;
    try {
      response = await gate.send(
        lane,
        () =>
            getDetail(client, clientId: clientId, malId: malId, fields: fields),
        wanted: wanted,
      );
    } on RequestCancelled {
      return FetchOutcome.failed;
    } on Exception {
      return FetchOutcome.offline;
    }
    final now = this.now();
    if (response.statusCode == 404) {
      await details
          .into(details.gonePage)
          .insertOnConflictUpdate(
            GonePageCompanion.insert(
              provider: 'mal',
              providerId: malId,
              checkedAt: now.millisecondsSinceEpoch,
            ),
          );
      return FetchOutcome.gone;
    }
    if (response.statusCode != 200) return FetchOutcome.failed;
    final title = _readTitle(response.bodyBytes, malId);
    // the title columns read this json, so a bad row would break every list read
    if (title == null) return FetchOutcome.failed;
    await saveDetails(
      details,
      [title],
      fields: fields,
      savedAt: now,
      isFull: keepFull,
    );
    return FetchOutcome.fetched;
  }

  Map<String, dynamic>? _readTitle(List<int> bytes, int malId) =>
      switch (readMalBody(bytes)?.json) {
        final Map<String, dynamic> title when title['id'] == malId => title,
        _ => null,
      };

  Future<bool> _holdsFull(int malId) async {
    final saved =
        await (details.select(details.detail)..where(
              (row) =>
                  row.provider.equals('mal') & row.providerId.equals(malId),
            ))
            .getSingleOrNull();
    return saved?.isFull ?? false;
  }
}
