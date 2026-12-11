import 'dart:io';
import 'dart:ui' show Color;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/covers/cover_store.dart';

class _Store extends Fake implements CoverStore {
  _Store(this.tone);

  final int? tone;
  final asked = <int>[];

  @override
  Future<int?> readCoverTone(int malId) async {
    asked.add(malId);
    return tone;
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

  test('a cover\'s tone comes out as an opaque colour', () async {
    final store = _Store(0xC03030);
    final container = build(store, cover: File('10-large.webp'));
    expect(
      await container.read(coverToneProvider(10).future),
      const Color(0xFFC03030),
    );
    expect(store.asked, [10]);
  });

  test('none for a grey cover', () async {
    final container = build(_Store(null), cover: File('10-large.webp'));
    expect(await container.read(coverToneProvider(10).future), isNull);
  });

  test('none, and nothing read, until the large cover is there', () async {
    final store = _Store(0xC03030);
    final container = build(store);
    expect(await container.read(coverToneProvider(10).future), isNull);
    expect(store.asked, isEmpty);
  });

  test('none without a cover store', () async {
    final container = build(null, cover: File('10-large.webp'));
    expect(await container.read(coverToneProvider(10).future), isNull);
  });
}
