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

String _$syncAccountHash() => r'7c2f9a68da2d37b030b90ede0fd1c3b71cf7f555';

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
