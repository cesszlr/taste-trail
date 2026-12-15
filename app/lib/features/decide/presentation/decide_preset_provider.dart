import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'decide_preset_provider.g.dart';

class DecidePreset {
  const DecidePreset({
    this.collectionId,
    this.chips = const <String>{},
    this.queryText,
    this.clearCollection = false,
  });

  final String? collectionId;
  final Set<String> chips;
  final String? queryText;
  final bool clearCollection;
}

@Riverpod(keepAlive: true)
class DecidePresetController extends _$DecidePresetController {
  @override
  DecidePreset? build() => null;

  void setPreset(DecidePreset preset) {
    state = preset;
  }

  void clear() {
    state = null;
  }
}
