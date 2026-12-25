import 'package:drift/drift.dart';

import '../data/databases.dart';

/// Setting key for streamer mode.
const streamerModeKey = 'streamer_mode';

/// The MAL ids of the titles Streamer mode hides, null while it is off. MAL
/// marks titles white, gray (may be unsafe) or black; gray is hidden too, and a
/// title with no details saved is not known to be adult yet.
Future<Set<int>?> readHiddenTitles(Databases databases) async {
  if (await databases.record.readSetting(streamerModeKey) != 'true') {
    return null;
  }
  final detail = databases.details.detail;
  final id = detail.providerId;
  final rows =
      await (databases.details.selectOnly(detail)
            ..addColumns([id])
            ..where(
              detail.provider.equals('mal') &
                  detail.nsfw.isIn(const ['gray', 'black']),
            ))
          .get();
  return {for (final row in rows) row.read(id)!};
}
