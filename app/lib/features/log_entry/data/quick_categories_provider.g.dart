// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'quick_categories_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(QuickCategories)
final quickCategoriesProvider = QuickCategoriesProvider._();

final class QuickCategoriesProvider
    extends $NotifierProvider<QuickCategories, List<String>> {
  QuickCategoriesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'quickCategoriesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$quickCategoriesHash();

  @$internal
  @override
  QuickCategories create() => QuickCategories();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<String>>(value),
    );
  }
}

String _$quickCategoriesHash() => r'5c4c0718cf030679ad737650b746ad9bb219c8f9';

abstract class _$QuickCategories extends $Notifier<List<String>> {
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
