// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'llm_config_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(LlmConfigController)
final llmConfigControllerProvider = LlmConfigControllerProvider._();

final class LlmConfigControllerProvider
    extends $NotifierProvider<LlmConfigController, LlmConfig> {
  LlmConfigControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'llmConfigControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$llmConfigControllerHash();

  @$internal
  @override
  LlmConfigController create() => LlmConfigController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LlmConfig value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LlmConfig>(value),
    );
  }
}

String _$llmConfigControllerHash() =>
    r'39126be44edb82effe51b33cb626169f9a2a07e2';

abstract class _$LlmConfigController extends $Notifier<LlmConfig> {
  LlmConfig build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<LlmConfig, LlmConfig>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<LlmConfig, LlmConfig>,
              LlmConfig,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
