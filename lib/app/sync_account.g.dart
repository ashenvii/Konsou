// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sync_account.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The question a sign-in stops at when this device and Drive both hold titles
/// the other lacks: how the two lists meet. Null while there is none.

@ProviderFor(JoinQuestion)
final joinQuestionProvider = JoinQuestionProvider._();

/// The question a sign-in stops at when this device and Drive both hold titles
/// the other lacks: how the two lists meet. Null while there is none.
final class JoinQuestionProvider
    extends $NotifierProvider<JoinQuestion, ListsMet?> {
  /// The question a sign-in stops at when this device and Drive both hold titles
  /// the other lacks: how the two lists meet. Null while there is none.
  JoinQuestionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'joinQuestionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$joinQuestionHash();

  @$internal
  @override
  JoinQuestion create() => JoinQuestion();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ListsMet? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ListsMet?>(value),
    );
  }
}

String _$joinQuestionHash() => r'1b6d19ef62e3c931839819caa07c61654c8d6ad3';

/// The question a sign-in stops at when this device and Drive both hold titles
/// the other lacks: how the two lists meet. Null while there is none.

abstract class _$JoinQuestion extends $Notifier<ListsMet?> {
  ListsMet? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ListsMet?, ListsMet?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ListsMet?, ListsMet?>,
              ListsMet?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The email of the account signed in to, null when there is none.

@ProviderFor(accountEmail)
final accountEmailProvider = AccountEmailProvider._();

/// The email of the account signed in to, null when there is none.

final class AccountEmailProvider
    extends $FunctionalProvider<AsyncValue<String?>, String?, FutureOr<String?>>
    with $FutureModifier<String?>, $FutureProvider<String?> {
  /// The email of the account signed in to, null when there is none.
  AccountEmailProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'accountEmailProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accountEmailHash();

  @$internal
  @override
  $FutureProviderElement<String?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<String?> create(Ref ref) {
    return accountEmail(ref);
  }
}

String _$accountEmailHash() => r'2903d8c54d11412de069937b292761534fcc987f';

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

String _$syncAccountHash() => r'af89d06c9b73c3a89469f0ff2d5f5b432ef472e3';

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
