// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'settings_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// A setting that is on or off, kept in the record under [key]. Null until it
/// is read, off when it was never set. It never syncs, so one read is enough.

@ProviderFor(SwitchSetting)
final switchSettingProvider = SwitchSettingFamily._();

/// A setting that is on or off, kept in the record under [key]. Null until it
/// is read, off when it was never set. It never syncs, so one read is enough.
final class SwitchSettingProvider
    extends $NotifierProvider<SwitchSetting, bool?> {
  /// A setting that is on or off, kept in the record under [key]. Null until it
  /// is read, off when it was never set. It never syncs, so one read is enough.
  SwitchSettingProvider._({
    required SwitchSettingFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'switchSettingProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$switchSettingHash();

  @override
  String toString() {
    return r'switchSettingProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  SwitchSetting create() => SwitchSetting();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is SwitchSettingProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$switchSettingHash() => r'1fab4cef8235a434c18419bec1b25028de6f5712';

/// A setting that is on or off, kept in the record under [key]. Null until it
/// is read, off when it was never set. It never syncs, so one read is enough.

final class SwitchSettingFamily extends $Family
    with $ClassFamilyOverride<SwitchSetting, bool?, bool?, bool?, String> {
  SwitchSettingFamily._()
    : super(
        retry: null,
        name: r'switchSettingProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  /// A setting that is on or off, kept in the record under [key]. Null until it
  /// is read, off when it was never set. It never syncs, so one read is enough.

  SwitchSettingProvider call(String key) =>
      SwitchSettingProvider._(argument: key, from: this);

  @override
  String toString() => r'switchSettingProvider';
}

/// A setting that is on or off, kept in the record under [key]. Null until it
/// is read, off when it was never set. It never syncs, so one read is enough.

abstract class _$SwitchSetting extends $Notifier<bool?> {
  late final _$args = ref.$arg as String;
  String get key => _$args;

  bool? build(String key);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool?, bool?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool?, bool?>,
              bool?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// Which title name every page shows, null until it is read. A pick on another
/// device comes in with a sync.

@ProviderFor(TitleNames)
final titleNamesProvider = TitleNamesProvider._();

/// Which title name every page shows, null until it is read. A pick on another
/// device comes in with a sync.
final class TitleNamesProvider
    extends $NotifierProvider<TitleNames, TitleLanguage?> {
  /// Which title name every page shows, null until it is read. A pick on another
  /// device comes in with a sync.
  TitleNamesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'titleNamesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$titleNamesHash();

  @$internal
  @override
  TitleNames create() => TitleNames();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TitleLanguage? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TitleLanguage?>(value),
    );
  }
}

String _$titleNamesHash() => r'871cdfe3ae02acf0e49da351dc23490c384b87e4';

/// Which title name every page shows, null until it is read. A pick on another
/// device comes in with a sync.

abstract class _$TitleNames extends $Notifier<TitleLanguage?> {
  TitleLanguage? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<TitleLanguage?, TitleLanguage?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<TitleLanguage?, TitleLanguage?>,
              TitleLanguage?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// How many titles are on the list, as it changes.

@ProviderFor(titleCount)
final titleCountProvider = TitleCountProvider._();

/// How many titles are on the list, as it changes.

final class TitleCountProvider
    extends $FunctionalProvider<AsyncValue<int>, int, Stream<int>>
    with $FutureModifier<int>, $StreamProvider<int> {
  /// How many titles are on the list, as it changes.
  TitleCountProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'titleCountProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$titleCountHash();

  @$internal
  @override
  $StreamProviderElement<int> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<int> create(Ref ref) {
    return titleCount(ref);
  }
}

String _$titleCountHash() => r'57db874eb05220dd65a4626f87b95a4817d533de';

/// Whether this system has a window for saving a file.

@ProviderFor(canSaveFiles)
final canSaveFilesProvider = CanSaveFilesProvider._();

/// Whether this system has a window for saving a file.

final class CanSaveFilesProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether this system has a window for saving a file.
  CanSaveFilesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'canSaveFilesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$canSaveFilesHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return canSaveFiles(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$canSaveFilesHash() => r'b99122f35ee1e18b7e309aff301f12893869c36c';

/// The saved copies of the record, newest first.

@ProviderFor(localCopies)
final localCopiesProvider = LocalCopiesProvider._();

/// The saved copies of the record, newest first.

final class LocalCopiesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<LocalCopy>>,
          List<LocalCopy>,
          FutureOr<List<LocalCopy>>
        >
    with $FutureModifier<List<LocalCopy>>, $FutureProvider<List<LocalCopy>> {
  /// The saved copies of the record, newest first.
  LocalCopiesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'localCopiesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$localCopiesHash();

  @$internal
  @override
  $FutureProviderElement<List<LocalCopy>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<LocalCopy>> create(Ref ref) {
    return localCopies(ref);
  }
}

String _$localCopiesHash() => r'9bba048ed9f190d1742289bb912cfab9d697a4c0';

/// How many bytes of covers and pictures are kept, null when this build
/// keeps none.

@ProviderFor(coversSize)
final coversSizeProvider = CoversSizeProvider._();

/// How many bytes of covers and pictures are kept, null when this build
/// keeps none.

final class CoversSizeProvider
    extends $FunctionalProvider<AsyncValue<int?>, int?, FutureOr<int?>>
    with $FutureModifier<int?>, $FutureProvider<int?> {
  /// How many bytes of covers and pictures are kept, null when this build
  /// keeps none.
  CoversSizeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'coversSizeProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$coversSizeHash();

  @$internal
  @override
  $FutureProviderElement<int?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<int?> create(Ref ref) {
    return coversSize(ref);
  }
}

String _$coversSizeHash() => r'55c0bdc47a3f08e1f008e7c72718dfbf9134a8e0';

/// Deletes every kept cover and picture. Kept alive: nothing watches it, and it
/// still has the covers read again once they are gone.

@ProviderFor(clearCovers)
final clearCoversProvider = ClearCoversProvider._();

/// Deletes every kept cover and picture. Kept alive: nothing watches it, and it
/// still has the covers read again once they are gone.

final class ClearCoversProvider
    extends
        $FunctionalProvider<
          Future<void> Function(),
          Future<void> Function(),
          Future<void> Function()
        >
    with $Provider<Future<void> Function()> {
  /// Deletes every kept cover and picture. Kept alive: nothing watches it, and it
  /// still has the covers read again once they are gone.
  ClearCoversProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'clearCoversProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$clearCoversHash();

  @$internal
  @override
  $ProviderElement<Future<void> Function()> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Future<void> Function() create(Ref ref) {
    return clearCovers(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Future<void> Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Future<void> Function()>(value),
    );
  }
}

String _$clearCoversHash() => r'30bbf4023ca54bfe6f2cd7e44eaec5ab33e3e667';

/// The app's version, "1.0.0".

@ProviderFor(appVersion)
final appVersionProvider = AppVersionProvider._();

/// The app's version, "1.0.0".

final class AppVersionProvider
    extends $FunctionalProvider<AsyncValue<String>, String, FutureOr<String>>
    with $FutureModifier<String>, $FutureProvider<String> {
  /// The app's version, "1.0.0".
  AppVersionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appVersionProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appVersionHash();

  @$internal
  @override
  $FutureProviderElement<String> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<String> create(Ref ref) {
    return appVersion(ref);
  }
}

String _$appVersionHash() => r'ba3c22ffcbb681a34abb9097ad16cde90c9e2247';

/// Reads what this run has logged, null when there is no log.

@ProviderFor(logReader)
final logReaderProvider = LogReaderProvider._();

/// Reads what this run has logged, null when there is no log.

final class LogReaderProvider
    extends
        $FunctionalProvider<
          Future<String?> Function(),
          Future<String?> Function(),
          Future<String?> Function()
        >
    with $Provider<Future<String?> Function()> {
  /// Reads what this run has logged, null when there is no log.
  LogReaderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'logReaderProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$logReaderHash();

  @$internal
  @override
  $ProviderElement<Future<String?> Function()> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Future<String?> Function() create(Ref ref) {
    return logReader(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Future<String?> Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Future<String?> Function()>(value),
    );
  }
}

String _$logReaderHash() => r'2c329f20e8ef669c3d9be6b49a46e7b2c23616c3';

/// A request for the keyboard in Settings' search, as Ctrl F makes; the count
/// makes a repeat fire.

@ProviderFor(SettingsFindRequest)
final settingsFindRequestProvider = SettingsFindRequestProvider._();

/// A request for the keyboard in Settings' search, as Ctrl F makes; the count
/// makes a repeat fire.
final class SettingsFindRequestProvider
    extends $NotifierProvider<SettingsFindRequest, int> {
  /// A request for the keyboard in Settings' search, as Ctrl F makes; the count
  /// makes a repeat fire.
  SettingsFindRequestProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'settingsFindRequestProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$settingsFindRequestHash();

  @$internal
  @override
  SettingsFindRequest create() => SettingsFindRequest();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$settingsFindRequestHash() =>
    r'3d3dd3be8a9c02d7b75de2fbd32171aae749bdc5';

/// A request for the keyboard in Settings' search, as Ctrl F makes; the count
/// makes a repeat fire.

abstract class _$SettingsFindRequest extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int, int>,
              int,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The part of Settings last asked for, for a page that is open already; the
/// count makes a repeat fire.

@ProviderFor(SettingsPartRequest)
final settingsPartRequestProvider = SettingsPartRequestProvider._();

/// The part of Settings last asked for, for a page that is open already; the
/// count makes a repeat fire.
final class SettingsPartRequestProvider
    extends
        $NotifierProvider<SettingsPartRequest, ({int count, String part})?> {
  /// The part of Settings last asked for, for a page that is open already; the
  /// count makes a repeat fire.
  SettingsPartRequestProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'settingsPartRequestProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$settingsPartRequestHash();

  @$internal
  @override
  SettingsPartRequest create() => SettingsPartRequest();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(({int count, String part})? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<({int count, String part})?>(value),
    );
  }
}

String _$settingsPartRequestHash() =>
    r'c949d114f208b97d4b86783abd62d1c246b875b6';

/// The part of Settings last asked for, for a page that is open already; the
/// count makes a repeat fire.

abstract class _$SettingsPartRequest
    extends $Notifier<({int count, String part})?> {
  ({int count, String part})? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<({int count, String part})?, ({int count, String part})?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                ({int count, String part})?,
                ({int count, String part})?
              >,
              ({int count, String part})?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
