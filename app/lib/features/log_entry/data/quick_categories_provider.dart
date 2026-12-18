import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'quick_categories_provider.g.dart';

const String quickCategoriesPrefKey = 'taste_trail_quick_categories';

const List<String> defaultQuickCategories = <String>[
  '中餐',
  '火锅',
  '粉面快餐',
  '烧烤',
  '咖啡甜品',
];

@Riverpod(keepAlive: true)
class QuickCategories extends _$QuickCategories {
  bool _mutated = false;

  @override
  List<String> build() {
    _loadSaved();
    return defaultQuickCategories;
  }

  Future<void> _loadSaved() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (_mutated || !ref.mounted) return;
    final List<String>? raw = prefs.getStringList(quickCategoriesPrefKey);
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

  Future<void> addCategory(String raw) async {
    final String name = raw.trim();
    if (name.isEmpty) return;
    _mutated = true;
    if (!state.contains(name)) {
      state = <String>[...state, name];
    }
    await _persist();
  }

  Future<void> removeCategory(String name) async {
    _mutated = true;
    if (!state.contains(name)) return;
    state = state.where((String c) => c != name).toList(growable: false);
    await _persist();
  }

  Future<void> reorderCategories(int oldIndex, int newIndex) async {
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
    await prefs.setStringList(quickCategoriesPrefKey, state);
  }
}
