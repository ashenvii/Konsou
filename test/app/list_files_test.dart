import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:konsou/app/file_windows.dart';
import 'package:konsou/app/keys.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/app/list_files.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/services.dart';
import 'package:konsou/app/settings_providers.dart';
import 'package:konsou/app/toast_host.dart';
import 'package:konsou/app/toast_words.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/sync/sync_record.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/detail_rows.dart';
import '../support/fake_google.dart';
import '../support/sync_rows.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory folder;
  late Databases databases;
  late ProviderContainer container;
  ChosenFile? picked;
  String? savesTo;
  Object? saveFails;
  final saved = <(String, String)>[];
  final opened = <Uri>[];

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    folder = Directory.systemTemp.createTempSync('konsou_list_files');
    databases = await openDatabases(folder);
    picked = null;
    savesTo = '${folder.path}/out/file';
    saveFails = null;
    saved.clear();
    opened.clear();
    final services = Services(
      databases: databases,
      keys: const Keys(
        malClientId: '',
        googleClientId: '',
        googleClientSecret: '',
      ),
      coversFolder: Directory('${folder.path}/covers'),
      client: MockClient((_) async => http.Response('', 404)),
      tokenStore: MemoryTokenStore(),
      openBrowser: (url) async => opened.add(url),
      fileWindows: FileWindows(
        choose: () async => picked,
        save: (name, text) async {
          if (saveFails case final error?) throw error;
          saved.add((name, text));
          return savesTo;
        },
      ),
    );
    container = ProviderContainer(
      overrides: [
        servicesProvider.overrideWithValue(services),
        coverStoreProvider.overrideWithValue(null),
      ],
    );
    addTearDown(container.dispose);
  });

  tearDown(() async {
    await databases.close();
    folder.deleteSync(recursive: true);
  });

  ListFiles files() => container.read(listFilesProvider.notifier);
  ListFilesState state() => container.read(listFilesProvider);
  String? toast() => container.read(toastHostProvider).shown?.text;
  Future<List<String>> names() async => [
    for (final row in await container.read(libraryRowsProvider.future))
      row.name,
  ]..sort();
  Future<List<LocalCopy>> copies() =>
      container.read(localCopiesProvider.future);

  void pick(String name, String text) =>
      picked = (name: name, bytes: utf8.encode(text));

  String backupOf(List<Map<String, Object?>> entries) =>
      SyncRecord(entries: entries).toJson();

  test('a closed window changes nothing', () async {
    await files().choose();
    expect(state(), (job: null, chosen: null, saved: null));
    expect(toast(), isNull);
  });

  test('the job shows once a file is chosen, not while the window is '
      'open', () async {
    final jobs = <ListJob?>[];
    container.listen(
      listFilesProvider.select((files) => files.job),
      (_, job) => jobs.add(job),
    );
    await files().choose();
    expect(jobs, isEmpty);
    pick('list.json', backupOf([buildEntry('y', malId: 2)]));
    await files().choose();
    expect(jobs, [ListJob.reading, null]);
  });

  test('a chosen list is counted, and nothing is added yet', () async {
    await addEntry(databases, 'a', name: 'Alpha', malId: 1);
    pick(
      'list.json',
      backupOf([buildEntry('x', malId: 1), buildEntry('y', malId: 2)]),
    );
    await files().choose();
    expect(state().chosen!.fileName, 'list.json');
    expect(state().chosen!.counts, (added: 1, kept: 1, unread: 0));
    expect(await names(), ['Alpha']);
    expect(await copies(), isEmpty);
  });

  test('adding saves a copy first, then shows the new titles', () async {
    await addEntry(databases, 'a', name: 'Alpha', malId: 1);
    expect(await names(), hasLength(1));
    pick('list.json', backupOf([buildEntry('y', malId: 2)]));
    await files().choose();
    await files().add();
    expect(await names(), hasLength(2));
    expect(toast(), formatTitlesAdded(1).text);
    expect(state().chosen, isNull);
    final copy = (await copies()).single;
    expect(copy.isExtra, isTrue);
    expect(copy.titles, 1);
  });

  test('a file that is no list says so', () async {
    pick('notes.txt', 'milk, eggs');
    await files().choose();
    expect(state(), (job: null, chosen: null, saved: null));
    expect(toast(), 'No list in that file');
  });

  test('an export says what it left out and opens its folder', () async {
    await addEntry(databases, 'a', name: 'Alpha', malId: 1);
    await addEntry(databases, 'b', name: 'Bravo');
    await files().exportForMal();
    final (name, text) = saved.single;
    expect(name, matches(r'^Konsou list \d{4}-\d\d-\d\d\.xml$'));
    expect(text, contains('<series_animedb_id>1</series_animedb_id>'));
    expect(state().saved!.written, 1);
    expect(state().saved!.leftOut.single.name, 'Bravo');
    await files().openFolder();
    expect(opened.single.path, endsWith('/out/'));
    files().close();
    expect(state().saved, isNull);
  });

  test('a backup comes back in through Import', () async {
    await addEntry(databases, 'a', name: 'Alpha', malId: 1);
    await files().backUp();
    expect(toast(), backupSavedToast.text);
    await databases.record.customStatement('DELETE FROM entry');
    pick('backup.json', saved.single.$2);
    await files().choose();
    expect(state().chosen!.counts, (added: 1, kept: 0, unread: 0));
  });

  test('a save window closed or failing leaves no box open', () async {
    await addEntry(databases, 'a', name: 'Alpha', malId: 1);
    savesTo = null;
    await files().exportForMal();
    expect(state().saved, isNull);
    expect(toast(), isNull);
    saveFails = const FileSystemException('disk full');
    await files().backUp();
    expect(toast(), fileFailedToast.text);
    expect(state().job, isNull);
    saveFails = const FileNameTaken();
    await files().backUp();
    expect(
      container.read(toastHostProvider).shown?.detail,
      nameTakenToast.detail,
    );
  });

  test('going back to a copy, and back again to how it was', () async {
    await addEntry(databases, 'a', name: 'Alpha', malId: 1);
    pick('list.json', backupOf([buildEntry('y', malId: 2)]));
    await files().choose();
    await files().add();
    final before = (await copies()).single;

    await files().goBackTo(before);
    expect(await names(), ['Alpha']);
    expect(toast(), formatRestored(1).text);

    final all = await copies();
    expect(all, hasLength(2));
    await files().goBackTo(all.firstWhere((copy) => copy.titles == 2));
    expect(await names(), hasLength(2));
  });

  test('the oldest extra copy can be gone back to', () async {
    await addEntry(databases, 'a', name: 'Alpha', malId: 1);
    for (var malId = 2; malId < 5; malId++) {
      pick('list.json', backupOf([buildEntry('x$malId', malId: malId)]));
      await files().choose();
      await files().add();
    }
    final oldest = (await copies()).last;
    expect(oldest.titles, 1);
    await files().goBackTo(oldest);
    expect(toast(), formatRestored(1).text);
    expect(await names(), ['Alpha']);
  });

  test('a copy that is gone leaves the library as it is', () async {
    await addEntry(databases, 'a', name: 'Alpha', malId: 1);
    await files().goBackTo((
      file: File('${folder.path}/gone.sqlite'),
      savedAt: DateTime(2026),
      isExtra: false,
      before: null,
      titles: 9,
      since: (added: 0, removed: 0, watched: 0, changed: 0),
    ));
    expect(toast(), restoreFailedToast.text);
    expect(await names(), ['Alpha']);
    expect(state().job, isNull);
  });
}
