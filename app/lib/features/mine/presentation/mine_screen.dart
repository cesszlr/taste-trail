import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_env.dart';
import '../../../core/database/shop_status.dart';
import '../../../core/theme/taste_trail_theme.dart';
import '../../../core/theme/theme_mode_provider.dart';
import '../../../core/widgets/widgets.dart';
import '../../library/data/shop_repository_provider.dart';
import '../../library/domain/shop_aggregate.dart';

class MineScreen extends ConsumerWidget {
  const MineScreen({super.key});

  Future<void> _showCreateCollectionDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final TextEditingController nameController = TextEditingController();
    bool isWiki = true;

    await showDialog<void>(
      context: context,
      builder: (BuildContext ctx) {
        final TasteTrailColors c = ctx.ttColors;
        return StatefulBuilder(
          builder: (BuildContext dialogCtx, StateSetter setLocalState) {
            return AlertDialog(
              backgroundColor: c.bgSurface,
              title: Text(
                '新建集合',
                style: TasteTrailTypography.serif(
                  color: c.textPrimary,
                  fontSize: 17,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  TasteTextField(
                    controller: nameController,
                    hintText: '例如：周末咖啡地图',
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: TasteChip(
                          label: '协同 Wiki（可邀请）',
                          selected: isWiki,
                          onTap: () => setLocalState(() => isWiki = true),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TasteChip(
                          label: '个人私藏',
                          selected: !isWiki,
                          onTap: () => setLocalState(() => isWiki = false),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                  child: Text('取消', style: TextStyle(color: c.textMuted)),
                ),
                TasteButton(
                  label: '创建',
                  height: 34,
                  onTap: () async {
                    final String name = nameController.text.trim();
                    if (name.isEmpty) return;
                    await ref
                        .read(shopRepositoryProvider)
                        .createCollection(name: name, isWiki: isWiki);
                    if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
                  },
                ),
              ],
            );
          },
        );
      },
    );
    nameController.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final TasteTrailColors c = context.ttColors;
    final ThemeMode themeMode = ref.watch(appThemeModeProvider);
    final List<ShopAggregate> shops =
        ref.watch(allShopsProvider).value ?? const <ShopAggregate>[];
    final List<TasteCollection> collections =
        ref.watch(allCollectionsProvider).value ?? const <TasteCollection>[];

    final int mustCount = shops
        .where((ShopAggregate s) => s.shop.status == ShopStatus.mustRevisit)
        .length;
    final int wishCount = shops
        .where((ShopAggregate s) => s.shop.status == ShopStatus.wishlist)
        .length;
    final int wikiCount =
        collections.where((TasteCollection col) => col.isWiki).length;
    final int totalVisits = shops.fold<int>(
      0,
      (int sum, ShopAggregate item) => sum + item.shop.visits,
    );

    return Scaffold(
      backgroundColor: c.bgCanvas,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 46,
                  height: 46,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: c.bgSurface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: c.borderSubtle),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.asset(c.iconAsset, fit: BoxFit.contain),
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '我的味迹',
                      style: TasteTrailTypography.serif(
                        color: c.textPrimary,
                        fontSize: 20,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '已沉淀 ${shops.length} 家馆子 · 累计打卡 $totalVisits 次',
                      style: TextStyle(fontSize: 12, color: c.textSecondary),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 15),
            Row(
              children: <Widget>[
                Expanded(child: _StatCard(label: '必二刷', value: '$mustCount')),
                const SizedBox(width: 8),
                Expanded(child: _StatCard(label: '想吃清单', value: '$wishCount')),
                const SizedBox(width: 8),
                Expanded(child: _StatCard(label: '共享集合', value: '$wikiCount')),
              ],
            ),
            const SizedBox(height: 13),
            TasteCard(
              padding: const EdgeInsets.all(13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    '外观主题（实时联动双版品牌规范）',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Row(
                    children: <Widget>[
                      _ThemeOption(
                        label: '亮色模式',
                        active: themeMode == ThemeMode.light,
                        onTap: () => ref
                            .read(appThemeModeProvider.notifier)
                            .setMode(ThemeMode.light),
                      ),
                      const SizedBox(width: 6),
                      _ThemeOption(
                        label: '暗色模式',
                        active: themeMode == ThemeMode.dark,
                        onTap: () => ref
                            .read(appThemeModeProvider.notifier)
                            .setMode(ThemeMode.dark),
                      ),
                      const SizedBox(width: 6),
                      _ThemeOption(
                        label: '跟随系统',
                        active: themeMode == ThemeMode.system,
                        onTap: () => ref
                            .read(appThemeModeProvider.notifier)
                            .setMode(ThemeMode.system),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 13),
            TasteCard(
              padding: const EdgeInsets.all(13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        '我的集合与协同 Wiki',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: c.textPrimary,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => _showCreateCollectionDialog(context, ref),
                        behavior: HitTestBehavior.opaque,
                        child: Text(
                          '+ 新建集合',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: c.brandPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ...collections.map((TasteCollection col) {
                    final int shopCount = shops
                        .where(
                          (ShopAggregate s) => s.collections.any(
                            (TasteCollection sc) => sc.id == col.id,
                          ),
                        )
                        .length;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 9),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: c.bgElevated,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Column(
                          children: <Widget>[
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: <Widget>[
                                Text(
                                  col.name,
                                  style: TasteTrailTypography.serif(
                                    color: c.textPrimary,
                                    fontSize: 14,
                                  ),
                                ),
                                Text(
                                  col.isWiki
                                      ? '${col.members.length}人协同 Wiki'
                                      : '个人私藏',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: col.isWiki
                                        ? c.brandPrimary
                                        : c.textMuted,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: <Widget>[
                                Text(
                                  '共 $shopCount 家店 · 成员：${col.members.join('、')}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: c.textSecondary,
                                  ),
                                ),
                                if (col.inviteCode != null &&
                                    col.inviteCode!.isNotEmpty)
                                  GestureDetector(
                                    onTap: () async {
                                      await Clipboard.setData(
                                        ClipboardData(text: col.inviteCode!),
                                      );
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              '已复制邀请口令：${col.inviteCode}',
                                            ),
                                            duration:
                                                const Duration(seconds: 2),
                                          ),
                                        );
                                      }
                                    },
                                    child: Text(
                                      '邀请好友',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: c.brandPrimary,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 13),
            TasteCard(
              padding: const EdgeInsets.all(13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    '工程架构接入状态（--dart-define）',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _EnvRow(
                    label: '高德 Web POI 服务',
                    configured: AppEnv.hasAmapKey,
                    hint: 'AMAP_WEB_KEY',
                  ),
                  const SizedBox(height: 6),
                  _EnvRow(
                    label: '云端 LLM 意图解析 (${AppEnv.llmModel})',
                    configured: AppEnv.hasLlmKey,
                    hint: 'LLM_API_KEY / LLM_BASE_URL',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    return TasteCard(
      borderRadius: 13,
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Column(
        children: <Widget>[
          Text(
            value,
            style: TasteTrailTypography.mono(
              color: c.brandPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(fontSize: 11, color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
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
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? c.brandTint : c.bgElevated,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: active ? c.brandPrimary : Colors.transparent,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: active ? c.brandPrimary : c.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _EnvRow extends StatelessWidget {
  const _EnvRow({
    required this.label,
    required this.configured,
    required this.hint,
  });

  final String label;
  final bool configured;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(label, style: TextStyle(fontSize: 12, color: c.textPrimary)),
              Text(
                hint,
                style: TasteTrailTypography.mono(
                  color: c.textMuted,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
        Text(
          configured ? '已配置' : '待注入 Key',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: configured ? c.brandPrimary : c.textMuted,
          ),
        ),
      ],
    );
  }
}
