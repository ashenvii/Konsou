import 'dart:math' show min;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/discover_providers.dart';
import '../../components/choice_key.dart';
import '../../components/foot_room.dart';
import '../../components/new_day.dart';
import '../../components/page_frame.dart';
import '../../components/smooth_scroll.dart';
import '../../components/touch_target.dart';
import '../../design/tokens.dart';
import '../../library/quick_search.dart';
import '../../library/search_filter.dart';
import 'list_note.dart';
import 'rank_row.dart';

/// Discover's Top 10: the first ten of one of MAL's ranked lists, yours among
/// them, in two columns where there is the room.
class TopTab extends ConsumerStatefulWidget {
  const TopTab({super.key, required this.onOpen});

  final ValueChanged<QuickRow> onOpen;

  @override
  ConsumerState<TopTab> createState() => _TopTabState();
}

class _TopTabState extends ConsumerState<TopTab> with NewDay<TopTab> {
  static const _count = 10;

  // the least width two columns of rows read well at, with ordinary text
  static const _twoColumns = 840.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refresh(ref.read(topListChoiceProvider));
    });
  }

  @override
  void onNewDay() => _refresh(ref.read(topListChoiceProvider));

  static MalListProvider _listOf(TopList list) =>
      malListProvider(RankedSource(list.ranking));

  void _refresh(TopList list) => ref.read(_listOf(list).notifier).refresh();

  @override
  Widget build(BuildContext context) {
    final choice = ref.watch(topListChoiceProvider);
    final list = ref.watch(_listOf(choice));
    final rows = list.rows;
    final count = min(_count, rows?.length ?? _count);
    Widget buildRow(int index) => RankRow(
      key: ValueKey((choice, index)),
      place: index + 1,
      row: rows?[index],
      onOpen: widget.onOpen,
    );
    final chips = Padding(
      padding: const EdgeInsets.fromLTRB(
        PageFrame.edge,
        Tokens.space2,
        PageFrame.edge,
        Tokens.space3,
      ),
      child: Wrap(
        spacing: Tokens.space2,
        children: [
          for (final top in TopList.values)
            ChoiceKey.chip(
              label: top.label,
              on: top == choice,
              onPressed: () {
                ref.read(topListChoiceProvider.notifier).pick(top);
                _refresh(top);
              },
            ),
        ],
      ),
    );
    return LayoutBuilder(
      builder: (context, room) {
        final two =
            room.maxWidth >=
            MediaQuery.textScalerOf(context).scale(_twoColumns);
        final half = (count / 2).ceil();
        return SmoothScroll(
          restart: choice,
          builder: (context, scroll) => ListView(
            controller: scroll,
            padding: EdgeInsets.only(
              bottom: Tokens.space4 + FootRoom.of(context),
            ),
            children: [
              chips,
              if (list.failed)
                ListNote(
                  fetchedAt: list.fetchedAt,
                  onRetry: () => _refresh(choice),
                ),
              if (rows != null || !list.failed)
                if (two)
                  for (var i = 0; i < half; i++)
                    Row(
                      children: [
                        Expanded(child: buildRow(i)),
                        const SizedBox(width: Tokens.space5),
                        Expanded(
                          child: i + half < count
                              ? buildRow(i + half)
                              : const SizedBox.shrink(),
                        ),
                      ],
                    )
                else
                  for (var i = 0; i < count; i++) buildRow(i),
              SizedBox(height: TouchTarget.active ? 0 : Tokens.space2),
            ],
          ),
        );
      },
    );
  }
}
