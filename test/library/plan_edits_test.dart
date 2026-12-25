import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/library/entry_edits.dart';
import 'package:konsou/library/entry_status.dart';

EntryFacts facts({
  EntryStatus status = EntryStatus.watching,
  int episodes = 5,
  int? total = 12,
  int? aired,
  String? airing = 'finished_airing',
}) => (
  status: status,
  episodes: episodes,
  total: total,
  aired: aired,
  airing: airing,
);

void main() {
  group('planEpisodes', () {
    test('steps the count', () {
      final plan = planEpisodes(facts(), 6);
      expect(plan.episodes, 6);
      expect(plan.status, EntryStatus.watching);
      expect(plan.result, EditResult.done);
    });

    test('holds the count between none and the total', () {
      expect(planEpisodes(facts(), -3).episodes, 0);
      expect(planEpisodes(facts(episodes: 11), 40).episodes, 12);
    });

    test('reaching the total finishes the title', () {
      final plan = planEpisodes(facts(episodes: 11), 12);
      expect(plan.status, EntryStatus.completed);
      expect(plan.result, EditResult.done);
    });

    test('a title still airing takes the count but is not finished', () {
      final plan = planEpisodes(
        facts(episodes: 11, airing: 'currently_airing'),
        12,
      );
      expect(plan.episodes, 12);
      expect(plan.status, EntryStatus.watching);
      expect(plan.result, EditResult.stillAiring);
    });

    test('a first night can have several episodes', () {
      final plan = planEpisodes(
        facts(episodes: 0, aired: 1, airing: 'currently_airing'),
        4,
      );
      expect(plan.episodes, 4);
      expect(plan.status, EntryStatus.watching);
      expect(plan.result, EditResult.done);
    });

    test('nothing counts before the first broadcast', () {
      final plan = planEpisodes(
        facts(episodes: 0, aired: 0, airing: 'currently_airing'),
        1,
      );
      expect(plan.episodes, 0);
      expect(plan.result, EditResult.notAiredYet);
    });

    test('a title not being watched is refused', () {
      final plan = planEpisodes(facts(status: EntryStatus.planned), 6);
      expect(plan.episodes, 5);
      expect(plan.result, EditResult.notWatching);
    });
  });

  group('planStatus', () {
    test('finishing fills the count', () {
      final plan = planStatus(facts(), EntryStatus.completed);
      expect(plan.status, EntryStatus.completed);
      expect(plan.episodes, 12);
    });

    test('finishing with no total keeps the count', () {
      final plan = planStatus(facts(total: null), EntryStatus.completed);
      expect(plan.episodes, 5);
    });

    test('a finished title set to Rewatching starts from none', () {
      final plan = planStatus(
        facts(status: EntryStatus.completed, episodes: 12),
        EntryStatus.rewatching,
      );
      expect(plan.status, EntryStatus.rewatching);
      expect(plan.episodes, 0);
    });

    test('any other status keeps the count', () {
      final plan = planStatus(facts(), EntryStatus.onHold);
      expect(plan.status, EntryStatus.onHold);
      expect(plan.episodes, 5);
    });

    test('a status the airing forbids is refused', () {
      final plan = planStatus(
        facts(airing: 'currently_airing'),
        EntryStatus.completed,
      );
      expect(plan.status, EntryStatus.watching);
      expect(plan.result, EditResult.stillAiring);
    });
  });
}
