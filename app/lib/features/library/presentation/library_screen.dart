import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/shop_status.dart';
import '../../../core/theme/taste_trail_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../decide/presentation/decide_preset_provider.dart';
import '../../log_entry/presentation/quick_log_sheet.dart';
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
    '和阿宁约饭',
  ];

  static const List<(String, ShopStatus?)> _statusTabs = <(String, ShopStatus?)>[
    ('全部', null),
    ('必二刷', ShopStatus.mustRevisit),
    ('顺路', ShopStatus.casual),
    ('想去', ShopStatus.wishlist),
    ('已拔草', ShopStatus.avoided),
  ];

  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  String _selectedCollectionId = 'all';
  ShopStatus? _statusFilter;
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
      case '和阿宁约饭':
        TasteCollection? shared;
        for (final TasteCollection col in collections) {
          if (col.name.contains('阿宁')) {
            shared = col;
            break;
          }
        }
        shared ??= collections.cast<TasteCollection?>().firstWhere(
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

            final List<ShopAggregate> filtered = shops.where((ShopAggregate agg) {
              final bool okCol = _selectedCollectionId == 'all' ||
                  agg.collections.any(
                    (TasteCollection col) => col.id == _selectedCollectionId,
                  );
              final bool okStatus =
                  _statusFilter == null || agg.shop.status == _statusFilter;
              final bool okQuery = _matchesSearch(agg, _searchQuery);
              return okCol && okStatus && okQuery;
            }).toList();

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

            return ListView(
              padding: const EdgeInsets.fromLTRB(
                TasteTrailSpacing.lg,
                TasteTrailSpacing.md,
                TasteTrailSpacing.lg,
                TasteTrailSpacing.xl,
              ),
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Row(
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
                        const SizedBox(width: TasteTrailSpacing.md),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              '味迹',
                              style: TasteTrailTypography.serif(
                                color: c.textPrimary,
                                fontSize: 24,
                                height: 1.1,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '已沉淀 $checkedInCount 家 · 想去 $wishlistCount 家',
                              style: TextStyle(fontSize: 12, color: c.textMuted),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Row(
                      children: <Widget>[
                        GestureDetector(
                          key: const Key('library_search_toggle'),
                          onTap: _toggleSearch,
                          behavior: HitTestBehavior.opaque,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: 44,
                              minHeight: 44,
                            ),
                            child: Center(
                              child: Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: _searchOpen
                                      ? c.brandTint
                                      : c.bgElevated,
                                  borderRadius: BorderRadius.circular(999),
                                  border: _searchOpen
                                      ? Border.all(color: c.brandPrimary)
                                      : null,
                                ),
                                child: Icon(
                                  _searchOpen
                                      ? Icons.close_rounded
                                      : Icons.search_rounded,
                                  size: 18,
                                  color: _searchOpen
                                      ? c.brandTextOnTint
                                      : c.textSecondary,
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
                            horizontal: 12,
                            vertical: 8,
                          ),
                          fontSize: 12,
                        ),
                      ],
                    ),
                  ],
                ),
                if (_searchOpen) ...<Widget>[
                  const SizedBox(height: TasteTrailSpacing.sm),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: TasteTextField(
                          key: const Key('library_search_input'),
                          controller: _searchController,
                          focusNode: _searchFocusNode,
                          hintText: '搜店名、菜名、商圈或短评…',
                          fillColor: c.bgSurface,
                          onSubmitted: (String value) =>
                              setState(() => _searchQuery = value),
                        ),
                      ),
                      const SizedBox(width: TasteTrailSpacing.sm),
                      TasteButton(
                        key: const Key('library_search_submit'),
                        label: _searchQuery.isEmpty ? '搜索' : '重置',
                        variant: _searchQuery.isEmpty
                            ? TasteButtonVariant.tinted
                            : TasteButtonVariant.subtle,
                        height: 40,
                        borderRadius: TasteTrailSpacing.radiusSm,
                        fontSize: 13,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        onTap: () {
                          if (_searchQuery.isNotEmpty) {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          } else {
                            setState(
                              () => _searchQuery = _searchController.text,
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ],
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
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                const SizedBox(height: TasteTrailSpacing.md),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  child: Row(
                    children: <Widget>[
                      TasteChip(
                        label: '全部食迹',
                        selected: _selectedCollectionId == 'all',
                        tone: TasteChipTone.solidPrimary,
                        onTap: () =>
                            setState(() => _selectedCollectionId = 'all'),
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
                            selected: _selectedCollectionId == col.id,
                            tone: TasteChipTone.solidPrimary,
                            onTap: () => setState(
                              () => _selectedCollectionId = col.id,
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: TasteTrailSpacing.sm),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _statusTabs.map(((String, ShopStatus?) tab) {
                      final bool active = _statusFilter == tab.$2;
                      return Padding(
                        padding: EdgeInsets.only(
                          left: tab.$2 == null ? 0 : TasteTrailSpacing.lg,
                        ),
                        child: GestureDetector(
                          onTap: () => setState(() => _statusFilter = tab.$2),
                          behavior: HitTestBehavior.opaque,
                          child: Container(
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
                            child: Text(
                              tab.$1,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight:
                                    active ? FontWeight.w700 : FontWeight.w500,
                                color: active ? c.textPrimary : c.textMuted,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(growable: false),
                  ),
                ),
                const SizedBox(height: TasteTrailSpacing.md),
                if (shops.isEmpty)
                  TasteCard(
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
                  )
                else if (filtered.isEmpty)
                  TasteCard(
                    padding: const EdgeInsets.all(TasteTrailSpacing.xxl),
                    child: Column(
                      children: <Widget>[
                        Text(
                          '当前筛选暂无店铺',
                          style: TextStyle(fontSize: 13, color: c.textMuted),
                        ),
                        const SizedBox(height: TasteTrailSpacing.md),
                        TasteButton(
                          label: '查看全部店铺',
                          variant: TasteButtonVariant.tinted,
                          height: 40,
                          onTap: () => setState(() {
                            _selectedCollectionId = 'all';
                            _statusFilter = null;
                            _searchController.clear();
                            _searchQuery = '';
                          }),
                        ),
                      ],
                    ),
                  )
                else
                  ...filtered.map(
                    (ShopAggregate agg) => Padding(
                      padding: const EdgeInsets.only(
                        bottom: TasteTrailSpacing.md,
                      ),
                      child: ShopSummaryCard(
                        aggregate: agg,
                        onTap: () => context.push('/shop/${agg.shop.id}'),
                      ),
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
