// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'appearance_choice.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// What was saved on this device, read by `main` before anything is drawn.

@ProviderFor(savedAppearance)
final savedAppearanceProvider = SavedAppearanceProvider._();

/// What was saved on this device, read by `main` before anything is drawn.

final class SavedAppearanceProvider
    extends
        $FunctionalProvider<
          AppearanceSetting,
          AppearanceSetting,
          AppearanceSetting
        >
    with $Provider<AppearanceSetting> {
  /// What was saved on this device, read by `main` before anything is drawn.
  SavedAppearanceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'savedAppearanceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$savedAppearanceHash();

  @$internal
  @override
  $ProviderElement<AppearanceSetting> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AppearanceSetting create(Ref ref) {
    return savedAppearance(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppearanceSetting value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppearanceSetting>(value),
    );
  }
}

String _$savedAppearanceHash() => r'ec73346a65dc54ac1992c3c3b856de39947c29cd';

/// The colors the app is in, and the one place that changes them: at a press,
/// at an hour, or with the device.

@ProviderFor(AppearanceChoice)
final appearanceChoiceProvider = AppearanceChoiceProvider._();

/// The colors the app is in, and the one place that changes them: at a press,
/// at an hour, or with the device.
final class AppearanceChoiceProvider
    extends $NotifierProvider<AppearanceChoice, AppearanceSetting> {
  /// The colors the app is in, and the one place that changes them: at a press,
  /// at an hour, or with the device.
  AppearanceChoiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appearanceChoiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appearanceChoiceHash();

  @$internal
  @override
  AppearanceChoice create() => AppearanceChoice();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppearanceSetting value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppearanceSetting>(value),
    );
  }
}

String _$appearanceChoiceHash() => r'2d0e93709a7cb5ab795fab2ed64a7e9a3a87e87a';

/// The colors the app is in, and the one place that changes them: at a press,
/// at an hour, or with the device.

abstract class _$AppearanceChoice extends $Notifier<AppearanceSetting> {
  AppearanceSetting build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AppearanceSetting, AppearanceSetting>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AppearanceSetting, AppearanceSetting>,
              AppearanceSetting,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
