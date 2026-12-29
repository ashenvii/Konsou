import 'dart:io';
import 'dart:ui' as ui show Image;

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../components/art_light.dart';
import '../components/picture_crop.dart';
import '../components/soft_picture.dart';
import '../covers/cover_size.dart';
import '../covers/cover_store.dart';
import '../data/databases.dart';
import '../design/palette.dart';
import '../detail/streamer_mode.dart';
import '../mal/detail_request.dart';
import '../mal/request_gate.dart';
import 'services.dart';

export '../mal/request_gate.dart' show Lane;

part 'providers.g.dart';

/// The app's [Services]; main overrides it with the real ones.
@Riverpod(keepAlive: true)
Services services(Ref ref) => throw UnimplementedError('override in main');

/// Opens a link in the user's browser, for a screen's links out.
@riverpod
Future<void> Function(Uri url) openLink(Ref ref) =>
    ref.watch(servicesProvider).openBrowser;

/// The cover store, null when there is none.
@Riverpod(keepAlive: true)
CoverStore? coverStore(Ref ref) => ref.watch(servicesProvider).coverStore;

/// The MAL id of each cover as it is saved.
@Riverpod(keepAlive: true)
Stream<int> coverSaved(Ref ref) => ref.watch(servicesProvider).coverSaved;

/// The entries another device added or changed, as sync brings them in.
@Riverpod(keepAlive: true)
Stream<Set<String>> syncedNews(Ref ref) =>
    ref.watch(servicesProvider).syncedNews;

/// Pings when a title's details were fetched, so a cover that found no address
/// before can look again.
@Riverpod(keepAlive: true)
Stream<void> screenDataChanged(Ref ref) =>
    ref.watch(servicesProvider).screenDataChanged;

/// The covers on disk by MAL id and size, kept up as covers are saved and
/// dropped.
@Riverpod(keepAlive: true)
class KeptCovers extends _$KeptCovers {
  CoverStore? _store;

  @override
  Future<Map<(int, CoverSize), File>> build() async {
    final store = _store = ref.watch(coverStoreProvider);
    if (store == null) return {};
    final dropped = store.dropped.listen(_drop);
    ref.onDispose(dropped.cancel);
    ref.listen(coverSavedProvider, (_, saved) {
      final malId = saved.value;
      if (malId != null) _add(store, malId);
    });
    return store.readKept();
  }

  /// Tells the store that this kept cover is on show.
  void noteShown(int malId, CoverSize size) => _store?.noteShown(malId, size);

  Future<void> _drop(Set<(int, CoverSize)> dropped) async {
    final kept = await future;
    if (!ref.mounted) return;
    state = AsyncData({
      for (final MapEntry(key: cover, value: file) in kept.entries)
        if (!dropped.contains(cover)) cover: file,
    });
  }

  Future<void> _add(CoverStore store, int malId) async {
    for (final size in CoverSize.values) {
      final file = await store.keptFile(malId, size);
      final kept = state.value;
      if (file == null || kept == null) continue;
      state = AsyncData({...kept, (malId, size): file});
    }
  }
}

/// The MAL ids of the titles Streamer mode hides, none while it is off. It
/// follows the databases itself, so a page covered by Settings comes back with
/// the change already in.
@Riverpod(keepAlive: true)
class HiddenTitles extends _$HiddenTitles {
  /// Whether the pictures and texts of title [malId] are left out, null until
  /// that is read.
  static bool? watchFor(WidgetRef ref, int malId) => ref.watch(
    hiddenTitlesProvider.select(
      (hidden) => hidden.hasError ? false : hidden.value?.contains(malId),
    ),
  );

  /// [name] as it may be shown for title [malId], see [formatShownName].
  static String nameFor(WidgetRef ref, int? malId, String name) => malId == null
      ? name
      : formatShownName(name, hidden: watchFor(ref, malId));

  // known to be off, so a title's details coming in change nothing here
  var _off = false;
  var _reads = 0;

  // adult titles a search found, which are not saved
  final _found = <int>{};

  /// Hides the adult titles among a search's [pages] too. MAL marks them, but
  /// nothing of them is saved for this to read it from.
  void addFoundIn(Iterable<Map<String, dynamic>> pages) {
    final before = _found.length;
    _found.addAll([
      for (final page in pages)
        if (adultMarks.contains(page['nsfw'])) page['id'] as int,
    ]);
    if (_off || _found.length == before) return;
    // still being read, which takes them along
    final hidden = state.value;
    if (hidden != null) state = AsyncData(_join(hidden));
  }

  // null while it is off
  Set<int> _join(Set<int>? hidden) =>
      hidden == null ? const {} : {...hidden, ..._found};

  @override
  Future<Set<int>> build() {
    final databases = ref.watch(servicesProvider).databases;
    final Databases(:record, :details) = databases;
    final listeners = [
      record.tableUpdates(TableUpdateQuery.onTable(record.setting)).listen((_) {
        _off = false;
        _readAgain(databases);
      }),
      details.tableUpdates(TableUpdateQuery.onTable(details.detail)).listen((
        _,
      ) {
        if (!_off) _readAgain(databases);
      }),
    ];
    ref.onDispose(() {
      for (final listener in listeners) {
        listener.cancel();
      }
    });
    return _readFirst(databases);
  }

  Future<Set<int>> _readFirst(Databases databases) async {
    final hidden = await readHiddenTitles(databases);
    if (_reads == 0) _off = hidden == null;
    return _join(hidden);
  }

  Future<void> _readAgain(Databases databases) async {
    final read = ++_reads;
    final hidden = await readHiddenTitles(databases);
    // the first read has to be in, or it would land over this one
    await future;
    if (!ref.mounted || read != _reads) return;
    _off = hidden == null;
    state = AsyncData(_join(hidden));
  }
}

/// One cover file, read from disk or fetched in [lane].
@riverpod
Future<File?> coverFile(
  Ref ref,
  int malId,
  CoverSize size, {
  String? pictureUrl,
  Lane lane = Lane.screen,
}) async {
  final store = ref.watch(coverStoreProvider);
  if (store == null) return null;
  final kept = await store.readCover(malId, size);
  if (kept != null) return kept;
  final outcome = await store.fetchCover(
    malId,
    size,
    lane: lane,
    // the fetch is dropped from the queue if the card is gone by its turn
    wanted: () => ref.mounted,
    pictureUrl: pictureUrl,
  );
  if (outcome == CoverOutcome.fetched || outcome == CoverOutcome.current) {
    return store.readCover(malId, size);
  }
  return null;
}

/// One of MAL's extra pictures of a title, kept for the last few titles.
@riverpod
Future<File?> titlePicture(Ref ref, int malId, String url) async {
  final store = ref.watch(coverStoreProvider);
  if (store == null) return null;
  return store.pictureFile(malId, url, wanted: () => ref.mounted);
}

/// Fetches a title's short details while its row is on screen.
@riverpod
Future<void> detailOnScreen(
  Ref ref,
  int malId, {
  Lane lane = Lane.screen,
}) async {
  final services = ref.watch(servicesProvider);
  final request = services.detailRequest;
  if (request == null) return;
  final outcome = await request.fetch(
    malId,
    lane: lane,
    full: false,
    wanted: () => ref.mounted,
  );
  if (outcome == FetchOutcome.fetched) services.notifyScreenDataChanged();
}

/// The large cover of a title, kept or fetched.
@riverpod
Future<File?> largeCover(Ref ref, int malId) async {
  final kept = await ref.watch(keptCoversProvider.future);
  final file = kept[(malId, CoverSize.large)];
  if (file == null) {
    return ref.watch(
      coverFileProvider(malId, CoverSize.large, lane: Lane.page).future,
    );
  }
  ref.read(keptCoversProvider.notifier).noteShown(malId, CoverSize.large);
  return file;
}

/// A picture file's size and detail per row, for cropping it to a box.
@riverpod
Future<PictureLook?> pictureLook(Ref ref, String path) =>
    PictureLook.read(File(path));

/// The picture at [path] made soft, to stand behind a page. Null when it is
/// not a picture.
@riverpod
Future<ui.Image?> softPicture(Ref ref, String path, Softness softness) async =>
    _keepImage(ref, await drawSoftPicture(File(path), softness));

// an image is disposed with its provider, or at once when the page was left
// while it was worked out
ui.Image? _keepImage(Ref ref, ui.Image? image) {
  if (!ref.mounted) {
    image?.dispose();
    return null;
  }
  ref.onDispose(() => image?.dispose());
  return image;
}

/// The light the picture at [path] throws on what is beside it, as it is
/// cropped there, falling into the ground of [palette]. Null when it is not
/// a picture.
@riverpod
Future<ui.Image?> artLight(Ref ref, String path, Palette palette) async {
  final look = await ref.watch(pictureLookProvider(path).future);
  if (look == null) return null;
  return _keepImage(
    ref,
    await ArtLight.read(
      look,
      // a cover is drawn about square, a wide picture whole
      look.isWide ? look.shape : 1,
      palette,
    ),
  );
}
