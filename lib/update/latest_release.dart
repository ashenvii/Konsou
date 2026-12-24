import 'dart:convert';

/// Where each release says which files it has. Old Konsou reads the same
/// address, so it can never move. Only the update trial builds with another.
final latestReleaseUrl = Uri.parse(
  const String.fromEnvironment(
    'UPDATE_FEED',
    defaultValue: 'https://github.com/ashenvii/Konsou/releases/latest/download/latest.json',
  ),
);

/// The key every release is signed with, the one old Konsou trusts too.
const releaseKey = String.fromEnvironment(
  'UPDATE_KEY',
  defaultValue:
      'dW50cnVzdGVkIGNvbW1lbnQ6IG1pbmlzaWduIHB1YmxpYyBrZXk6IDlCQkIxODczQTRDMUMxOUU'
      'KUldTZXdjR2tjeGk3bTdvUGx3OHAwTzZLR0UrOTFNdFlHTFVyRlhDU1Ntby9ObXhTRlJsQVRzMG'
      'cK',
);

/// A release: its version, and the installer with its signature.
typedef Release = ({String version, Uri installer, String signature});

/// The name of the installer of [version].
String formatInstallerName(String version) => 'Konsou_${version}_x64-setup.exe';

/// Reads the [text] of latest.json. Null when it has nothing for this system or is
/// not a release.
Release? parseLatestRelease(String text) {
  final Object? json;
  try {
    json = jsonDecode(text);
  } on FormatException {
    return null;
  }
  if (json case {
    'version': final String version,
    'platforms': {
      'windows-x86_64-nsis': {
        'url': final String url,
        'signature': final String signature,
      },
    },
  }) {
    final installer = Uri.tryParse(url);
    if (installer == null || installer.scheme != latestReleaseUrl.scheme) {
      return null;
    }
    return (version: version, installer: installer, signature: signature);
  }
  return null;
}
