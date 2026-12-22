import 'dart:io';

import 'package:file_selector/file_selector.dart';

import 'file_windows.dart';

/// The system's own windows for choosing and saving a file. Only Windows has
/// one for saving.
FileWindows buildFileWindows() =>
    FileWindows(choose: _choose, save: Platform.isWindows ? _save : null);

Future<ChosenFile?> _choose() async {
  final file = await openFile(
    acceptedTypeGroups: [
      // android hides files whose type it does not know, so it shows them all
      if (Platform.isWindows)
        const XTypeGroup(
          label: 'MyAnimeList export or Konsou backup',
          extensions: ['xml', 'gz', 'json'],
        ),
    ],
  );
  if (file == null) return null;
  return (name: file.name, bytes: await file.readAsBytes());
}

Future<String?> _save(String name, String text) async {
  final isBackup = name.endsWith('.json');
  final place = await getSaveLocation(
    suggestedName: name,
    acceptedTypeGroups: [
      XTypeGroup(
        label: isBackup ? 'Konsou backup' : 'MyAnimeList file',
        extensions: [isBackup ? 'json' : 'xml'],
      ),
    ],
  );
  if (place == null) return null;
  await writeWholeFile(File(place.path), text);
  return place.path;
}

/// Writes [text] to [file], which is only replaced once all of it is on disk:
/// a full disk leaves the older file as it was.
Future<void> writeWholeFile(File file, String text) async {
  final part = File('${file.path}.part');
  try {
    await part.writeAsString(text, flush: true);
    await part.rename(file.path);
  } finally {
    if (await part.exists()) await part.delete();
  }
}
