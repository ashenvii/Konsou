import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/quick_search_providers.dart';
import 'package:konsou/library/library_filter.dart';
import 'package:konsou/library/search_filter.dart';
import 'package:konsou/screens/search/search_filters.dart';

import 'support/phone_app.dart';
import 'support/render_png.dart';
import 'support/search_rows.dart';

const _none = LibraryFilter();
final _movies = QuickFilter.movie.press(_none);
final _mine = QuickFilter.mine.press(_none);
final _action = _none
    .withPicked(FilterField.genre, {'Action', 'Sci-Fi'})
    .withPicked(FilterField.list, {notOnYourList});

typedef _Shot = ({String typed, LibraryFilter filter, bool found, bool large});

/// Renders a phone's search: recent titles, results, a filter, nothing found,
/// large text. Does nothing in `check`. Set KONSOU_SHOTS to an output folder
/// and run this file.
void main() {
  final folder = Platform.environment['KONSOU_SHOTS'];

  const sizes = {
    'up': (Size(360, 805), EdgeInsets.only(top: 28, bottom: 16)),
    'side': (Size(805, 360), EdgeInsets.only(left: 28, top: 24, bottom: 16)),
    'small': (Size(568, 320), EdgeInsets.only(top: 24)),
  };

  final states = <String, _Shot>{
    'recent': (typed: '', filter: _none, found: true, large: false),
    'typed': (typed: 'to', filter: _none, found: true, large: false),
    'movie': (typed: 'to', filter: _movies, found: true, large: false),
    'browse': (typed: '', filter: _action, found: true, large: false),
    'none': (typed: 'to', filter: _mine, found: false, large: false),
    'large': (typed: 'to', filter: _none, found: true, large: true),
  };

  for (final MapEntry(key: way, value: (size, bars)) in sizes.entries) {
    for (final MapEntry(key: name, value: state) in states.entries) {
      testWidgets('render $name $way', (tester) async {
        final app = await pumpPhoneApp(
          tester,
          size: size,
          bars: bars,
          recent: searchRows.take(5).toList(),
          found: state.found ? searchRows : const [],
          textScale: state.large ? 2 : 1,
        );
        final search = app.container.read(quickSearchProvider.notifier);
        await search.open();
        await tester.pump();
        if (state.typed.isNotEmpty) {
          await tester.enterText(find.byType(EditableText), state.typed);
        }
        search.setFilter(state.filter);
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 400));
        }
        await capturePng(tester, app.shot, '$folder/search_${name}_$way.png');
        if (name == 'browse' || name == 'large') {
          await tester.tap(find.byType(SearchFilterKey));
          for (var i = 0; i < 4; i++) {
            await tester.pump(const Duration(milliseconds: 400));
          }
          await capturePng(
            tester,
            app.shot,
            '$folder/search_${name}_filters_$way.png',
          );
        }
        await tester.pumpWidget(const SizedBox.shrink());
      }, skip: folder == null);
    }
  }
}
