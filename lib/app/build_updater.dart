import 'dart:io';

import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:http/http.dart' as http;

import '../update/app_updater.dart';

/// The updater of the Konsou the installer put here, which has its
/// uninstaller beside it. Null for any other: a build run from its folder
/// must not write over the installed one.
AppUpdater? buildUpdater(http.Client client, Directory folder, String version) {
  if (!kReleaseMode || !Platform.isWindows) return null;
  final separator = Platform.pathSeparator;
  final here = File(Platform.resolvedExecutable).parent.path;
  if (!File('$here${separator}uninstall.exe').existsSync()) return null;
  return AppUpdater(
    client: client,
    folder: Directory('${folder.path}${separator}updates'),
    version: version,
    startInstaller: (installer, arguments) async {
      await Process.start(
        installer.path,
        arguments,
        // not in the folder it is about to change
        workingDirectory: installer.parent.path,
        mode: ProcessStartMode.detached,
      );
    },
  );
}
