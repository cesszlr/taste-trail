// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'llm_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(aiRecommenderService)
final aiRecommenderServiceProvider = AiRecommenderServiceProvider._();

final class AiRecommenderServiceProvider
    extends
        $FunctionalProvider<
          AiRecommenderService,
          AiRecommenderService,
          AiRecommenderService
        >
    with $Provider<AiRecommenderService> {
  AiRecommenderServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'aiRecommenderServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$aiRecommenderServiceHash();

  @$internal
  @override
  $ProviderElement<AiRecommenderService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AiRecommenderService create(Ref ref) {
    return aiRecommenderService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AiRecommenderService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AiRecommenderService>(value),
    );
  }
}

String _$aiRecommenderServiceHash() =>
    r'3a7b5a6d102f706660ff351b4e2394136a1a7e9b';
