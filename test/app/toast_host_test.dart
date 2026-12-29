import 'package:konsou/design/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/toast_host.dart';
import 'package:konsou/components/touch_target.dart';

const _review = ReviewOffer(entryId: 'a', titles: []);

void main() {
  late ProviderContainer container;
  late ToastHost host;

  ToastState state() => container.read(toastHostProvider);

  // no timer may outlive a test: close what is left
  void toastTest(String name, Future<void> Function(WidgetTester) body) =>
      testWidgets(name, (tester) async {
        await body(tester);
        host.dismiss(missed: false);
      });

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
    host = container.read(toastHostProvider.notifier);
  });

  toastTest('a message closes after 4 seconds', (tester) async {
    host.show(ToastMessage('Hello'));
    await tester.pump(const Duration(milliseconds: 3900));
    expect(state().shown?.text, 'Hello');
    await tester.pump(const Duration(milliseconds: 200));
    expect(state().shown, isNull);
  });

  toastTest('a message with an action closes after 6 seconds', (tester) async {
    host.show(ToastMessage('Completed', undo: () async {}));
    await tester.pump(const Duration(milliseconds: 5900));
    expect(state().shown, isNotNull);
    await tester.pump(const Duration(milliseconds: 200));
    expect(state().shown, isNull);
  });

  toastTest('a new toast replaces the one showing and starts its time', (
    tester,
  ) async {
    host.show(ToastMessage('One'));
    await tester.pump(const Duration(seconds: 3));
    host.show(ToastMessage('Two'));
    expect(state().shown?.text, 'Two');
    await tester.pump(const Duration(seconds: 3));
    expect(state().shown?.text, 'Two');
  });

  toastTest('an edit seen where it was pressed says nothing, and what showed '
      'before it goes', (tester) async {
    host.show(ToastMessage('Removed'));
    host.show(ToastMessage('Watching', kind: ToastKind.confirms));
    expect(state().shown, isNull);
  });

  toastTest('what Undo did is said on the PC and not on a touch screen', (
    tester,
  ) async {
    addTearDown(() => TouchTarget.debugForce = null);
    for (final touch in [true, false]) {
      TouchTarget.debugForce = touch;
      host.show(ToastMessage('Back on your list', kind: ToastKind.undone));
      expect(state().shown == null, touch);
    }
  });

  group('while a panel is open', () {
    ({String text, bool failed})? notice() =>
        container.read(panelNoticeProvider);

    toastTest('a toast waits until it has closed', (tester) async {
      host.setPanelOpen(open: true);
      host.show(ToastMessage('Removed'));
      expect(state().shown, isNull);
      host.setPanelOpen(open: false);
      expect(state().shown?.text, 'Removed');
    });

    toastTest('one edit after another leaves no old toast for later', (
      tester,
    ) async {
      var missed = 0;
      host.setPanelOpen(open: true);
      host.show(ToastMessage('Completed', onMissed: () => missed++));
      host.show(ToastMessage('Watching', kind: ToastKind.confirms));
      host.setPanelOpen(open: false);
      expect(state().shown, isNull);
      expect(missed, 1);
    });

    toastTest('a refusal is said inside it for 4 seconds, and gone at the next '
        'edit', (tester) async {
      final refusal = ToastMessage(
        'Set it to Watching first',
        kind: ToastKind.refusal,
      );
      host.setPanelOpen(open: true);
      host.show(refusal);
      expect(state().shown, isNull);
      expect(notice()?.text, 'Set it to Watching first');
      await tester.pump(const Duration(milliseconds: 4100));
      expect(notice(), isNull);
      host.show(refusal);
      host.show(ToastMessage('Watching', kind: ToastKind.confirms));
      expect(notice(), isNull);
      host.setPanelOpen(open: false);
      expect(state().shown, isNull);
    });
  });

  toastTest('the pointer pauses the time; leaving carries on, not over', (
    tester,
  ) async {
    host.show(ToastMessage('Hello'));
    await tester.pump(const Duration(seconds: 3));
    host.setPointerOver(true);
    await tester.pump(const Duration(seconds: 30));
    expect(state().shown, isNotNull);
    host.setPointerOver(false);
    await tester.pump(const Duration(milliseconds: 900));
    expect(state().shown, isNotNull);
    await tester.pump(const Duration(milliseconds: 200));
    expect(state().shown, isNull);
  });

  toastTest('an open review pauses it even with the pointer away', (
    tester,
  ) async {
    host.show(ToastMessage('Completed', review: _review));
    host.setReviewOpen(true);
    await tester.pump(const Duration(minutes: 5));
    expect(state().shown, isNotNull);
    host.setReviewOpen(false);
    await tester.pump(const Duration(seconds: 6));
    expect(state().shown, isNull);
  });

  toastTest('it runs only when neither the pointer nor review holds it', (
    tester,
  ) async {
    host.show(ToastMessage('Completed', review: _review));
    host.setReviewOpen(true);
    host.setPointerOver(true);
    host.setReviewOpen(false);
    await tester.pump(const Duration(minutes: 1));
    expect(state().shown, isNotNull);
    host.setPointerOver(false);
    await tester.pump(const Duration(seconds: 6));
    expect(state().shown, isNull);
  });

  toastTest('a rating starts the time over, and stays held while the '
      'pointer is on it', (tester) async {
    host.show(ToastMessage('Completed', review: _review, rateEntryId: 'a'));
    await tester.pump(const Duration(seconds: 5));
    host.setPointerOver(true);
    host.rate(8);
    expect(state().rating, 8);
    expect(host.time.share, 1);
    await tester.pump(const Duration(minutes: 1));
    expect(state().shown, isNotNull);
    host.setPointerOver(false);
    await tester.pump(const Duration(milliseconds: 5900));
    expect(state().shown, isNotNull);
    await tester.pump(const Duration(milliseconds: 200));
    expect(state().shown, isNull);
  });

  toastTest('answering a review keeps the rating and starts over', (
    tester,
  ) async {
    host.show(ToastMessage('Completed', review: _review, rateEntryId: 'a'));
    host.rate(8);
    await tester.pump(const Duration(seconds: 5));
    host.setReviewOpen(true);
    host.answerReview(ToastMessage('Marked 2 earlier', rateEntryId: 'a'));
    expect(state().shown?.text, 'Marked 2 earlier');
    expect(state().rating, 8);
    expect(state().reviewOpen, isFalse);
    expect(host.time.share, 1);
    await tester.pump(const Duration(milliseconds: 3900));
    expect(state().shown, isNotNull);
    await tester.pump(const Duration(milliseconds: 200));
    expect(state().shown, isNull);
  });

  toastTest('a new toast clears the rating and holds of the old one', (
    tester,
  ) async {
    host.show(ToastMessage('Completed', review: _review, rateEntryId: 'a'));
    host.rate(8);
    host.setReviewOpen(true);
    host.dismiss(missed: false);
    host.show(ToastMessage('Next'));
    expect(state().rating, isNull);
    expect(state().reviewOpen, isFalse);
    await tester.pump(const Duration(seconds: 4));
    expect(state().shown, isNull);
  });

  toastTest('a review that goes unanswered is told it was missed', (
    tester,
  ) async {
    var missed = 0;
    ToastMessage offer() => ToastMessage(
      'Completed',
      review: _review,
      rateEntryId: 'a',
      onMissed: () => missed++,
    );
    host.show(offer());
    host.show(ToastMessage('Replaced it'));
    expect(missed, 1);
    host.show(offer());
    host.dismiss();
    expect(missed, 2);
    host.show(offer());
    await tester.pump(Tokens.toastActionTime);
    expect(missed, 3);
    // answered, closed with Undo, or dismissed quietly: not missed
    host.show(offer());
    host.answerReview(ToastMessage('Saved for later', rateEntryId: 'a'));
    host.dismiss();
    host.show(
      ToastMessage(
        'Completed',
        review: _review,
        undo: () async {},
        onMissed: () => missed++,
      ),
    );
    await host.undoNewest();
    expect(missed, 3);
  });

  toastTest('a message waits for the open review, and for what its answer '
      'says', (tester) async {
    var missed = 0;
    host.show(
      ToastMessage('Completed', review: _review, onMissed: () => missed++),
    );
    host.setReviewOpen(true);
    host.show(ToastMessage('Older', onMissed: () => missed += 10));
    host.show(ToastMessage('Sync has stopped'));
    expect(state().shown?.text, 'Completed');
    expect(state().reviewOpen, isTrue);
    // only the newest is kept; the one it replaced is told
    expect(missed, 10);
    host.answerReview(ToastMessage('Marked 2 earlier', undo: () async {}));
    expect(state().shown?.text, 'Marked 2 earlier');
    await tester.pump(Tokens.toastActionTime);
    expect(state().shown?.text, 'Sync has stopped');
    await tester.pump(Tokens.toastMessageTime);
    expect(state().shown, isNull);
    expect(missed, 10);
  });

  toastTest('a message that waited comes after what Undo says', (tester) async {
    host.show(
      ToastMessage(
        'Completed',
        review: _review,
        undo: () async => host.show(ToastMessage('Back to Watching')),
      ),
    );
    host.setReviewOpen(true);
    host.show(ToastMessage('Sync has stopped'));
    await host.undoNewest();
    expect(state().shown?.text, 'Back to Watching');
    await tester.pump(Tokens.toastMessageTime);
    expect(state().shown?.text, 'Sync has stopped');
  });

  toastTest('any toast that goes without its Undo is told it was missed', (
    tester,
  ) async {
    var missed = 0;
    ToastMessage removed() =>
        ToastMessage('Removed', undo: () async {}, onMissed: () => missed++);
    host.show(removed());
    await tester.pump(Tokens.toastActionTime);
    expect(missed, 1);
    host.show(removed());
    host.show(ToastMessage('Replaced it'));
    expect(missed, 2);
    host.show(removed());
    await host.undoNewest();
    expect(missed, 2);
  });

  toastTest('undoNewest runs the toast undo and closes it', (tester) async {
    var undone = 0;
    host.show(ToastMessage('Completed', undo: () async => undone++));
    expect(await host.undoNewest(), isTrue);
    expect(undone, 1);
    expect(state().shown, isNull);
  });

  toastTest('undoNewest does nothing when the toast has no undo', (
    tester,
  ) async {
    host.show(ToastMessage('Plain'));
    expect(await host.undoNewest(), isFalse);
    expect(state().shown?.text, 'Plain');
  });

  group('a finish on a phone', () {
    late int missed;
    ToastMessage finish() => ToastMessage(
      'Completed',
      undo: () async {},
      review: _review,
      rateEntryId: 'a',
      finishes: 'a',
      onMissed: () => missed++,
    );

    setUp(() {
      missed = 0;
      TouchTarget.debugForce = true;
      addTearDown(() => TouchTarget.debugForce = null);
    });

    toastTest('is a line with its stars put away, and the earlier titles are '
        'kept for later', (tester) async {
      host.show(finish());
      final shown = state().shown!;
      expect((shown.short, shown.review), (true, null));
      expect((shown.rateEntryId, shown.undo != null), ('a', true));
      expect(state().starsOpen, isFalse);
      expect(missed, 1);
      host.dismiss();
      expect(missed, 1);
    });

    toastTest('stays while its stars are out, and puts them away at a score', (
      tester,
    ) async {
      host.show(finish());
      host.setStarsOpen(true);
      await tester.pump(const Duration(minutes: 1));
      host.rate(8);
      expect((state().starsOpen, state().rating), (false, 8));
      await tester.pump(const Duration(seconds: 7));
      expect(state().shown, isNull);
    });

    toastTest('is not said where the page says it, and an older message goes', (
      tester,
    ) async {
      host.show(ToastMessage('Removed'));
      host.saidOnPage = {'a'};
      host.show(finish());
      expect(state().shown, isNull);
      expect(missed, 1);
      host.show(ToastMessage('Removed'));
      expect(state().shown, isNotNull);
    });

    toastTest('is whole on the PC', (tester) async {
      TouchTarget.debugForce = false;
      host.saidOnPage = {'a'};
      host.show(finish());
      expect(state().shown?.review, _review);
      expect(missed, 0);
    });
  });
}
