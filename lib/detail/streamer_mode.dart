import 'package:drift/drift.dart';

import '../data/databases.dart';

/// Setting key for streamer mode.
const streamerModeKey = 'streamer_mode';

/// What stands where a hidden title's name would be.
const hiddenTitleName = 'Hidden title';

/// A title's [name] as it may be shown: [hiddenTitleName] when it is [hidden],
/// and nothing while that is not read yet (null).
String formatShownName(String name, {required bool? hidden}) =>
    switch (hidden) {
      true => hiddenTitleName,
      false => name,
      null => '',
    };

/// MAL marks titles white, gray (may be unsafe) or black. Gray is hidden too.
const adultMarks = {'gray', 'black'};

/// The MAL ids of the titles Streamer mode hides, null while it is off. A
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
              detail.provider.equals('mal') & detail.nsfw.isIn(adultMarks),
            ))
          .get();
  return {for (final row in rows) row.read(id)!};
}
