import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/covers/cover_store.dart';
import 'package:konsou/covers/cover_tone.dart';

class _Store extends Fake implements CoverStore {
  _Store(this.tone, {this.fresh = false});

  final int? tone;
  final bool fresh;
  final asked = <int>[];

  @override
  Future<({int? tone, bool fresh})> readCoverTone(int malId) async {
    asked.add(malId);
    return (tone: tone, fresh: fresh);
  }
}

void main() {
  ProviderContainer build(_Store? store, {File? cover}) {
    final container = ProviderContainer(
      overrides: [
        coverStoreProvider.overrideWithValue(store),
        largeCoverProvider(10).overrideWith((ref) async => cover),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  final cover = File('10-large.webp');

  test('a cover\'s tone comes out evened for the page', () async {
    final store = _Store(0x2EB4FB);
    final container = build(store, cover: cover);
    final tone = await container.read(coverToneProvider(10).future);
    expect(tone, isNotNull);
    expect(tone!.color, CoverTone.forPage(0x2EB4FB)!.color);
    expect((tone.nearPop, tone.fresh), (false, false));
    expect(store.asked, [10]);
  });

  test('says when the tone was worked out just now', () async {
    final container = build(_Store(0x2EB4FB, fresh: true), cover: cover);
    final tone = await container.read(coverToneProvider(10).future);
    expect(tone!.fresh, isTrue);
  });

  test('none for a cover too grey to tint the page', () async {
    for (final grey in [null, 0x8A8076]) {
      final container = build(_Store(grey), cover: cover);
      expect(await container.read(coverToneProvider(10).future), isNull);
    }
  });

  test('none, and nothing read, until the large cover is there', () async {
    final store = _Store(0xC03030);
    final container = build(store);
    expect(await container.read(coverToneProvider(10).future), isNull);
    expect(store.asked, isEmpty);
  });

  test('none without a cover store', () async {
    final container = build(null, cover: cover);
    expect(await container.read(coverToneProvider(10).future), isNull);
  });
}
