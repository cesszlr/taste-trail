import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'quick_tags_provider.g.dart';

const String quickTagsPrefKey = 'taste_trail_quick_tags';

const List<String> defaultQuickTags = <String>[
  '热乎',
  '不辣',
  '一人食',
  '适合聚餐',
  '性价比高',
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

  Future<void> reorderTags(int oldIndex, int newIndex) async {
    if (oldIndex < 0 ||
        oldIndex >= state.length ||
        newIndex < 0 ||
        newIndex >= state.length ||
        oldIndex == newIndex) {
      return;
    }
    _mutated = true;
    final List<String> next = List<String>.of(state);
    final String moved = next.removeAt(oldIndex);
    next.insert(newIndex, moved);
    state = List<String>.unmodifiable(next);
    await _persist();
  }

  Future<void> setOrder(List<String> ordered) async {
    final List<String> cleaned = <String>[];
    for (final String item in ordered) {
      final String trimmed = item.trim();
      if (trimmed.isNotEmpty && !cleaned.contains(trimmed)) {
        cleaned.add(trimmed);
      }
    }
    _mutated = true;
    state = List<String>.unmodifiable(cleaned);
    await _persist();
  }

  Future<void> _persist() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(quickTagsPrefKey, state);
  }
}
