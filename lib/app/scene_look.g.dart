// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'scene_look.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The season the pictures are in today. Read again whenever the app comes back
/// to the front, so one left open turns with the year.

@ProviderFor(sceneSeason)
final sceneSeasonProvider = SceneSeasonProvider._();

/// The season the pictures are in today. Read again whenever the app comes back
/// to the front, so one left open turns with the year.

final class SceneSeasonProvider
    extends $FunctionalProvider<SceneSeason, SceneSeason, SceneSeason>
    with $Provider<SceneSeason> {
  /// The season the pictures are in today. Read again whenever the app comes back
  /// to the front, so one left open turns with the year.
  SceneSeasonProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sceneSeasonProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sceneSeasonHash();

  @$internal
  @override
  $ProviderElement<SceneSeason> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SceneSeason create(Ref ref) {
    return sceneSeason(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SceneSeason value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SceneSeason>(value),
    );
  }
}

String _$sceneSeasonHash() => r'7b6452ddf987f8bbd1cfa7898cf6fe930693bfef';

/// How the picture behind the bar and a phone's heading looks now.

@ProviderFor(sceneLook)
final sceneLookProvider = SceneLookProvider._();

/// How the picture behind the bar and a phone's heading looks now.

final class SceneLookProvider
    extends $FunctionalProvider<SceneLook, SceneLook, SceneLook>
    with $Provider<SceneLook> {
  /// How the picture behind the bar and a phone's heading looks now.
  SceneLookProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sceneLookProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sceneLookHash();

  @$internal
  @override
  $ProviderElement<SceneLook> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SceneLook create(Ref ref) {
    return sceneLook(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SceneLook value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SceneLook>(value),
    );
  }
}

String _$sceneLookHash() => r'748e105206dda8d66de5b0e94685d59aefa4b8b9';
