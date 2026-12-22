import 'dart:typed_data';

/// A file the user chose: its name and what is in it.
typedef ChosenFile = ({String name, Uint8List bytes});

/// The system's own windows for choosing a file and for saving one.
class FileWindows {
  const FileWindows({required this.choose, this.save});

  /// Null when the user closes the window without choosing.
  final Future<ChosenFile?> Function() choose;

  /// Saves the text under a name the user can change and gives the file's
  /// path, or null when the window was closed. Null as a whole where the
  /// system has no such window.
  final Future<String?> Function(String name, String text)? save;
}
