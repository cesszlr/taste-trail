import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/shop_status.dart';
import '../../../core/theme/taste_trail_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../decide/presentation/decide_preset_provider.dart';
import '../../log_entry/presentation/quick_log_sheet.dart';
import '../../shop_map/domain/shop_map_filter.dart';
import '../data/shop_repository_provider.dart';
import '../domain/shop_aggregate.dart';

enum _LibrarySort { recent, stalest, cheapest }

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  static const List<String> _scenarioChips = <String>[
    '降温喝热汤',
    '40天没去的老店',
    '双人约饭',
  ];

  static const List<(String, ShopStatus?)> _statusTabs = <(String, ShopStatus?)>[
    ('全部', null),
    ('心头好', ShopStatus.mustRevisit),
    ('可再去', ShopStatus.casual),
    ('想去', ShopStatus.wishlist),
    ('止于一刷', ShopStatus.triedOnce),
    ('不再去', ShopStatus.avoided),
  ];

  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  String _selectedCollectionId = 'all';
  ShopStatus? _statusFilter;
  final Set<String> _selectedTags = <String>{};
  _LibrarySort _sort = _LibrarySort.recent;
  bool _searchOpen = false;
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _cycleSort() {
    setState(() {
      _sort = switch (_sort) {
        _LibrarySort.recent => _LibrarySort.stalest,
        _LibrarySort.stalest => _LibrarySort.cheapest,
        _LibrarySort.cheapest => _LibrarySort.recent,
      };
    });
  }

  String get _sortLabel => switch (_sort) {
        _LibrarySort.recent => '按最近打卡',
        _LibrarySort.stalest => '最久未去',
        _LibrarySort.cheapest => '人均从低到高',
      };

  void _toggleSearch() {
    setState(() {
      _searchOpen = !_searchOpen;
      if (!_searchOpen) {
        _searchController.clear();
        _searchQuery = '';
      }
    });
    if (_searchOpen) {
      _searchFocusNode.requestFocus();
    }
  }

  bool _matchesSearch(ShopAggregate agg, String query) {
    final String q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    final shop = agg.shop;
    return shop.name.toLowerCase().contains(q) ||
        shop.area.toLowerCase().contains(q) ||
        shop.category.toLowerCase().contains(q) ||
        shop.note.toLowerCase().contains(q) ||
        shop.tags.any((String t) => t.toLowerCase().contains(q)) ||
        shop.mustOrder.any((String d) => d.toLowerCase().contains(q)) ||
        shop.avoid.any((String d) => d.toLowerCase().contains(q));
  }

  bool _matchesCollection(ShopAggregate agg, String collectionId) {
    return collectionId == 'all' ||
        agg.collections.any((TasteCollection col) => col.id == collectionId);
  }

  bool _matchesFilters(
    ShopAggregate agg, {
    required String collectionId,
    required Set<String> tags,
  }) {
    final bool okCol = _matchesCollection(agg, collectionId);
    final bool okStatus =
        _statusFilter == null || agg.shop.status == _statusFilter;
    final bool okQuery = _matchesSearch(agg, _searchQuery);
    final bool okTags =
        tags.isEmpty ||
        tags.every((String tag) => agg.shop.tags.contains(tag));
    return okCol && okStatus && okQuery && okTags;
  }

  List<({String tag, int count})> _collectTagCounts(
    List<ShopAggregate> collectionShops,
  ) {
    final Map<String, int> counts = <String, int>{};
    for (final ShopAggregate agg in collectionShops) {
      for (final String raw in agg.shop.tags) {
        final String tag = raw.trim();
        if (tag.isEmpty) continue;
        counts[tag] = (counts[tag] ?? 0) + 1;
      }
    }
    final List<({String tag, int count})> items = counts.entries
        .map((MapEntry<String, int> e) => (tag: e.key, count: e.value))
        .toList();
    items.sort((
      ({String tag, int count}) a,
      ({String tag, int count}) b,
    ) {
      final int byCount = b.count.compareTo(a.count);
      if (byCount != 0) return byCount;
      return a.tag.compareTo(b.tag);
    });
    return items;
  }

  void _selectCollection(String collectionId, List<ShopAggregate> allShops) {
    final Set<String> nextAvailableTags = allShops
        .where((ShopAggregate agg) => _matchesCollection(agg, collectionId))
        .expand((ShopAggregate agg) => agg.shop.tags)
        .map((String t) => t.trim())
        .where((String t) => t.isNotEmpty)
        .toSet();
    setState(() {
      _selectedCollectionId = collectionId;
      _selectedTags.retainAll(nextAvailableTags);
    });
  }

  Future<void> _openTagFilterSheet({
    required List<ShopAggregate> allShops,
    required List<({String tag, int count})> availableTags,
  }) async {
    final TasteTrailColors c = context.ttColors;
    final Set<String> draftSelected = Set<String>.from(_selectedTags);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: c.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (BuildContext sheetCtx) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setSheetState) {
            final int matchCount = allShops
                .where(
                  (ShopAggregate agg) => _matchesFilters(
                    agg,
                    collectionId: _selectedCollectionId,
                    tags: draftSelected,
                  ),
                )
                .length;

            return Padding(
              padding: EdgeInsets.fromLTRB(
                TasteTrailSpacing.lg,
                TasteTrailSpacing.sm,
                TasteTrailSpacing.lg,
                MediaQuery.viewPaddingOf(ctx).bottom + TasteTrailSpacing.lg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: c.borderSubtle,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  const SizedBox(height: TasteTrailSpacing.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        '按标签筛选',
                        style: TasteTrailTypography.serif(
                          color: c.textPrimary,
                          fontSize: 17,
                        ),
                      ),
                      GestureDetector(
                        key: const Key('tag_filter_reset_button'),
                        onTap: draftSelected.isEmpty
                            ? null
                            : () => setSheetState(() => draftSelected.clear()),
                        behavior: HitTestBehavior.opaque,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 4,
                          ),
                          child: Text(
                            '重置',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: draftSelected.isEmpty
                                  ? c.textMuted.withValues(alpha: 0.5)
                                  : c.brandTextOnTint,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: TasteTrailSpacing.xs),
                  Text(
                    '仅展示当前集合下已使用的标签，多选需同时满足',
                    style: TextStyle(fontSize: 12, color: c.textMuted),
                  ),
                  const SizedBox(height: TasteTrailSpacing.md),
                  if (availableTags.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: TasteTrailSpacing.xl,
                      ),
                      child: Center(
                        child: Text(
                          '当前集合暂无标签，记一家时可顺手打上标签',
                          style: TextStyle(fontSize: 13, color: c.textMuted),
                        ),
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.sizeOf(ctx).height * 0.42,
                      ),
                      child: SingleChildScrollView(
                        child: Wrap(
                          spacing: TasteTrailSpacing.sm,
                          runSpacing: TasteTrailSpacing.sm,
                          children: availableTags.map((
                            ({String tag, int count}) item,
                          ) {
                            final bool selected = draftSelected.contains(
                              item.tag,
                            );
                            return TasteChip(
                              key: Key('tag_filter_option_${item.tag}'),
                              label: '${item.tag} · ${item.count}',
                              selected: selected,
                              tone: TasteChipTone.tinted,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              onTap: () {
                                setSheetState(() {
                                  if (selected) {
                                    draftSelected.remove(item.tag);
                                  } else {
                                    draftSelected.add(item.tag);
                                  }
                                });
                              },
                            );
                          }).toList(growable: false),
                        ),
                      ),
                    ),
                  const SizedBox(height: TasteTrailSpacing.lg),
                  SizedBox(
                    width: double.infinity,
                    child: TasteButton(
                      key: const Key('tag_filter_apply_button'),
                      label: '查看 $matchCount 家店',
                      height: 44,
                      onTap: () {
                        setState(() {
                          _selectedTags
                            ..clear()
                            ..addAll(draftSelected);
                        });
                        Navigator.of(sheetCtx).pop();
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _jumpToDecideWithScenario(
    String scenario,
    List<TasteCollection> collections,
  ) {
    final DecidePreset preset;
    switch (scenario) {
      case '降温喝热汤':
        preset = const DecidePreset(
          chips: <String>{'热乎', '不辣'},
          clearCollection: true,
        );
      case '40天没去的老店':
        preset = const DecidePreset(
          chips: <String>{'30天+未去'},
          clearCollection: true,
        );
      case '双人约饭':
        final TasteCollection? shared =
            collections.cast<TasteCollection?>().firstWhere(
          (TasteCollection? col) => col != null && col.isWiki,
          orElse: () => null,
        );
        preset = DecidePreset(
          collectionId: shared?.id,
          chips: const <String>{'2人'},
          clearCollection: shared == null,
        );
      default:
        preset = const DecidePreset();
    }
    ref.read(decidePresetControllerProvider.notifier).setPreset(preset);
    context.go('/decide');
  }

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    final AsyncValue<List<ShopAggregate>> shopsAsync =
        ref.watch(allShopsProvider);
    final List<TasteCollection> collections =
        ref.watch(allCollectionsProvider).value ?? const <TasteCollection>[];

    return Scaffold(
      backgroundColor: c.bgCanvas,
      body: SafeArea(
        child: shopsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (Object err, _) => Center(child: Text('加载失败：$err')),
          data: (List<ShopAggregate> shops) {
            final int checkedInCount = shops
                .where((ShopAggregate s) => s.shop.status.isCheckedIn)
                .length;
            final int wishlistCount = shops
                .where(
                  (ShopAggregate s) => s.shop.status == ShopStatus.wishlist,
                )
                .length;

            final String activeCollectionId =
                _selectedCollectionId == 'all' ||
                        collections.any(
                          (TasteCollection col) =>
                              col.id == _selectedCollectionId,
                        )
                    ? _selectedCollectionId
                    : 'all';

            final List<ShopAggregate> collectionShops = shops
                .where(
                  (ShopAggregate agg) =>
                      _matchesCollection(agg, activeCollectionId),
                )
                .toList(growable: false);
            final List<({String tag, int count})> availableTags =
                _collectTagCounts(collectionShops);

            final List<ShopAggregate> filtered = shops
                .where(
                  (ShopAggregate agg) => _matchesFilters(
                    agg,
                    collectionId: activeCollectionId,
                    tags: _selectedTags,
                  ),
                )
                .toList();

            filtered.sort((ShopAggregate a, ShopAggregate b) {
              return switch (_sort) {
                _LibrarySort.recent =>
                  b.shop.updatedAt.compareTo(a.shop.updatedAt),
                _LibrarySort.stalest =>
                  b.daysSinceAnchor().compareTo(a.daysSinceAnchor()),
                _LibrarySort.cheapest =>
                  (a.shop.price ?? 9999).compareTo(b.shop.price ?? 9999),
              };
            });

            return CustomScrollView(
              key: const Key('library_scroll_view'),
              slivers: <Widget>[
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    TasteTrailSpacing.lg,
                    TasteTrailSpacing.md,
                    TasteTrailSpacing.lg,
                    TasteTrailSpacing.sm,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Expanded(
                              child: Row(
                                children: <Widget>[
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(
                                      TasteTrailSpacing.radiusSm,
                                    ),
                                    child: Image.asset(
                                      c.iconAsset,
                                      width: 36,
                                      height: 36,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  const SizedBox(width: TasteTrailSpacing.sm),
                                  Flexible(
                                    child: Text(
                                      '味迹',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TasteTrailTypography.serif(
                                        color: c.textPrimary,
                                        fontSize: 24,
                                        height: 1.1,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: TasteTrailSpacing.xs),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                GestureDetector(
                                  key: const Key('library_map_entry'),
                                  onTap: () => context.push(
                                    '/map',
                                    extra: ShopMapInitialArgs(
                                      collectionId: activeCollectionId,
                                      statusFilter: _statusFilter,
                                      searchQuery: _searchQuery,
                                    ),
                                  ),
                                  behavior: HitTestBehavior.opaque,
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      minWidth: 40,
                                      minHeight: 40,
                                    ),
                                    child: Center(
                                      child: Container(
                                        width: 36,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          color: c.bgElevated,
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                          border: Border.all(
                                            color: c.borderSubtle,
                                          ),
                                        ),
                                        child: Icon(
                                          Icons.map_outlined,
                                          size: 18,
                                          color: c.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 2),
                                GestureDetector(
                                  key: const Key('library_search_toggle'),
                                  onTap: _toggleSearch,
                                  behavior: HitTestBehavior.opaque,
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      minWidth: 40,
                                      minHeight: 40,
                                    ),
                                    child: Center(
                                      child: AnimatedContainer(
                                        duration: TasteTrailMotion.resolve(
                                          context,
                                          TasteTrailMotion.fast,
                                        ),
                                        curve: TasteTrailMotion.easeOut,
                                        width: 36,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          color: _searchOpen
                                              ? c.brandTint
                                              : c.bgElevated,
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                          border: Border.all(
                                            color: _searchOpen
                                                ? c.brandPrimary
                                                : Colors.transparent,
                                          ),
                                        ),
                                        child: AnimatedSwitcher(
                                          duration: TasteTrailMotion.resolve(
                                            context,
                                            TasteTrailMotion.fast,
                                          ),
                                          switchInCurve:
                                              TasteTrailMotion.easeOut,
                                          switchOutCurve:
                                              TasteTrailMotion.easeOut,
                                          child: Icon(
                                            _searchOpen
                                                ? Icons.close_rounded
                                                : Icons.search_rounded,
                                            key: ValueKey<bool>(_searchOpen),
                                            size: 18,
                                            color: _searchOpen
                                                ? c.brandTextOnTint
                                                : c.textSecondary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: TasteTrailSpacing.xs),
                                TasteChip(
                                  label: _sortLabel,
                                  onTap: _cycleSort,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  fontSize: 12,
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '已沉淀 $checkedInCount 家 · 想去 $wishlistCount 家',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: c.textMuted,
                          ),
                        ),
                        AnimatedSize(
                          duration: TasteTrailMotion.resolve(
                            context,
                            TasteTrailMotion.normal,
                          ),
                          curve: TasteTrailMotion.easeOut,
                          alignment: Alignment.topCenter,
                          child: AnimatedSwitcher(
                            duration: TasteTrailMotion.resolve(
                              context,
                              TasteTrailMotion.fast,
                            ),
                            switchInCurve: TasteTrailMotion.easeOut,
                            switchOutCurve: TasteTrailMotion.easeOut,
                            child: _searchOpen
                                ? Padding(
                                    key: const ValueKey<String>('search_open'),
                                    padding: const EdgeInsets.only(
                                      top: TasteTrailSpacing.sm,
                                    ),
                                    child: Row(
                                      children: <Widget>[
                                        Expanded(
                                          child: TasteTextField(
                                            key: const Key(
                                              'library_search_input',
                                            ),
                                            controller: _searchController,
                                            focusNode: _searchFocusNode,
                                            hintText: '搜店名、菜名、商圈或短评…',
                                            fillColor: c.bgSurface,
                                            onSubmitted: (String value) =>
                                                setState(
                                              () => _searchQuery = value,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(
                                          width: TasteTrailSpacing.sm,
                                        ),
                                        TasteButton(
                                          key: const Key(
                                            'library_search_submit',
                                          ),
                                          label:
                                              _searchQuery.isEmpty ? '搜索' : '重置',
                                          variant: _searchQuery.isEmpty
                                              ? TasteButtonVariant.tinted
                                              : TasteButtonVariant.subtle,
                                          height: 40,
                                          borderRadius:
                                              TasteTrailSpacing.radiusSm,
                                          fontSize: 13,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                          ),
                                          onTap: () {
                                            if (_searchQuery.isNotEmpty) {
                                              _searchController.clear();
                                              setState(() => _searchQuery = '');
                                            } else {
                                              setState(
                                                () => _searchQuery =
                                                    _searchController.text,
                                              );
                                            }
                                          },
                                        ),
                                      ],
                                    ),
                                  )
                                : const SizedBox.shrink(
                                    key: ValueKey<String>('search_closed'),
                                  ),
                          ),
                        ),
                        const SizedBox(height: TasteTrailSpacing.md),
                        TasteCard(
                          onTap: () => context.go('/decide'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: TasteTrailSpacing.md,
                            vertical: TasteTrailSpacing.sm,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: <Widget>[
                                  Text(
                                    '今天这顿吃什么？',
                                    style: TasteTrailTypography.serif(
                                      color: c.textPrimary,
                                      fontSize: 15,
                                    ),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      Text(
                                        '优先捞熟店',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: c.brandTextOnTint,
                                        ),
                                      ),
                                      Icon(
                                        Icons.chevron_right_rounded,
                                        size: 16,
                                        color: c.brandTextOnTint,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: TasteTrailSpacing.sm),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: _scenarioChips.map((String chip) {
                                    return Padding(
                                      padding: const EdgeInsets.only(
                                        right: TasteTrailSpacing.sm,
                                      ),
                                      child: TasteChip(
                                        label: chip,
                                        tone: TasteChipTone.softTint,
                                        fontSize: 12,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 6,
                                        ),
                                        onTap: () => _jumpToDecideWithScenario(
                                          chip,
                                          collections,
                                        ),
                                      ),
                                    );
                                  }).toList(growable: false),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _LibraryStickyFilterDelegate(
                    backgroundColor: c.bgCanvas,
                    borderColor: c.borderSubtle,
                    collectionsRow: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: TasteTrailSpacing.lg,
                      ),
                      child: Row(
                        children: <Widget>[
                          TasteChip(
                            label: '全部食迹',
                            selected: activeCollectionId == 'all',
                            tone: TasteChipTone.solidPrimary,
                            onTap: () => _selectCollection('all', shops),
                          ),
                          ...collections.map((TasteCollection col) {
                            final String label = col.members.length > 1
                                ? '${col.name} · ${col.members.length}人'
                                : col.name;
                            return Padding(
                              padding: const EdgeInsets.only(
                                left: TasteTrailSpacing.sm,
                              ),
                              child: TasteChip(
                                label: label,
                                selected: activeCollectionId == col.id,
                                tone: TasteChipTone.solidPrimary,
                                onTap: () => _selectCollection(col.id, shops),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                    statusAndTagRow: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: TasteTrailSpacing.lg,
                      ),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: _statusTabs.map(((
                                  String,
                                  ShopStatus?,
                                ) tab) {
                                  final bool active = _statusFilter == tab.$2;
                                  return Padding(
                                    padding: EdgeInsets.only(
                                      left: tab.$2 == null
                                          ? 0
                                          : TasteTrailSpacing.lg,
                                    ),
                                    child: GestureDetector(
                                      onTap: () => setState(
                                        () => _statusFilter = tab.$2,
                                      ),
                                      behavior: HitTestBehavior.opaque,
                                      child: AnimatedContainer(
                                        duration: TasteTrailMotion.resolve(
                                          context,
                                          TasteTrailMotion.fast,
                                        ),
                                        curve: TasteTrailMotion.easeOut,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: TasteTrailSpacing.sm,
                                        ),
                                        decoration: BoxDecoration(
                                          border: Border(
                                            bottom: BorderSide(
                                              color: active
                                                  ? c.brandPrimary
                                                  : Colors.transparent,
                                              width: 2,
                                            ),
                                          ),
                                        ),
                                        child: AnimatedDefaultTextStyle(
                                          duration: TasteTrailMotion.resolve(
                                            context,
                                            TasteTrailMotion.fast,
                                          ),
                                          curve: TasteTrailMotion.easeOut,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: active
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            color: active
                                                ? c.textPrimary
                                                : c.textMuted,
                                          ),
                                          child: Text(tab.$1),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(growable: false),
                              ),
                            ),
                          ),
                          const SizedBox(width: TasteTrailSpacing.sm),
                          GestureDetector(
                            key: const Key('library_tag_filter_button'),
                            onTap: () => _openTagFilterSheet(
                              allShops: shops,
                              availableTags: availableTags,
                            ),
                            behavior: HitTestBehavior.opaque,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: _selectedTags.isNotEmpty
                                    ? c.brandTint
                                    : c.bgElevated,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: _selectedTags.isNotEmpty
                                      ? c.brandPrimary
                                      : c.borderSubtle,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Icon(
                                    Icons.tune_rounded,
                                    size: 13,
                                    color: _selectedTags.isNotEmpty
                                        ? c.brandTextOnTint
                                        : c.textSecondary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    _selectedTags.isNotEmpty
                                        ? '标签·${_selectedTags.length}'
                                        : '标签',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: _selectedTags.isNotEmpty
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: _selectedTags.isNotEmpty
                                          ? c.brandTextOnTint
                                          : c.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: AnimatedSize(
                    duration: TasteTrailMotion.resolve(
                      context,
                      TasteTrailMotion.fast,
                    ),
                    curve: TasteTrailMotion.easeOut,
                    alignment: Alignment.topCenter,
                    child: AnimatedSwitcher(
                      duration: TasteTrailMotion.resolve(
                        context,
                        TasteTrailMotion.fast,
                      ),
                      switchInCurve: TasteTrailMotion.easeOut,
                      switchOutCurve: TasteTrailMotion.easeOut,
                      child: _selectedTags.isEmpty
                          ? const SizedBox.shrink(
                              key: ValueKey<String>('tags_bar_empty'),
                            )
                          : Padding(
                              key: const ValueKey<String>('tags_bar_active'),
                              padding: const EdgeInsets.fromLTRB(
                                TasteTrailSpacing.lg,
                                TasteTrailSpacing.sm,
                                TasteTrailSpacing.lg,
                                0,
                              ),
                              child: Row(
                                key: const Key('library_active_tags_bar'),
                                children: <Widget>[
                                  Expanded(
                                    child: SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      child: Row(
                                        children: _selectedTags.map((
                                          String tag,
                                        ) {
                                          return Padding(
                                            padding: const EdgeInsets.only(
                                              right: TasteTrailSpacing.sm,
                                            ),
                                            child: TasteChip(
                                              key: Key('active_tag_chip_$tag'),
                                              label: tag,
                                              selected: true,
                                              tone: TasteChipTone.tinted,
                                              fontSize: 12,
                                              padding:
                                                  const EdgeInsets.fromLTRB(
                                                10,
                                                5,
                                                6,
                                                5,
                                              ),
                                              onDelete: () => setState(
                                                () =>
                                                    _selectedTags.remove(tag),
                                              ),
                                            ),
                                          );
                                        }).toList(growable: false),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: TasteTrailSpacing.xs),
                                  GestureDetector(
                                    key: const Key('clear_selected_tags_button'),
                                    onTap: () =>
                                        setState(() => _selectedTags.clear()),
                                    behavior: HitTestBehavior.opaque,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                        vertical: 4,
                                      ),
                                      child: Text(
                                        '清空',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: c.textMuted,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ),
                ),
                if (shops.isEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      TasteTrailSpacing.lg,
                      TasteTrailSpacing.md,
                      TasteTrailSpacing.lg,
                      TasteTrailSpacing.xl,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: TasteCard(
                        dashed: true,
                        padding: const EdgeInsets.all(TasteTrailSpacing.xxl),
                        child: Column(
                          children: <Widget>[
                            Text(
                              '记下你最近吃过的一家好店',
                              style: TasteTrailTypography.serif(
                                color: c.textPrimary,
                                fontSize: 17,
                              ),
                            ),
                            const SizedBox(height: TasteTrailSpacing.sm),
                            Text(
                              '3 秒记下店名与红黑榜菜品，下次饭点再也不纠结吃什么。',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: c.textSecondary,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: TasteTrailSpacing.md),
                            TasteButton(
                              key: const Key('empty_onboarding_log_button'),
                              label: '+ 记第一家',
                              height: 40,
                              onTap: () => showQuickLogSheet(context),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else if (filtered.isEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      TasteTrailSpacing.lg,
                      TasteTrailSpacing.md,
                      TasteTrailSpacing.lg,
                      TasteTrailSpacing.xl,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: TasteCard(
                        padding: const EdgeInsets.all(TasteTrailSpacing.xxl),
                        child: Column(
                          children: <Widget>[
                            Text(
                              '当前筛选暂无店铺',
                              style: TextStyle(
                                fontSize: 13,
                                color: c.textMuted,
                              ),
                            ),
                            const SizedBox(height: TasteTrailSpacing.md),
                            TasteButton(
                              label: '查看全部店铺',
                              variant: TasteButtonVariant.tinted,
                              height: 40,
                              onTap: () => setState(() {
                                _selectedCollectionId = 'all';
                                _statusFilter = null;
                                _selectedTags.clear();
                                _searchController.clear();
                                _searchQuery = '';
                              }),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      TasteTrailSpacing.lg,
                      TasteTrailSpacing.md,
                      TasteTrailSpacing.lg,
                      TasteTrailSpacing.xl,
                    ),
                    sliver: SliverList.builder(
                      itemCount: filtered.length,
                      itemBuilder: (BuildContext context, int index) {
                        final ShopAggregate agg = filtered[index];
                        return Padding(
                          padding: const EdgeInsets.only(
                            bottom: TasteTrailSpacing.md,
                          ),
                          child: ShopSummaryCard(
                            aggregate: agg,
                            onTap: () => context.push('/shop/${agg.shop.id}'),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _LibraryStickyFilterDelegate extends SliverPersistentHeaderDelegate {
  const _LibraryStickyFilterDelegate({
    required this.backgroundColor,
    required this.borderColor,
    required this.collectionsRow,
    required this.statusAndTagRow,
  });

  static const double _height = 90;

  final Color backgroundColor;
  final Color borderColor;
  final Widget collectionsRow;
  final Widget statusAndTagRow;

  @override
  double get minExtent => _height;

  @override
  double get maxExtent => _height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      key: const Key('library_sticky_header'),
      color: backgroundColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const SizedBox(height: 6),
          SizedBox(height: 36, child: collectionsRow),
          const SizedBox(height: 6),
          SizedBox(height: 41, child: statusAndTagRow),
          Divider(height: 1, color: borderColor),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _LibraryStickyFilterDelegate oldDelegate) {
    return true;
  }
}
