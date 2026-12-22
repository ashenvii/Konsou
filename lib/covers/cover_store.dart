import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:http/http.dart' as http;

import '../data/databases.dart';
// the table class shares the name; the store reaches it through the database
import '../data/details_database.dart' hide CoverTone;
import '../mal/request_gate.dart';
import 'cover_size.dart';
import 'cover_tone.dart';

/// Bytes of pictures kept on disk before the oldest go.
const defaultPoolLimit = 150 * 1024 * 1024;

/// How a cover fetch went.
enum CoverOutcome { fetched, current, none, failed }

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
    this.readTone = CoverTone.read,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final Databases databases;
  final Directory folder;
  final http.Client client;

  final RequestGate gate;
  final int poolLimit;

  final void Function(int malId)? onSaved;

  /// Works out a cover file's tone; tests swap it.
  final Future<int?> Function(File cover) readTone;
  final DateTime Function() _now;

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
  /// recommendation, can name its picture in [pictureUrl].
  Future<CoverOutcome> fetchCover(
    int malId,
    CoverSize size, {
    required Lane lane,
    bool Function()? wanted,
    String? pictureUrl,
  }) async {
    final url = await _readUrl(malId, size) ?? pictureUrl;
    if (url == null) return CoverOutcome.none;
    final old = await _readRow(malId, size);
    if (old != null && old.url == url && await _fileOf(old.fileName).exists()) {
      return CoverOutcome.current;
    }

    final bytes = await _getImage(url, lane, wanted);
    if (bytes == null) return CoverOutcome.failed;

    final fileName = '$malId-${size.name}${_extension(url)}';
    await _save(_fileOf(fileName), bytes);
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
            url: url,
            fileName: fileName,
            bytes: bytes.length,
            fetchedAt: at,
            shownAt: at,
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
    final bytes = await _getImage(url, Lane.page, wanted);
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

  /// The tone of [malId]'s large cover, as 0xRRGGBB: read from the saved
  /// one, or worked out from the file once and saved, which [fresh] tells.
  /// The tone is null with no large cover kept, or a cover with too little
  /// colour.
  Future<({int? tone, bool fresh})> readCoverTone(int malId) async {
    const none = (tone: null, fresh: false);
    final cover = await _readRow(malId, CoverSize.large);
    if (cover == null) return none;
    final filter = _details.select(_details.coverTone)
      ..where(
        (row) => row.provider.equals('mal') & row.providerId.equals(malId),
      );
    final saved = await filter.getSingleOrNull();
    if (saved != null && saved.url == cover.url) {
      return (tone: saved.tone, fresh: false);
    }
    final file = _fileOf(cover.fileName);
    if (!await file.exists()) return none;
    final tone = await readTone(file);
    await _details
        .into(_details.coverTone)
        .insertOnConflictUpdate(
          CoverToneCompanion.insert(
            provider: 'mal',
            providerId: malId,
            url: cover.url,
            tone: Value(tone),
          ),
        );
    return (tone: tone, fresh: true);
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
    for (final row in rows) {
      if (!await _fileOf(row.fileName).exists()) {
        await _deleteRow(row.providerId, CoverSize.values.byName(row.size));
      }
    }
  }

  Future<void> trimPool() async {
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
    for (final row in rows) {
      if (total <= poolLimit) return;
      final size = CoverSize.values.byName(row.read<String>('size'));
      final malId = row.read<int>('provider_id');
      await _deleteFile(row.read<String>('file_name'));
      await _deleteRow(malId, size);
      total -= row.read<int>('bytes');
    }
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

  Future<Detail?> _readDetail(int malId) =>
      (_details.select(_details.detail)..where(
            (detail) =>
                detail.provider.equals('mal') & detail.providerId.equals(malId),
          ))
          .getSingleOrNull();

  Future<String?> _readUrl(int malId, CoverSize size) async {
    final row = await _readDetail(malId);
    if (row == null) return null;
    final url = size == CoverSize.medium
        ? row.coverMediumUrl
        : row.coverLargeUrl;
    return url == null || url.isEmpty ? null : url;
  }

  Future<Uint8List?> _getImage(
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
      return null;
    }
    final isImage = (response.headers['content-type'] ?? '').startsWith(
      'image/',
    );
    if (response.statusCode != 200 || !isImage || response.bodyBytes.isEmpty) {
      return null;
    }
    return response.bodyBytes;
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
