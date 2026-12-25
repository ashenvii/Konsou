// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'support_actions.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The [SupportActions] of this device.
// kept, since it knows what is on its way up

@ProviderFor(supportActions)
final supportActionsProvider = SupportActionsProvider._();

/// The [SupportActions] of this device.
// kept, since it knows what is on its way up

final class SupportActionsProvider
    extends $FunctionalProvider<SupportActions, SupportActions, SupportActions>
    with $Provider<SupportActions> {
  /// The [SupportActions] of this device.
  // kept, since it knows what is on its way up
  SupportActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'supportActionsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$supportActionsHash();

  @$internal
  @override
  $ProviderElement<SupportActions> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SupportActions create(Ref ref) {
    return supportActions(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SupportActions value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SupportActions>(value),
    );
  }
}

String _$supportActionsHash() => r'0ed374305dfceae637220bc42421e6f0f0689faa';
