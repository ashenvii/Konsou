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

String _$syncAccountHash() => r'8591e240265b793c390e3d9afe524a06d79af2de';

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
