import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/lbs/amap_lbs_service.dart';
import '../../../core/llm/decision_query.dart';
import '../../../core/llm/llm_intent_parser.dart';
import '../../../core/llm/llm_provider.dart';
import '../../../core/theme/taste_trail_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../library/data/shop_repository_provider.dart';
import '../../library/domain/shop_aggregate.dart';
import '../domain/decision_engine.dart';

class DecideScreen extends ConsumerStatefulWidget {
  const DecideScreen({super.key});

  @override
  ConsumerState<DecideScreen> createState() => _DecideScreenState();
}

class _DecideScreenState extends ConsumerState<DecideScreen> {
  static const List<String> _quickChips = <String>[
    '热乎',
    '不辣',
    '¥60内',
    '2人',
    '30天+未去',
  ];

  final TextEditingController _queryController = TextEditingController();
  final Set<String> _activeChips = <String>{'热乎', '不辣', '¥60内'};
  String? _selectedCollectionId;
  DecisionQuery? _llmParsedQuery;
  String? _llmNotice;
  bool _parsing = false;
  bool _previewZeroMatch = false;
  int _pickedIdx = 0;

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  Future<void> _runLlmParse() async {
    final String text = _queryController.text.trim();
    if (text.isEmpty || _parsing) return;
    setState(() {
      _parsing = true;
      _llmNotice = null;
      _previewZeroMatch = false;
    });
    try {
      final DecisionQuery parsed = await ref
          .read(intentParserServiceProvider)
          .parse(text, activeChips: _activeChips.toList(growable: false));
      if (!mounted) return;
      setState(() {
        _llmParsedQuery = parsed;
        _pickedIdx = 0;
      });
    } on IntentParseException catch (e) {
      if (!mounted) return;
      setState(() => _llmNotice = e.message);
    } finally {
      if (mounted) setState(() => _parsing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    final List<ShopAggregate> shops =
        ref.watch(allShopsProvider).value ?? const <ShopAggregate>[];
    final List<TasteCollection> collections =
        ref.watch(allCollectionsProvider).value ?? const <TasteCollection>[];

    final DecisionQuery effectiveQuery = _previewZeroMatch
        ? const DecisionQuery(
            categories: <String>['云南野生菌火锅'],
            suggestedDirections: <String>['云南菌菇', '贵州酸汤小馆'],
          )
        : (_llmParsedQuery ?? const DecisionQuery())
            .mergeWithChips(_activeChips.toList(growable: false));

    final DecisionResult result = DecisionEngine.recommend(
      allShops: shops,
      query: effectiveQuery,
      collectionId: _selectedCollectionId,
    );

    final List<DecisionCandidate> candidates = result.candidates;
    final DecisionCandidate? selected = candidates.isEmpty
        ? null
        : candidates[_pickedIdx % candidates.length];

    return Scaffold(
      backgroundColor: c.bgCanvas,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  '今天吃什么',
                  style: TasteTrailTypography.serif(
                    color: c.textPrimary,
                    fontSize: 21,
                  ),
                ),
                TasteChip(
                  label: _previewZeroMatch ? '切回熟店召回' : '预览 0 匹配兜底',
                  selected: _previewZeroMatch,
                  fontSize: 11,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  onTap: () => setState(
                    () => _previewZeroMatch = !_previewZeroMatch,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: <Widget>[
                  _ScopePill(
                    label: '全部集合',
                    active: _selectedCollectionId == null,
                    onTap: () => setState(() => _selectedCollectionId = null),
                  ),
                  ...collections.map(
                    (TasteCollection col) => Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: _ScopePill(
                        label: col.name,
                        active: _selectedCollectionId == col.id,
                        onTap: () =>
                            setState(() => _selectedCollectionId = col.id),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 11),
            TasteCard(
              padding: const EdgeInsets.all(11),
              borderRadius: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: TasteTextField(
                          controller: _queryController,
                          hintText: '想吃点热乎的、不辣、人均 60 以内',
                          onSubmitted: (_) => _runLlmParse(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TasteButton(
                        label: _parsing ? '解析中' : '解析',
                        height: 36,
                        borderRadius: 9,
                        fontSize: 12,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        onTap: _parsing ? null : _runLlmParse,
                      ),
                    ],
                  ),
                  if (_llmNotice != null) ...<Widget>[
                    const SizedBox(height: 6),
                    Text(
                      _llmNotice!,
                      style: TextStyle(fontSize: 11, color: c.brandSecondary),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _quickChips.map((String tag) {
                      final bool active = _activeChips.contains(tag);
                      return TasteChip(
                        label: tag,
                        selected: active,
                        fontSize: 11,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        onTap: () {
                          setState(() {
                            _previewZeroMatch = false;
                            if (active) {
                              _activeChips.remove(tag);
                            } else {
                              _activeChips.add(tag);
                            }
                            _pickedIdx = 0;
                          });
                        },
                      );
                    }).toList(growable: false),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (selected != null) ...<Widget>[
              TasteCard(
                highlighted: true,
                borderRadius: 16,
                padding: const EdgeInsets.all(13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(
                          '熟店召回 · ${candidates.length} 选 1 对比',
                          style: TasteTrailTypography.serif(
                            color: c.brandPrimary,
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          selected.tier == DecisionTier.tier2RelaxedRecall
                              ? 'Tier 2'
                              : 'Tier 1–2',
                          style: TasteTrailTypography.mono(
                            color: c.textMuted,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 9),
                    Row(
                      children: List<Widget>.generate(candidates.length, (int i) {
                        final DecisionCandidate item = candidates[i];
                        final bool active = i == _pickedIdx % candidates.length;
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(left: i == 0 ? 0 : 6),
                            child: GestureDetector(
                              onTap: () => setState(() => _pickedIdx = i),
                              child: Container(
                                padding: const EdgeInsets.all(7),
                                decoration: BoxDecoration(
                                  color: active ? c.brandTint : c.bgElevated,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: active
                                        ? c.brandPrimary
                                        : c.borderSubtle,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      item.aggregate.shop.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TasteTrailTypography.serif(
                                        color: active
                                            ? c.brandPrimary
                                            : c.textPrimary,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '¥${item.aggregate.shop.price ?? '-'} · ${item.aggregate.daysSinceAnchor()}d',
                                      style: TasteTrailTypography.mono(
                                        color: c.textSecondary,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    if (selected.tier == DecisionTier.tier2RelaxedRecall &&
                        selected.reason.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 9),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: c.bgElevated,
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          selected.reason,
                          style: TextStyle(fontSize: 11, color: c.brandSecondary),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        TasteShopThumbnail(
                          uri: selected.aggregate.coverPhotoUri,
                          fallbackName: selected.aggregate.shop.name,
                          category: selected.aggregate.shop.category,
                          size: 80,
                          borderRadius: 10,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                selected.aggregate.shop.name,
                                style: TasteTrailTypography.serif(
                                  color: c.textPrimary,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                <String>[
                                  if (selected.aggregate.shop.area.isNotEmpty)
                                    selected.aggregate.shop.area,
                                  if (selected.aggregate.shop.price != null)
                                    '¥${selected.aggregate.shop.price}/人',
                                  '${selected.aggregate.daysSinceAnchor()}天未去',
                                ].join(' · '),
                                style: TasteTrailTypography.mono(
                                  color: c.brandPrimary,
                                  fontSize: 11,
                                ),
                              ),
                              if (selected.aggregate.shop.note.isNotEmpty) ...<Widget>[
                                const SizedBox(height: 4),
                                Text(
                                  '“${selected.aggregate.shop.note}”',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: c.textSecondary,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    DishBoardPair(
                      mustOrder: selected.aggregate.shop.mustOrder,
                      avoid: selected.aggregate.shop.avoid,
                      maxItems: 2,
                    ),
                    const SizedBox(height: 11),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: TasteButton(
                            label: '就去这家',
                            onTap: () => context.push(
                              '/shop/${selected.aggregate.shop.id}',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TasteButton(
                          label: '盲盒再抽',
                          variant: TasteButtonVariant.tinted,
                          onTap: () => setState(
                            () => _pickedIdx = (_pickedIdx + 1) % candidates.length,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ] else ...<Widget>[
              TasteCard(
                padding: const EdgeInsets.all(15),
                borderRadius: 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Tier 4 · 历史库暂无匹配，为你提供外部探索',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: c.brandPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '试试周边${result.suggestedDirections.join(' / ')}',
                      style: TasteTrailTypography.serif(
                        color: c.textPrimary,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '你的记忆库与想吃清单里暂时没有符合条件的店铺。可以先去外部地图探新店，吃完回到味迹 3 秒入库。',
                      style: TextStyle(
                        fontSize: 12,
                        color: c.textSecondary,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 13),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: TasteButton(
                            label: '去高德搜附近',
                            fontSize: 12,
                            height: 38,
                            onTap: () => ExternalMapLauncher.openAmapSearch(
                              result.suggestedDirections.first,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TasteButton(
                            label: '去大众点评搜',
                            variant: TasteButtonVariant.subtle,
                            fontSize: 12,
                            height: 38,
                            onTap: () => ExternalMapLauncher.openDianpingSearch(
                              result.suggestedDirections.first,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 11),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: c.brandTint,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '探店回来后，顶部将自动提醒「刚探了新店？顺手记进味迹」',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: c.brandPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (result.wishlistMatches.isNotEmpty) ...<Widget>[
              const SizedBox(height: 11),
              TasteCard(
                dashed: true,
                borderRadius: 13,
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 11,
                ),
                onTap: () => context.push(
                  '/shop/${result.wishlistMatches.first.aggregate.shop.id}',
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Tier 3 · 想吃清单新店补充',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: c.brandPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${result.wishlistMatches.first.aggregate.shop.name}（${result.wishlistMatches.first.aggregate.shop.category} / ¥${result.wishlistMatches.first.aggregate.shop.price ?? '-'}）',
                            style: TasteTrailTypography.serif(
                              color: c.textPrimary,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '去看看',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: c.brandSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ScopePill extends StatelessWidget {
  const _ScopePill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: active ? c.brandTint : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? c.brandPrimary : c.borderSubtle),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: active ? c.brandPrimary : c.textMuted,
          ),
        ),
      ),
    );
  }
}
