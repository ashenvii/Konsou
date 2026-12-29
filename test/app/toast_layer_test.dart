import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/entry_actions.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/app/toast_host.dart';
import 'package:konsou/app/toast_layer.dart';
import 'package:konsou/components/app_checkbox.dart';
import 'package:konsou/components/back_guard.dart';
import 'package:konsou/components/earlier_review.dart';
import 'package:konsou/components/star_rating.dart';
import 'package:konsou/components/toast_timer.dart';
import 'package:konsou/components/toast_view.dart';
import 'package:konsou/components/touch_target.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/library/earlier_titles.dart';
import 'package:konsou/library/entry_status.dart';

import '../support/render_png.dart' show loadAppFonts;
import '../support/semantics_spy.dart';
import '../support/semantics_tree.dart';
import '../support/pump_widget.dart';

class FakeActions implements EntryActions {
  final calls = <String>[];

  /// The score saves that fail, by their place among the calls.
  final failingCalls = <int>{};

  /// Score saves wait for this, when set, before they answer.
  Completer<void>? holdScores;

  @override
  Future<void> rate(
    String entryId,
    int? score, {
    bool quietFailure = false,
  }) async {
    final call = calls.length;
    calls.add('rate $entryId $score${quietFailure ? ' quiet' : ''}');
    await holdScores?.future;
    if (failingCalls.contains(call)) throw StateError('disk full');
  }

  @override
  Future<void> acceptReview(
    ReviewOffer offer,
    List<EarlierTitle> chosen, {
    EntryStatus status = EntryStatus.completed,
  }) async =>
      calls.add('mark ${chosen.map((t) => t.malId).join(',')} ${status.value}');

  @override
  Future<void> notNow(ReviewOffer offer) async => calls.add('not now');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _titles = [
  EarlierTitle(malId: 1, name: 'First Season', isExtra: false, mediaType: 'tv'),
  EarlierTitle(
    malId: 2,
    name: 'Second Season',
    isExtra: false,
    startDate: '2020-04-01',
  ),
  EarlierTitle(malId: 10, name: 'The Movie', isExtra: true),
];

/// A finished title's toast offering its earlier titles for review.
ToastMessage _offer({void Function()? onMissed}) => ToastMessage(
  'Completed',
  review: const ReviewOffer(entryId: 'e9', titles: _titles),
  rateEntryId: 'e9',
  onMissed: onMissed,
);

/// A widget test that closes any toast left showing, so no timer is left
/// pending, and that has semantics on so labels can be found.
void testToast(String name, Future<void> Function(WidgetTester tester) body) {
  testWidgets(name, (tester) async {
    final semantics = tester.ensureSemantics();
    await body(tester);
    final scope = tester
        .element(find.byType(Overlay))
        .findAncestorWidgetOfExactType<UncontrolledProviderScope>();
    scope?.container.read(toastHostProvider.notifier).dismiss();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    semantics.dispose();
  });
}

void main() {
  SemanticsSpyBinding();
  late FakeActions actions;
  late ProviderContainer container;

  setUp(() {
    actions = FakeActions();
    container = ProviderContainer(
      overrides: [entryActionsProvider.overrideWithValue(actions)],
    );
    addTearDown(container.dispose);
  });

  // [behind] stands for the page under the toast
  Future<void> pumpLayer(WidgetTester tester, {Widget? behind}) async {
    // the real fonts, since the stars and the button share one row
    await loadAppFonts();
    setWindow(tester, const Size(900, 700));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Overlay(
            initialEntries: [
              OverlayEntry(
                builder: (_) => behind == null
                    ? const ToastLayer()
                    : Stack(
                        children: [
                          behind,
                          const Positioned.fill(child: ToastLayer()),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // the fade out, after which the toast is gone
  Future<void> expectGone(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(ToastView), findsNothing);
  }

  Future<void> openReview(WidgetTester tester) async {
    await tester.tap(find.text('Review'));
    await tester.pump();
    await tester.pump();
  }

  ToastHost host() => container.read(toastHostProvider.notifier);

  testToast('nothing shows until a toast is shown', (tester) async {
    await pumpLayer(tester);
    await expectGone(tester);
  });

  testToast('a toast sits at the bottom centre, 16 up, at most 480 wide', (
    tester,
  ) async {
    await pumpLayer(tester);
    host().show(ToastMessage('Completed'));
    await tester.pump();
    final box = tester.getRect(find.byType(ToastView));
    expect(box.bottom, 700 - Tokens.space4);
    expect(box.center.dx, 450);
    expect(box.width, lessThanOrEqualTo(Tokens.toastMaxWidth));
    host().show(ToastMessage('x ' * 400));
    await tester.pump();
    expect(tester.getRect(find.byType(ToastView)).width, Tokens.toastMaxWidth);
  });

  testToast('the X closes it', (tester) async {
    await pumpLayer(tester);
    host().show(ToastMessage('Completed'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pump();
    await expectGone(tester);
  });

  testToast('Undo runs the undo and closes the toast', (tester) async {
    await pumpLayer(tester);
    var undone = false;
    host().show(ToastMessage('Marked', undo: () async => undone = true));
    await tester.pump();
    await tester.tap(find.text('Undo'));
    await tester.pump();
    expect(undone, isTrue);
    await expectGone(tester);
  });

  testToast('a toast without an undo has no Undo button', (tester) async {
    await pumpLayer(tester);
    host().show(ToastMessage('It has not aired yet.'));
    await tester.pump();
    expect(find.text('Undo'), findsNothing);
  });

  testToast('a toast goes after 4 seconds, 6 with an action', (tester) async {
    await pumpLayer(tester);
    host().show(ToastMessage('Not aired yet'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 3900));
    expect(find.byType(ToastView), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 200));
    await expectGone(tester);
    host().show(ToastMessage('Completed', undo: () async {}));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 5900));
    expect(find.byType(ToastView), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 200));
    await expectGone(tester);
  });

  testToast('the pointer pauses the time and leaving carries on from there', (
    tester,
  ) async {
    await pumpLayer(tester);
    host().show(ToastMessage('Completed'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: tester.getCenter(find.byType(ToastView)));
    await tester.pump();
    expect(container.read(toastHostProvider).pointerOver, isTrue);
    await tester.pump(const Duration(seconds: 30));
    expect(find.byType(ToastView), findsOneWidget);
    await mouse.moveTo(const Offset(5, 5));
    await tester.pump();
    // one second was left when it stopped, not a fresh four
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.byType(ToastView), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 200));
    await expectGone(tester);
  });

  testToast('a star starts the time over but it stays held until the pointer '
      'leaves', (tester) async {
    await pumpLayer(tester);
    host().show(_offer());
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.bySemanticsLabel('Rate 8')));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Rate 8'));
    await tester.pump();
    expect(host().time.share, 1);
    expect(host().time.running, isFalse);
    await tester.pump(const Duration(seconds: 30));
    expect(find.byType(ToastView), findsOneWidget);
    await mouse.moveTo(const Offset(5, 5));
    await tester.pump();
    expect(host().time.running, isTrue);
    await tester.pump(const Duration(milliseconds: 5900));
    expect(find.byType(ToastView), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 200));
    await expectGone(tester);
  });

  group('the review toast', () {
    Future<void> showReview(WidgetTester tester) async {
      await pumpLayer(tester);
      host().show(_offer());
      await tester.pump();
    }

    // the review's dim is a layer over the page, like Quick search's: the
    // page is out of the semantics tree while it is open, the panel is in,
    // and the engine is sent no node it cannot reach
    testToast('an open review hides the page from a screen reader', (
      tester,
    ) async {
      orphans.clear();
      await pumpLayer(
        tester,
        behind: Semantics(
          label: 'Page row',
          child: const SizedBox(width: 80, height: 20),
        ),
      );
      host().show(_offer());
      await tester.pump();
      spyStep = 'toast';
      await tester.pump(const Duration(milliseconds: 100));
      expect(nodesLabelled(tester, 'Page row'), 1);
      spyStep = 'review open';
      await tester.tap(find.text('Review'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(nodesLabelled(tester, 'Page row'), 0);
      expect(nodesLabelled(tester, 'First Season'), greaterThan(0));
      spyStep = 'review closed';
      host().setReviewOpen(false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(nodesLabelled(tester, 'Page row'), 1);
      expect(orphans, isEmpty);
    });

    testToast('the bar shows the time left and holds while review is open', (
      tester,
    ) async {
      await showReview(tester);
      expect(find.byType(ToastTimer), findsOneWidget);
      expect(host().time.running, isTrue);
      await tester.pump(const Duration(seconds: 1));
      await openReview(tester);
      expect(host().time.running, isFalse);
      // closing it without an answer carries on, it does not start over
      host().setReviewOpen(false);
      await tester.pump();
      expect(host().time.running, isTrue);
      expect(host().time.share, lessThan(1));
    });

    testToast('a review left alone is told it was missed; an answer is not', (
      tester,
    ) async {
      var missed = 0;
      await pumpLayer(tester);
      ToastMessage offer() => _offer(onMissed: () => missed++);
      host().show(offer());
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pump();
      expect(missed, 1);
      // answered: the answer takes its place and nothing is missed
      host().show(offer());
      await tester.pump();
      host().answerReview(ToastMessage('Marked 3 earlier', rateEntryId: 'e9'));
      await tester.pump();
      host().dismiss();
      await tester.pump();
      expect(missed, 1);
      // an Undo of the finish is not a miss either
      host().show(
        ToastMessage(
          'Completed',
          undo: () async {},
          review: const ReviewOffer(entryId: 'e9', titles: _titles),
          onMissed: () => missed++,
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Undo'));
      await tester.pump();
      expect(missed, 1);
      // timing out is
      host().show(offer());
      await tester.pump();
      await tester.pump(Tokens.toastActionTime);
      expect(missed, 2);
    });

    testToast('review is a modal: the scrim catches clicks and closes it', (
      tester,
    ) async {
      var behind = 0;
      await pumpLayer(
        tester,
        behind: Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => behind++,
          ),
        ),
      );
      host().show(_offer());
      await tester.pump();
      // before the review opens the page behind can be clicked
      await tester.tapAt(const Offset(20, 20));
      expect(behind, 1);
      await openReview(tester);
      await tester.tapAt(const Offset(20, 20));
      await tester.pump();
      // the click went to the scrim, which closed the review, not to the page
      expect(behind, 1);
      expect(find.byType(EarlierReview), findsNothing);
      expect(container.read(toastHostProvider).reviewOpen, isFalse);
    });

    testToast('has ten stars and a Review word', (tester) async {
      await showReview(tester);
      expect(find.byType(StarRating), findsOneWidget);
      expect(find.text('Review'), findsOneWidget);
    });

    testToast('a star rates the finished title', (tester) async {
      await showReview(tester);
      await tester.tap(find.bySemanticsLabel('Rate 8'));
      await tester.pump();
      expect(actions.calls, ['rate e9 8 quiet']);
      expect(container.read(toastHostProvider).rating, 8);
      expect(find.byType(ToastView), findsOneWidget);
    });

    testToast('a star whose score fails to save keeps the review, the stars '
        'back where they were', (tester) async {
      actions.failingCalls.add(0);
      await showReview(tester);
      await tester.tap(find.bySemanticsLabel('Rate 8'));
      await tester.pump();
      await tester.pump();
      expect(container.read(toastHostProvider).rating, isNull);
      expect(container.read(toastHostProvider).shown?.review, isNotNull);
    });

    testToast('a later star is not put back by an earlier one that failed', (
      tester,
    ) async {
      actions
        ..failingCalls.add(0)
        ..holdScores = Completer();
      await showReview(tester);
      await tester.tap(find.bySemanticsLabel('Rate 8'));
      await tester.tap(find.bySemanticsLabel('Rate 6'));
      await tester.tap(find.bySemanticsLabel('Rate 8'));
      actions.holdScores!.complete();
      await tester.pump();
      await tester.pump();
      // the last 8 was saved; the first 8, failed, does not take it back
      expect(container.read(toastHostProvider).rating, 8);
    });

    // stars 8 then 6 on the review, both saves answering after the second
    // tap; [failing] are the saves that fail, by order
    Future<int?> tapEightThenSix(WidgetTester tester, List<int> failing) async {
      actions
        ..failingCalls.addAll(failing)
        ..holdScores = Completer();
      await showReview(tester);
      await tester.tap(find.bySemanticsLabel('Rate 8'));
      await tester.tap(find.bySemanticsLabel('Rate 6'));
      actions.holdScores!.complete();
      await tester.pump();
      await tester.pump();
      return container.read(toastHostProvider).rating;
    }

    testToast('two stars that both fail go back to the score saved before', (
      tester,
    ) async {
      expect(await tapEightThenSix(tester, [0, 1]), isNull);
    });

    testToast('a star that fails after one that saved goes back to that one', (
      tester,
    ) async {
      expect(await tapEightThenSix(tester, [1]), 8);
    });

    testToast('a star that fails on a toast with Undo keeps the toast', (
      tester,
    ) async {
      actions.failingCalls.add(0);
      await pumpLayer(tester);
      final marked = ToastMessage(
        'Marked 3 earlier',
        undo: () async {},
        rateEntryId: 'e9',
      );
      host().show(marked);
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Rate 8'));
      await tester.pump();
      await tester.pump();
      expect(actions.calls, ['rate e9 8 quiet']);
      expect(container.read(toastHostProvider).shown, same(marked));
      expect(container.read(toastHostProvider).rating, isNull);
    });

    testToast('the number follows the pointer, and the score can be cleared', (
      tester,
    ) async {
      await showReview(tester);
      // the caption is the last text in the rating; the others only hold width
      String? caption() => tester
          .widgetList<Text>(
            find.descendant(
              of: find.byType(StarRating),
              matching: find.byType(Text),
            ),
          )
          .last
          .data;
      final width = tester.getSize(find.byType(StarRating)).width;
      // nothing is said until the pointer or a score gives it something
      expect(caption(), '');
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(tester.getCenter(find.bySemanticsLabel('Rate 8')));
      await tester.pump();
      expect(caption(), '8');
      await tester.tap(find.bySemanticsLabel('Rate 8'));
      await tester.pump();
      expect(caption(), 'Clear');
      // the row is the same width whatever the caption, so nothing moves
      expect(tester.getSize(find.byType(StarRating)).width, width);
      await tester.tap(find.bySemanticsLabel('Rate 8'));
      await tester.pump();
      expect(actions.calls, ['rate e9 8 quiet', 'rate e9 null quiet']);
    });

    testToast('Review opens the list: stories ticked, extras not', (
      tester,
    ) async {
      await showReview(tester);
      await openReview(tester);
      expect(find.byType(EarlierReview), findsOneWidget);
      expect(find.text('First Season'), findsOneWidget);
      expect(find.text('Extras'), findsOneWidget);
      expect(find.text('Mark 2'), findsOneWidget);
      expect(container.read(toastHostProvider).reviewOpen, isTrue);
    });

    testToast('the toast stays while review is open, however long', (
      tester,
    ) async {
      await showReview(tester);
      await openReview(tester);
      await tester.pump(const Duration(seconds: 30));
      expect(find.byType(ToastView), findsOneWidget);
    });

    testToast('ticking an extra changes the count; Mark sends the ticked', (
      tester,
    ) async {
      await showReview(tester);
      await openReview(tester);
      // tick the extra through its checkbox
      final boxes = find.byType(AppCheckbox);
      await tester.tap(boxes.last);
      await tester.pump();
      expect(find.text('Mark 3'), findsOneWidget);
      await tester.tap(find.text('Mark 3'));
      await tester.pump();
      expect(actions.calls, ['mark 1,2,10 completed']);
    });

    testToast('Not now reports it', (tester) async {
      await showReview(tester);
      await openReview(tester);
      await tester.tap(find.text('Not now'));
      await tester.pump();
      expect(actions.calls, ['not now']);
    });
  });

  testToast('a toast holds while one of its keys has the keyboard', (
    tester,
  ) async {
    await pumpLayer(tester);
    host().show(ToastMessage('Completed', undo: () async {}));
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.tab);
    focusAround(tester, find.text('Undo'));
    await tester.pump();
    await tester.sendKeyUpEvent(LogicalKeyboardKey.tab);
    expect(host().time.running, isFalse);
    FocusManager.instance.primaryFocus!.unfocus();
    await tester.pump();
    expect(host().time.running, isTrue);
  });

  testToast('Back closes an open review', (tester) async {
    await pumpLayer(tester);
    host().show(_offer());
    await tester.pump();
    await openReview(tester);
    expect(BackGuard.takeBack(), isTrue);
    await tester.pump();
    expect(find.byType(EarlierReview), findsNothing);
    expect(find.byType(ToastView), findsOneWidget);
  });

  testToast('a second press on Mark is not sent', (tester) async {
    await pumpLayer(tester);
    host().show(_offer());
    await tester.pump();
    await openReview(tester);
    await tester.tap(find.text('Mark 2'));
    await tester.tap(find.text('Mark 2'));
    await tester.pump();
    expect(actions.calls, ['mark 1,2 completed']);
  });

  testToast('each checkbox of the review says its title, green only when it '
      'completes', (tester) async {
    await pumpLayer(tester);
    host().show(_offer());
    await tester.pump();
    await openReview(tester);
    AppCheckbox first() =>
        tester.widget<AppCheckbox>(find.byType(AppCheckbox).first);
    expect(first().label, 'First Season');
    expect(first().completes, isTrue);
    await tester.tap(find.text('Completed').first);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Dropped'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(first().completes, isFalse);
  });

  group('a finish on a phone', () {
    ToastMessage finish() => ToastMessage(
      'Completed',
      undo: () async {},
      review: const ReviewOffer(entryId: 'e9', titles: _titles),
      rateEntryId: 'e9',
      finishes: 'e9',
    );

    Future<void> open(WidgetTester tester, Size size) async {
      TouchTarget.debugForce = true;
      addTearDown(() => TouchTarget.debugForce = null);
      await pumpLayer(tester);
      setWindow(tester, size);
      host().show(finish());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    testToast('is one low line, with the stars in a row once asked for', (
      tester,
    ) async {
      await open(tester, const Size(360, 780));
      expect(tester.getSize(find.byType(ToastView)).height, lessThan(90));
      expect(find.byType(StarRating), findsNothing);
      expect(find.text('Review'), findsNothing);
      expect(
        tester.getRect(find.text('Undo')).center.dy,
        closeTo(tester.getRect(find.text('Completed')).center.dy, 20),
      );
      await tester.tap(find.bySemanticsLabel('Rate'));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.bySemanticsLabel('Rate 1')).top,
        tester.getRect(find.bySemanticsLabel('Rate 10')).top,
      );
      await tester.tap(find.bySemanticsLabel('Rate 8'));
      await tester.pump();
      expect(actions.calls, ['rate e9 8 quiet']);
      await tester.pumpAndSettle();
      expect(find.byType(StarRating), findsNothing);
      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pump();
      await expectGone(tester);
    });

    testToast('puts its keys under the words where they leave no room', (
      tester,
    ) async {
      await open(tester, const Size(280, 600));
      expect(tester.takeException(), isNull);
      expect(
        tester.getRect(find.text('Undo')).top,
        greaterThan(tester.getRect(find.text('Completed')).bottom),
      );
    });
  });
}
