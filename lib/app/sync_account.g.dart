// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sync_account.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Sync and its Google sign-in as Settings shows them. Null in a build with no
/// Google sign-in.

@ProviderFor(SyncAccount)
final syncAccountProvider = SyncAccountProvider._();

/// Sync and its Google sign-in as Settings shows them. Null in a build with no
/// Google sign-in.
final class SyncAccountProvider
    extends $NotifierProvider<SyncAccount, SyncAccountState?> {
  /// Sync and its Google sign-in as Settings shows them. Null in a build with no
  /// Google sign-in.
  SyncAccountProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncAccountProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncAccountHash();

  @$internal
  @override
  SyncAccount create() => SyncAccount();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SyncAccountState? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SyncAccountState?>(value),
    );
  }
}

String _$syncAccountHash() => r'4e8b1d1141c8372e23faa91bf0d8c3385adf5fc2';

/// Sync and its Google sign-in as Settings shows them. Null in a build with no
/// Google sign-in.

abstract class _$SyncAccount extends $Notifier<SyncAccountState?> {
  SyncAccountState? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SyncAccountState?, SyncAccountState?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SyncAccountState?, SyncAccountState?>,
              SyncAccountState?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// What the cloud in the title bar shows. Null until the first run has looked
/// for a sign-in. A try after a lost connection still counts as lost until it
/// works, so nothing blinks with every try.

@ProviderFor(SyncCloudState)
final syncCloudStateProvider = SyncCloudStateProvider._();

/// What the cloud in the title bar shows. Null until the first run has looked
/// for a sign-in. A try after a lost connection still counts as lost until it
/// works, so nothing blinks with every try.
final class SyncCloudStateProvider
    extends $NotifierProvider<SyncCloudState, SyncCue?> {
  /// What the cloud in the title bar shows. Null until the first run has looked
  /// for a sign-in. A try after a lost connection still counts as lost until it
  /// works, so nothing blinks with every try.
  SyncCloudStateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncCloudStateProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncCloudStateHash();

  @$internal
  @override
  SyncCloudState create() => SyncCloudState();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SyncCue? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SyncCue?>(value),
    );
  }
}

String _$syncCloudStateHash() => r'5d442337b0a0bbfe3fcbfd4497c45489e82324ee';

/// What the cloud in the title bar shows. Null until the first run has looked
/// for a sign-in. A try after a lost connection still counts as lost until it
/// works, so nothing blinks with every try.

abstract class _$SyncCloudState extends $Notifier<SyncCue?> {
  SyncCue? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SyncCue?, SyncCue?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SyncCue?, SyncCue?>,
              SyncCue?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Whether the lamp and the house in the title bar are lit: always, but while
/// sync has lost its connection.

@ProviderFor(sceneLit)
final sceneLitProvider = SceneLitProvider._();

/// Whether the lamp and the house in the title bar are lit: always, but while
/// sync has lost its connection.

final class SceneLitProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether the lamp and the house in the title bar are lit: always, but while
  /// sync has lost its connection.
  SceneLitProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sceneLitProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sceneLitHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return sceneLit(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$sceneLitHash() => r'd90dae3f5549ec217c668704e3ebb00f9b389fa0';
