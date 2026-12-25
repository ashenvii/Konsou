import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/file_windows.dart';
import 'package:konsou/app/system_file_windows.dart';

void main() {
  late Directory folder;

  setUp(() => folder = Directory.systemTemp.createTempSync('konsou_save'));
  tearDown(() => folder.deleteSync(recursive: true));

  test(
    'a saved file replaces the older one and leaves nothing beside it',
    () async {
      final file = File('${folder.path}/list.xml')..writeAsStringSync('old');
      await writeWholeFile(file, 'new');
      expect(file.readAsStringSync(), 'new');
      expect(folder.listSync(), hasLength(1));
    },
  );

  test('a name typed without its ending gets it', () {
    String place(String name) => addFileEnding(
      File('${folder.path}/$name'),
      '.json',
    ).uri.pathSegments.last;
    expect(place('my list'), 'my list.json');
    expect(place('my list.json'), 'my list.json');
    expect(place('MY LIST.JSON'), 'MY LIST.JSON');
    expect(place('list 1.2'), 'list 1.2.json');
  });

  test('a file nobody was asked about is not replaced', () {
    File('${folder.path}/my list.json').writeAsStringSync('older');
    expect(
      () => addFileEnding(File('${folder.path}/my list'), '.json'),
      throwsA(isA<FileNameTaken>()),
    );
    // the window asked about this one
    expect(
      addFileEnding(File('${folder.path}/my list.json'), '.json').existsSync(),
      isTrue,
    );
  });

  test('a file that cannot be written leaves the older one', () async {
    final file = File('${folder.path}/list.xml')..writeAsStringSync('old');
    Directory('${file.path}.part').createSync();
    await expectLater(
      writeWholeFile(file, 'new'),
      throwsA(isA<FileSystemException>()),
    );
    expect(file.readAsStringSync(), 'old');
  });
}
