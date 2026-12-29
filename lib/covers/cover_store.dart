import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:http/http.dart' as http;

import '../data/databases.dart';
// the table class shares the name; the store reaches it through the database
import '../data/details_database.dart';
import '../mal/request_gate.dart';
import 'cover_size.dart';

/// Bytes of pictures kept on disk before the oldest go.
const defaultPoolLimit = 150 * 1024 * 1024;

/// How a cover fetch went.
enum CoverOutcome {
  fetched,
  current,
  none,

  /// The picture is no longer at its address.
  gone,
  failed,
}

/// Keeps covers and title pictures on disk, fetches missing ones, trims the
/// pool.
class CoverStore {
  CoverStore({
    required this.databases,
    required this.folder,
    required this.client,
    required this.gate,
    this.poolLimit = defaultPoolLimit,
    this.onSaved,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final Databases databases;
  final Directory folder;
  final http.Client client;

  final RequestGate gate;
  final int poolLimit;

  final void Function(int malId)? onSaved;

  final DateTime Function() _now;

  final _dropped = StreamController<Set<(int, CoverSize)>>.broadcast();

  /// The covers just taken out of the store, by MAL id and size.
  Stream<Set<(int, CoverSize)>> get dropped => _dropped.stream;

  final _shown = <(int, CoverSize)>{};

  /// Notes that a kept cover is on show, so the pool lets it go later.
  /// [saveShown] writes the notes, all in one go.
  void noteShown(int malId, CoverSize size) => _shown.add((malId, size));

  Future<void> saveShown() async {
    if (_shown.isEmpty) return;
    final shown = [..._shown];
    _shown.clear();
    final at = CoverCompanion(shownAt: Value(_now().millisecondsSinceEpoch));
    await _details.batch((batch) {
      for (final (malId, size) in shown) {
        batch.update(_details.cover, at, where: _coverFilter(malId, size));
      }
    });
  }

  DetailsDatabase get _details => databases.details;

  Future<File?> readCover(int malId, CoverSize size) async {
    final row = await _readRow(malId, size);
    if (row == null) return null;
    final file = _fileOf(row.fileName);
    if (!await file.exists()) {
      await _deleteRow(malId, size);
      return null;
    }
    await (_details.update(_details.cover)..where(_coverFilter(malId, size)))
        .write(CoverCompanion(shownAt: Value(_now().millisecondsSinceEpoch)));
    return file;
  }

  /// Fetches the cover of [malId]. A title with no details saved, such as a
  /// recommendation, can name its picture in [pictureUrl]. Where MAL's medium
  /// file is too low for a cover, the large one is kept in its place.
  Future<CoverOutcome> fetchCover(
    int malId,
    CoverSize size, {
    required Lane lane,
    bool Function()? wanted,
    String? pictureUrl,
  }) async {
    final detail = await _details.readMalDetail(malId);
    final old = await _readRow(malId, size);
    final large = _nullIfEmpty(detail?.coverLargeUrl);
    final url =
        (size == CoverSize.large
            ? large
            : _nullIfEmpty(detail?.coverMediumUrl)) ??
        pictureUrl ??
        old?.url;
    if (url == null) return CoverOutcome.none;
    final kept =
        old != null &&
            isSamePicture(old.url, url) &&
            await _fileOf(old.fileName).exists()
        ? old
        : null;
    if (kept != null && (kept.isChecked || size == CoverSize.large)) {
      return CoverOutcome.current;
    }

    final (:bytes, :gone) = kept == null
        ? await _getImage(url, lane, wanted)
        : (bytes: await _fileOf(kept.fileName).readAsBytes(), gone: false);
    if (gone) return CoverOutcome.gone;
    if (bytes == null) return CoverOutcome.failed;

    final askTaller =
        size == CoverSize.medium &&
        large != null &&
        large != (kept?.url ?? url) &&
        await isTooLowForCover(bytes);
    final taller = askTaller ? await _getImage(large, lane, wanted) : null;
    final tallerBytes = taller?.bytes;
    // without the taller one the low one does, until a later run gets it
    final isChecked = taller == null || tallerBytes != null || taller.gone;
    if (kept != null && tallerBytes == null) {
      if (!isChecked) return CoverOutcome.failed;
      await (_details.update(_details.cover)..where(_coverFilter(malId, size)))
          .write(const CoverCompanion(isChecked: Value(true)));
      return CoverOutcome.current;
    }

    final savedUrl = tallerBytes == null ? url : large!;
    final savedBytes = tallerBytes ?? bytes;
    // named by its picture too: a new one under the old name would be drawn
    // from memory as the old one
    final fileName =
        '$malId-${size.name}-${Uri.parse(savedUrl).pathSegments.last}';
    await _save(_fileOf(fileName), savedBytes);
    if (old != null && old.fileName != fileName) {
      await _deleteFile(old.fileName);
    }
    final at = _now().millisecondsSinceEpoch;
    await _details
        .into(_details.cover)
        .insertOnConflictUpdate(
          CoverCompanion.insert(
            provider: 'mal',
            providerId: malId,
            size: size.name,
            url: savedUrl,
            fileName: fileName,
            bytes: savedBytes.length,
            fetchedAt: at,
            shownAt: at,
            isChecked: Value(isChecked),
          ),
        );
    onSaved?.call(malId);
    return CoverOutcome.fetched;
  }

  /// One of MAL's extra pictures of [malId], fetched once and kept beside the
  /// covers. Only the pictures of the last [keptPictureTitles] titles are
  /// kept, so they never pile up. Null when it cannot be fetched.
  Future<File?> pictureFile(
    int malId,
    String url, {
    bool Function()? wanted,
  }) async {
    final separator = Platform.pathSeparator;
    final file = File(
      '${_pictures.path}$separator$malId$separator'
      '${sha1.convert(utf8.encode(url))}${_extension(url)}',
    );
    if (await file.exists()) {
      await _markSeen(file);
      return file;
    }
    final (:bytes, gone: _) = await _getImage(url, Lane.page, wanted);
    if (bytes == null) return null;
    await _save(file, bytes);
    await _markSeen(file);
    _trimAsked = true;
    await (_trimming ??= _trimPictures().whenComplete(() => _trimming = null));
    return file;
  }

  static const keptPictureTitles = 6;

  Future<void>? _trimming;
  var _trimAsked = false;

  // a picture saved while the titles are being listed can be missed, so it
  // asks for another round
  Future<void> _trimPictures() async {
    while (_trimAsked) {
      _trimAsked = false;
      await _keepRecentPictures();
    }
  }

  Directory get _pictures =>
      Directory('${folder.path}${Platform.pathSeparator}pictures');

  // a picture's modified time is when it was last asked for
  Future<void> _markSeen(File picture) async {
    try {
      await picture.setLastModified(_now());
    } on FileSystemException {
      return;
    }
  }

  // the titles seen longest ago go first
  Future<void> _keepRecentPictures() async {
    final titles = <(Directory, DateTime)>[];
    for (final title in await _pictures.list().toList()) {
      if (title is! Directory) continue;
      try {
        var lastSeen = DateTime(0);
        for (final picture in await title.list().toList()) {
          final modified = (await picture.stat()).modified;
          if (modified.isAfter(lastSeen)) lastSeen = modified;
        }
        titles.add((title, lastSeen));
      } on FileSystemException {
        continue;
      }
    }
    titles.sort((a, b) => b.$2.compareTo(a.$2));
    for (final (old, _) in titles.skip(keptPictureTitles)) {
      try {
        await old.delete(recursive: true);
      } on FileSystemException {
        // windows will not delete a picture that is still open on screen
        continue;
      }
    }
  }

  Future<Map<(int, CoverSize), File>> readKept() async {
    final rows = await (_details.select(
      _details.cover,
    )..where((row) => row.provider.equals('mal'))).get();
    return {
      for (final row in rows)
        (row.providerId, CoverSize.values.byName(row.size)): _fileOf(
          row.fileName,
        ),
    };
  }

  Future<File?> keptFile(int malId, CoverSize size) async {
    final row = await _readRow(malId, size);
    return row == null ? null : _fileOf(row.fileName);
  }

  /// Bytes of covers and pictures on disk.
  Future<int> readSize() async {
    final sum = _details.cover.bytes.sum();
    final covers = await (_details.selectOnly(
      _details.cover,
    )..addColumns([sum])).map((row) => row.read(sum)).getSingle();
    var total = covers ?? 0;
    for (final picture in await _listPictures()) {
      total += (await picture.stat()).size;
    }
    return total;
  }

  Future<List<File>> _listPictures() async {
    try {
      return [
        await for (final file in _pictures.list(recursive: true))
          if (file is File) file,
      ];
    } on FileSystemException {
      return const [];
    }
  }

  /// Deletes every cover and picture. They are fetched again when shown.
  Future<void> clear() async {
    final rows = await _details.select(_details.cover).get();
    final files = [
      for (final row in rows) _fileOf(row.fileName),
      ...await _listPictures(),
    ];
    await _details.delete(_details.cover).go();
    for (final file in files) {
      try {
        if (await file.exists()) await file.delete();
      } on FileSystemException {
        // still open on screen; the next fetch writes over it
      }
    }
  }

  Future<void> forgetMissingFiles() async {
    final rows = await _details.select(_details.cover).get();
    final listed = await _listCovers();
    final dropped = <(int, CoverSize)>{};
    for (final row in rows) {
      final file = _fileOf(row.fileName);
      if (!listed.contains(file.path) && !await file.exists()) {
        final size = CoverSize.values.byName(row.size);
        await _deleteRow(row.providerId, size);
        dropped.add((row.providerId, size));
      }
    }
    if (dropped.isNotEmpty) _dropped.add(dropped);
  }

  // one listing in place of a look at each of several thousand files. A cover it
  // misses is looked for by itself
  Future<Set<String>> _listCovers() async {
    try {
      return {for (final file in await folder.list().toList()) file.path};
    } on FileSystemException {
      return const {};
    }
  }

  Future<void> trimPool() async {
    await saveShown();
    final rows = await databases.record.customSelect('''
      SELECT cover.provider_id, cover.size, cover.file_name, cover.bytes
      FROM details.cover cover
      WHERE cover.provider = 'mal' AND (cover.size = 'large' OR NOT EXISTS (
        SELECT 1 FROM entry_reference reference
        WHERE reference.provider = 'mal'
          AND reference.provider_id = cover.provider_id))
      ORDER BY cover.shown_at, cover.provider_id
      ''').get();
    var total = rows.fold<int>(0, (sum, row) => sum + row.read<int>('bytes'));
    final dropped = <(int, CoverSize)>{};
    for (final row in rows) {
      if (total <= poolLimit) break;
      final size = CoverSize.values.byName(row.read<String>('size'));
      final malId = row.read<int>('provider_id');
      try {
        await _deleteFile(row.read<String>('file_name'));
      } on FileSystemException {
        // still open on screen; a later trim gets it
        continue;
      }
      await _deleteRow(malId, size);
      dropped.add((malId, size));
      total -= row.read<int>('bytes');
    }
    if (dropped.isNotEmpty) _dropped.add(dropped);
  }

  Expression<bool> Function(CoverTable) _coverFilter(
    int malId,
    CoverSize size,
  ) =>
      (row) =>
          row.provider.equals('mal') &
          row.providerId.equals(malId) &
          row.size.equals(size.name);

  Future<Cover?> _readRow(int malId, CoverSize size) => (_details.select(
    _details.cover,
  )..where(_coverFilter(malId, size))).getSingleOrNull();

  Future<void> _deleteRow(int malId, CoverSize size) =>
      (_details.delete(_details.cover)..where(_coverFilter(malId, size))).go();

  String? _nullIfEmpty(String? url) => url == null || url.isEmpty ? null : url;

  Future<({Uint8List? bytes, bool gone})> _getImage(
    String url,
    Lane lane,
    bool Function()? wanted,
  ) async {
    final http.Response response;
    try {
      response = await gate.send(
        lane,
        () => client.get(Uri.parse(url)),
        wanted: wanted,
      );
    } on Exception {
      return (bytes: null, gone: false);
    }
    final isImage = (response.headers['content-type'] ?? '').startsWith(
      'image/',
    );
    if (response.statusCode != 200 || !isImage || response.bodyBytes.isEmpty) {
      return (bytes: null, gone: response.statusCode == 404);
    }
    return (bytes: response.bodyBytes, gone: false);
  }

  File _fileOf(String fileName) =>
      File('${folder.path}${Platform.pathSeparator}$fileName');

  Future<void> _deleteFile(String fileName) async {
    final file = _fileOf(fileName);
    if (await file.exists()) await file.delete();
  }

  // written whole under another name first, so a crash never leaves half a file
  Future<void> _save(File file, List<int> bytes) async {
    await file.parent.create(recursive: true);
    final part = File('${file.path}.part');
    await part.writeAsBytes(bytes, flush: true);
    await part.rename(file.path);
  }

  String _extension(String url) {
    final name = Uri.parse(url).pathSegments.last;
    final dot = name.lastIndexOf('.');
    return dot < 0 ? '' : name.substring(dot);
  }
}
