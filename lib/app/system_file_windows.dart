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
  final ending = name.substring(name.lastIndexOf('.'));
  final place = await getSaveLocation(
    suggestedName: name,
    acceptedTypeGroups: [
      XTypeGroup(
        label: ending == '.json' ? 'Konsou backup' : 'MyAnimeList file',
        extensions: [ending.substring(1)],
      ),
    ],
  );
  if (place == null) return null;
  final file = addFileEnding(File(place.path), ending);
  await writeWholeFile(file, text);
  return file.path;
}

/// [chosen] with [ending] when its name was typed without one, so Import
/// shows the file later. The window asked about replacing the typed name
/// only, so a file already there under the full one is refused.
File addFileEnding(File chosen, String ending) {
  if (chosen.path.toLowerCase().endsWith(ending)) return chosen;
  final file = File('${chosen.path}$ending');
  if (file.existsSync()) throw const FileNameTaken();
  return file;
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
