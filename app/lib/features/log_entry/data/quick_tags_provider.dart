import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'quick_tags_provider.g.dart';

const String quickTagsPrefKey = 'taste_trail_quick_tags';

const List<String> defaultQuickTags = <String>[
  '热乎',
  '不辣',
  '一人食',
  '适合约会',
  '聚餐适合',
  '性价比高',
  '深夜食堂',
  '需排队',
];

@Riverpod(keepAlive: true)
class QuickTags extends _$QuickTags {
  bool _mutated = false;

  @override
  List<String> build() {
    _loadSaved();
    return defaultQuickTags;
  }

  Future<void> _loadSaved() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (_mutated || !ref.mounted) return;
    final List<String>? raw = prefs.getStringList(quickTagsPrefKey);
    if (raw == null) return;
    final List<String> cleaned = <String>[];
    for (final String item in raw) {
      final String trimmed = item.trim();
      if (trimmed.isNotEmpty && !cleaned.contains(trimmed)) {
        cleaned.add(trimmed);
      }
    }
    state = cleaned;
  }

  Future<void> addTag(String raw) async {
    final String name = raw.trim();
    if (name.isEmpty) return;
    _mutated = true;
    if (!state.contains(name)) {
      state = <String>[...state, name];
    }
    await _persist();
  }

  Future<void> removeTag(String name) async {
    _mutated = true;
    if (!state.contains(name)) return;
    state = state.where((String t) => t != name).toList(growable: false);
    await _persist();
  }

  Future<void> _persist() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(quickTagsPrefKey, state);
  }
}
