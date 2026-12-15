// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'quick_tags_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(QuickTags)
final quickTagsProvider = QuickTagsProvider._();

final class QuickTagsProvider
    extends $NotifierProvider<QuickTags, List<String>> {
  QuickTagsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'quickTagsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$quickTagsHash();

  @$internal
  @override
  QuickTags create() => QuickTags();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<String>>(value),
    );
  }
}

String _$quickTagsHash() => r'b0168fdd4be7ad6404afc32fce570c7a3ee6b13a';

abstract class _$QuickTags extends $Notifier<List<String>> {
  List<String> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<String>, List<String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<String>, List<String>>,
              List<String>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
