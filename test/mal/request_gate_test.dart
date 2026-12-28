import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:konsou/mal/request_gate.dart';

import 'package:konsou/net/net_timings.dart';

/// A clock that only moves when the gate waits, so start times are exact.
class _FakeTime {
  var now = DateTime.utc(2026, 11, 8);
  final starts = <int>[];
  late final DateTime begin = now;

  Future<void> wait(Duration duration) async => now = now.add(duration);

  Future<http.Response> respond(int status) async {
    starts.add(now.difference(begin).inMilliseconds);
    return http.Response('', status);
  }
}

void main() {
  late _FakeTime time;
  late RequestGate gate;

  setUp(() {
    time = _FakeTime();
    gate = RequestGate(now: () => time.now, wait: time.wait);
  });

  test('requests start at least the request gap apart', () async {
    await Future.wait([
      gate.send(Lane.trickle, () => time.respond(200)),
      gate.send(Lane.trickle, () => time.respond(200)),
      gate.send(Lane.trickle, () => time.respond(200)),
    ]);
    expect(NetTimings.requestGap, const Duration(milliseconds: 500));
    expect(time.starts, [0, 500, 1000]);
  });

  test('a screen request goes ahead of waiting trickle requests', () async {
    final order = <String>[];
    Future<http.Response> named(String name) {
      order.add(name);
      return time.respond(200);
    }

    await Future.wait([
      gate.send(Lane.trickle, () => named('trickle 1')),
      gate.send(Lane.trickle, () => named('trickle 2')),
      gate.send(Lane.screen, () => named('screen')),
    ]);
    expect(order, ['trickle 1', 'screen', 'trickle 2']);
  });

  test('on the screen lane the newest request goes first', () async {
    final order = <String>[];
    Future<http.Response> named(String name) {
      order.add(name);
      return time.respond(200);
    }

    await Future.wait([
      gate.send(Lane.screen, () => named('old')),
      gate.send(Lane.screen, () => named('middle')),
      gate.send(Lane.screen, () => named('new')),
    ]);
    // the first started at once, the rest newest first
    expect(order, ['old', 'new', 'middle']);
  });

  test('the page goes ahead of newer cards, in the order it asked', () async {
    final order = <String>[];
    Future<http.Response> named(String name) {
      order.add(name);
      return time.respond(200);
    }

    await Future.wait([
      gate.send(Lane.trickle, () => named('trickle')),
      gate.send(Lane.page, () => named('page 1')),
      gate.send(Lane.screen, () => named('card 1')),
      gate.send(Lane.screen, () => named('card 2')),
      gate.send(Lane.page, () => named('page 2')),
    ]);
    // the trickle started at once; the cards, though newer, wait for the page
    expect(order, ['trickle', 'page 1', 'page 2', 'card 2', 'card 1']);
  });

  test('a request nobody wants any more is dropped, not sent', () async {
    var wanted = true;
    final sent = <String>[];
    // the first request goes out at once, so the next two have to wait
    final first = gate.send(Lane.screen, () => time.respond(200));
    final dropped = gate.send(Lane.screen, () async {
      sent.add('dropped');
      return time.respond(200);
    }, wanted: () => wanted);
    final kept = gate.send(Lane.screen, () async {
      sent.add('kept');
      return time.respond(200);
    });
    wanted = false;
    await expectLater(dropped, throwsA(isA<RequestCancelled>()));
    await Future.wait([first, kept]);
    expect(sent, ['kept']);
  });

  test('server errors double the wait and a success resets it', () async {
    for (final status in [500, 429, 200, 200, 503]) {
      await gate.send(Lane.trickle, () => time.respond(status));
    }
    await gate.send(Lane.trickle, () => time.respond(200));
    expect(time.starts, [0, 5000, 15000, 15500, 16000, 21000]);
  });

  test('a 403 slows the gate like a 429', () async {
    await gate.send(Lane.trickle, () => time.respond(403));
    expect(gate.backingOff, isTrue);
    await gate.send(Lane.trickle, () => time.respond(200));
    expect(time.starts, [0, 5000]);
  });

  group('the clock set back an hour', () {
    test('holds the next request no longer than the gap', () async {
      await gate.send(Lane.trickle, () => time.respond(200));
      time.now = time.now.subtract(const Duration(hours: 1));
      final before = time.now;
      await gate.send(Lane.page, () => time.respond(200));
      expect(time.now.difference(before), NetTimings.requestGap);
    });

    test('does not turn the screen away past the backoff', () async {
      await gate.send(Lane.trickle, () => time.respond(500));
      await gate.send(Lane.trickle, () => time.respond(500));
      time.now = time.now.subtract(const Duration(hours: 1));
      expect(gate.isBackingOffLong, isTrue);
      time.now = time.now.add(const Duration(seconds: 6));
      expect(gate.isBackingOffLong, isFalse);
    });
  });

  test('the wait stops growing at 10 minutes', () async {
    for (var i = 0; i < 9; i++) {
      await gate.send(Lane.trickle, () => time.respond(500));
    }
    final waits = [
      for (var i = 1; i < time.starts.length; i++)
        time.starts[i] - time.starts[i - 1],
    ];
    expect(waits, [5, 10, 20, 40, 80, 160, 320, 600].map((s) => s * 1000));
  });

  test('a network error slows the gate and reaches the caller', () async {
    await expectLater(
      gate.send(Lane.trickle, () async {
        time.starts.add(time.now.difference(time.begin).inMilliseconds);
        throw const SocketException('no network');
      }),
      throwsA(isA<SocketException>()),
    );
    await gate.send(Lane.trickle, () => time.respond(200));
    expect(time.starts, [0, 5000]);
  });

  test('a 404 does not slow the gate', () async {
    await gate.send(Lane.trickle, () => time.respond(404));
    await gate.send(Lane.trickle, () => time.respond(200));
    expect(time.starts, [0, 500]);
  });

  test('the API gate gives up on a request after 15 seconds', () {
    expect(RequestGate().timeout, const Duration(seconds: 15));
  });

  test('a request that never answers times out and slows the gate', () async {
    final quick = RequestGate(
      now: () => time.now,
      wait: time.wait,
      timeout: const Duration(milliseconds: 50),
    );
    final stalled = quick.send(
      Lane.trickle,
      () => Completer<http.Response>().future,
    );
    final next = quick.send(Lane.trickle, () => time.respond(200));
    await expectLater(stalled, throwsA(isA<TimeoutException>()));
    expect((await next).statusCode, 200);
    // the clock starts at the first answer, which waited out the backoff
    expect(time.begin, DateTime.utc(2026, 11, 8, 0, 0, 5));
  });

  test('the screen waits out the first backoff step', () async {
    await gate.send(Lane.trickle, () => time.respond(500));
    await gate.send(Lane.screen, () => time.respond(200));
    expect(time.starts, [0, 5000]);
  });

  test('the screen is not held behind a longer backoff', () async {
    await gate.send(Lane.trickle, () => time.respond(500));
    await gate.send(Lane.trickle, () => time.respond(500));
    await expectLater(
      gate.send(Lane.screen, () => time.respond(200)),
      throwsA(isA<GateBackingOff>()),
    );
    expect(time.starts, [0, 5000]);
  });

  test('a screen request queued when the backoff grows is let go', () async {
    await gate.send(Lane.trickle, () => time.respond(500));
    final answer = Completer<http.Response>();
    final second = gate.send(Lane.trickle, () => answer.future);
    await pumpEventQueue();
    final queued = expectLater(
      gate.send(Lane.screen, () => time.respond(200)),
      throwsA(isA<GateBackingOff>()),
    );
    answer.complete(http.Response('', 503));
    await second;
    await queued;
  });

  test('after a success the screen goes through again', () async {
    for (final status in [500, 500, 200]) {
      await gate.send(Lane.trickle, () => time.respond(status));
    }
    expect(
      (await gate.send(Lane.screen, () => time.respond(200))).statusCode,
      200,
    );
  });

  group('with the line down for long', () {
    Future<void> loseLine() async {
      for (var i = 0; i < 4; i++) {
        await expectLater(
          gate.send(
            Lane.trickle,
            () => Future.error(const SocketException('offline')),
          ),
          throwsA(isA<SocketException>()),
        );
      }
    }

    test('a page the user opens is tried, and gets everything going', () async {
      await loseLine();
      expect(gate.isBackingOffLong, isTrue);
      final opened = gate.send(Lane.page, () => time.respond(200));
      expect((await opened).statusCode, 200);
      expect(gate.backingOff, isFalse);
    });

    test('one try in five seconds, and a failed one leaves the wait', () async {
      await loseLine();
      final before = time.now;
      await expectLater(
        gate.send(
          Lane.page,
          () => Future.error(const SocketException('offline')),
        ),
        throwsA(isA<SocketException>()),
      );
      expect(time.now, before);
      await expectLater(
        gate.send(Lane.page, () => time.respond(200)),
        throwsA(isA<GateBackingOff>()),
      );
      await gate.send(Lane.trickle, () => time.respond(200));
      expect(time.now.difference(before), const Duration(seconds: 40));
    });

    test('a request already waiting goes with it', () async {
      final waits = <Completer<void>>[];
      gate = RequestGate(
        now: () => time.now,
        wait: (duration) {
          if (duration <= NetTimings.backoffFirst) return time.wait(duration);
          final wait = Completer<void>();
          waits.add(wait);
          return wait.future;
        },
      );
      for (var i = 0; i < 2; i++) {
        await gate.send(Lane.trickle, () => time.respond(500));
      }
      final waiting = gate.send(Lane.trickle, () => time.respond(200));
      await pumpEventQueue();
      expect(waits, hasLength(1));
      expect(gate.tryNow(), isTrue);
      expect((await waiting).statusCode, 200);
    });

    test('not when it was asked too often', () async {
      for (var i = 0; i < 2; i++) {
        await gate.send(Lane.trickle, () => time.respond(429));
      }
      await expectLater(
        gate.send(Lane.page, () => time.respond(200)),
        throwsA(isA<GateBackingOff>()),
      );
    });
  });

  group('fake trouble', () {
    var reachedMal = false;
    Future<http.Response> fromMal() {
      reachedMal = true;
      return time.respond(200);
    }

    setUp(() => reachedMal = false);
    tearDown(() => RequestGate.trouble = MalTrouble.normal);

    test('normal sends the request', () async {
      RequestGate.trouble = MalTrouble.normal;
      expect((await gate.send(Lane.trickle, fromMal)).statusCode, 200);
      expect(reachedMal, isTrue);
    });

    test('slow runs into the timeout and slows the gate', () async {
      RequestGate.trouble = MalTrouble.slow;
      final quick = RequestGate(
        now: () => time.now,
        wait: time.wait,
        timeout: const Duration(milliseconds: 50),
      );
      await expectLater(
        quick.send(Lane.trickle, fromMal),
        throwsA(isA<TimeoutException>()),
      );
      expect(reachedMal, isFalse);
      expect(quick.backingOff, isTrue);
    });

    test('rate limited answers 429 and slows the gate', () async {
      RequestGate.trouble = MalTrouble.rateLimited;
      expect((await gate.send(Lane.trickle, fromMal)).statusCode, 429);
      expect(gate.backingOff, isTrue);
      RequestGate.trouble = MalTrouble.normal;
      await gate.send(Lane.trickle, fromMal);
      // the next request waited out the first backoff step
      expect(time.now, DateTime.utc(2026, 11, 8, 0, 0, 5));
    });

    test(
      'offline fails like a lost connection and lets the screen go',
      () async {
        RequestGate.trouble = MalTrouble.offline;
        for (var i = 0; i < 2; i++) {
          await expectLater(
            gate.send(Lane.trickle, fromMal),
            throwsA(isA<SocketException>()),
          );
        }
        await expectLater(
          gate.send(Lane.screen, fromMal),
          throwsA(isA<GateBackingOff>()),
        );
        expect(reachedMal, isFalse);
      },
    );

    test('every gate hears it, the picture server too', () async {
      RequestGate.trouble = MalTrouble.offline;
      final pictures = RequestGate(gap: Duration.zero, wait: (_) async {});
      await expectLater(
        pictures.send(Lane.screen, fromMal),
        throwsA(isA<SocketException>()),
      );
    });
  });
}
