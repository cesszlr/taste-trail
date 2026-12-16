import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_env.dart';
import '../../../core/database/shop_status.dart';
import '../../../core/llm/llm_config.dart';
import '../../../core/llm/llm_config_provider.dart';
import '../../../core/theme/taste_trail_theme.dart';
import '../../../core/theme/theme_mode_provider.dart';
import '../../../core/widgets/widgets.dart';
import '../../library/data/shop_repository.dart';
import '../../library/data/shop_repository_provider.dart';
import '../../library/domain/shop_aggregate.dart';

enum _CollectionMenuAction { edit, copyInvite, delete }

class MineScreen extends ConsumerWidget {
  const MineScreen({super.key});

  Future<void> _showCreateCollectionDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final ({String name, bool isShared})? result =
        await showGeneralDialog<({String name, bool isShared})>(
          context: context,
          barrierDismissible: true,
          barrierLabel:
              MaterialLocalizations.of(context).modalBarrierDismissLabel,
          barrierColor: context.ttColors.scrim,
          transitionDuration: TasteTrailMotion.resolve(
            context,
            TasteTrailMotion.fast,
          ),
          pageBuilder: (
            BuildContext dialogCtx,
            Animation<double> animation,
            Animation<double> secondaryAnimation,
          ) =>
              const _CollectionFormDialog(
            title: '新建集合',
            confirmLabel: '创建',
            initialName: '',
            initialIsShared: true,
            isDefaultCollection: false,
            hintText: '例如：周末咖啡地图',
            inputKey: Key('collection_name_input'),
            saveButtonKey: Key('create_collection_save_button'),
          ),
        );
    if (result == null) return;
    await ref.read(shopRepositoryProvider).createCollection(
          name: result.name,
          isWiki: result.isShared,
        );
  }

  Future<void> _copyInviteCode(BuildContext context, String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('已复制邀请口令：$code'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _showCollectionMenuSheet(
    BuildContext context,
    WidgetRef ref, {
    required TasteCollection collection,
    required List<TasteCollection> allCollections,
    required List<ShopAggregate> allShops,
  }) async {
    final TasteTrailColors c = context.ttColors;
    final bool isDefault = collection.id == kDefaultCollectionId;
    final bool hasInvite = collection.isWiki &&
        collection.inviteCode != null &&
        collection.inviteCode!.isNotEmpty;

    final _CollectionMenuAction? action =
        await showModalBottomSheet<_CollectionMenuAction>(
          context: context,
          backgroundColor: c.bgSurface,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(TasteTrailSpacing.radiusLg),
            ),
          ),
          builder: (BuildContext sheetCtx) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                TasteTrailSpacing.lg,
                TasteTrailSpacing.md,
                TasteTrailSpacing.lg,
                TasteTrailSpacing.lg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: c.borderSubtle,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: TasteTrailSpacing.md),
                  Text(
                    collection.name,
                    style: TasteTrailTypography.serif(
                      color: c.textPrimary,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: TasteTrailSpacing.md),
                  _CollectionActionTile(
                    key: const Key('collection_action_edit'),
                    label: '编辑集合',
                    subtitle: isDefault ? '修改默认集合名称' : '修改集合名称或共享方式',
                    textColor: c.textPrimary,
                    onTap: () => Navigator.of(
                      sheetCtx,
                    ).pop(_CollectionMenuAction.edit),
                  ),
                  if (hasInvite) ...<Widget>[
                    const SizedBox(height: TasteTrailSpacing.sm),
                    _CollectionActionTile(
                      key: const Key('collection_action_invite'),
                      label: '复制邀请口令',
                      subtitle: collection.inviteCode!,
                      textColor: c.textPrimary,
                      onTap: () => Navigator.of(
                        sheetCtx,
                      ).pop(_CollectionMenuAction.copyInvite),
                    ),
                  ],
                  if (!isDefault) ...<Widget>[
                    const SizedBox(height: TasteTrailSpacing.sm),
                    _CollectionActionTile(
                      key: const Key('collection_action_delete'),
                      label: '删除集合',
                      subtitle: '不删除店铺，仅属于该集合的店将保留在默认集合',
                      textColor: c.brandCta,
                      onTap: () => Navigator.of(
                        sheetCtx,
                      ).pop(_CollectionMenuAction.delete),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );

    if (!context.mounted || action == null) return;
    switch (action) {
      case _CollectionMenuAction.edit:
        await _showEditCollectionDialog(context, ref, collection);
      case _CollectionMenuAction.copyInvite:
        await _copyInviteCode(context, collection.inviteCode!);
      case _CollectionMenuAction.delete:
        await _confirmDeleteCollection(
          context,
          ref,
          collection: collection,
          allCollections: allCollections,
          allShops: allShops,
        );
    }
  }

  Future<void> _showEditCollectionDialog(
    BuildContext context,
    WidgetRef ref,
    TasteCollection collection,
  ) async {
    final bool isDefault = collection.id == kDefaultCollectionId;
    final ({String name, bool isShared})? result =
        await showGeneralDialog<({String name, bool isShared})>(
          context: context,
          barrierDismissible: true,
          barrierLabel:
              MaterialLocalizations.of(context).modalBarrierDismissLabel,
          barrierColor: context.ttColors.scrim,
          transitionDuration: TasteTrailMotion.resolve(
            context,
            TasteTrailMotion.fast,
          ),
          pageBuilder: (
            BuildContext dialogCtx,
            Animation<double> animation,
            Animation<double> secondaryAnimation,
          ) =>
              _CollectionFormDialog(
            title: '编辑集合',
            confirmLabel: '保存',
            initialName: collection.name,
            initialIsShared: collection.isWiki,
            isDefaultCollection: isDefault,
            hintText: '输入集合名称',
            inputKey: const Key('edit_collection_name_input'),
            saveButtonKey: const Key('edit_collection_save_button'),
          ),
        );
    if (result == null) return;
    await ref.read(shopRepositoryProvider).updateCollection(
          collectionId: collection.id,
          name: result.name,
          isWiki: isDefault ? false : result.isShared,
        );
  }

  Future<void> _confirmDeleteCollection(
    BuildContext context,
    WidgetRef ref, {
    required TasteCollection collection,
    required List<TasteCollection> allCollections,
    required List<ShopAggregate> allShops,
  }) async {
    final int exclusiveCount = allShops.where((ShopAggregate agg) {
      return agg.collections.length == 1 &&
          agg.collections.first.id == collection.id;
    }).length;
    String defaultName = '我的私藏';
    for (final TasteCollection col in allCollections) {
      if (col.id == kDefaultCollectionId) {
        defaultName = col.name;
        break;
      }
    }

    final bool? confirmed = await showTasteDialog<bool>(
      context: context,
      title: '删除集合',
      contentBuilder: (BuildContext dialogCtx) {
        final TasteTrailColors c = dialogCtx.ttColors;
        final String message = exclusiveCount > 0
            ? '确定删除「${collection.name}」吗？删除集合不会删除店铺，仅属于该集合的 $exclusiveCount 家店将自动移入「$defaultName」。'
            : '确定删除「${collection.name}」吗？删除后不会影响你已记录的店铺档案。';
        return Text(
          message,
          style: TextStyle(fontSize: 13, height: 1.5, color: c.textSecondary),
        );
      },
      actionsBuilder: (BuildContext dialogCtx) => <Widget>[
        TasteDialogCancelButton(
          onTap: () => Navigator.of(dialogCtx).pop(false),
        ),
        const SizedBox(width: TasteTrailSpacing.sm),
        TasteButton(
          key: const Key('confirm_delete_collection_button'),
          label: '确认删除',
          height: 40,
          borderRadius: TasteTrailSpacing.radiusSm,
          fontSize: 13,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          onTap: () => Navigator.of(dialogCtx).pop(true),
        ),
      ],
    );

    if (confirmed != true) return;
    final int migrated = await ref
        .read(shopRepositoryProvider)
        .deleteCollection(collection.id);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            migrated > 0
                ? '已删除「${collection.name}」，$migrated 家店已移入「$defaultName」'
                : '已删除集合「${collection.name}」',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final TasteTrailColors c = context.ttColors;
    final ThemeMode themeMode = ref.watch(appThemeModeProvider);
    final LlmConfig llmConfig = ref.watch(llmConfigControllerProvider);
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
          padding: const EdgeInsets.fromLTRB(
            TasteTrailSpacing.lg,
            TasteTrailSpacing.md,
            TasteTrailSpacing.lg,
            TasteTrailSpacing.xxl,
          ),
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: c.bgSurface,
                    borderRadius: BorderRadius.circular(
                      TasteTrailSpacing.radiusMd,
                    ),
                    border: Border.all(color: c.borderSubtle),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(
                      TasteTrailSpacing.radiusMd - 1,
                    ),
                    child: Image.asset(c.iconAsset, fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(width: TasteTrailSpacing.md),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '我的味迹',
                      style: TasteTrailTypography.serif(
                        color: c.textPrimary,
                        fontSize: 24,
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
            const SizedBox(height: TasteTrailSpacing.lg),
            Row(
              children: <Widget>[
                Expanded(child: _StatCard(label: '必二刷', value: '$mustCount')),
                const SizedBox(width: TasteTrailSpacing.sm),
                Expanded(child: _StatCard(label: '想吃清单', value: '$wishCount')),
                const SizedBox(width: TasteTrailSpacing.sm),
                Expanded(child: _StatCard(label: '共享集合', value: '$wikiCount')),
              ],
            ),
            const SizedBox(height: TasteTrailSpacing.md),
            TasteCard(
              padding: const EdgeInsets.all(TasteTrailSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    '外观主题',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: TasteTrailSpacing.sm),
                  Row(
                    children: <Widget>[
                      _ThemeOption(
                        label: '亮色模式',
                        active: themeMode == ThemeMode.light,
                        onTap: () => ref
                            .read(appThemeModeProvider.notifier)
                            .setMode(ThemeMode.light),
                      ),
                      const SizedBox(width: TasteTrailSpacing.sm),
                      _ThemeOption(
                        label: '暗色模式',
                        active: themeMode == ThemeMode.dark,
                        onTap: () => ref
                            .read(appThemeModeProvider.notifier)
                            .setMode(ThemeMode.dark),
                      ),
                      const SizedBox(width: TasteTrailSpacing.sm),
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
            const SizedBox(height: TasteTrailSpacing.md),
            TasteCard(
              key: const Key('mine_ai_settings_card'),
              padding: const EdgeInsets.all(TasteTrailSpacing.md),
              onTap: () => context.push('/settings/ai'),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Text(
                              'AI 推荐模型',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: c.textPrimary,
                              ),
                            ),
                            const SizedBox(width: TasteTrailSpacing.sm),
                            TasteChip(
                              label: llmConfig.isConfigured ? '已配置' : '未配置',
                              tone: llmConfig.isConfigured
                                  ? TasteChipTone.softTint
                                  : TasteChipTone.tinted,
                              selected: llmConfig.isConfigured,
                              fontSize: 11,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: TasteTrailSpacing.xs),
                        Text(
                          llmConfig.isConfigured
                              ? '${llmConfig.trimmedModel} · ${llmConfig.maskedApiKey}'
                              : '配置接口与 API Key，开启「今天吃什么」AI 智能推荐',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: c.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: TasteTrailSpacing.sm),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: c.textMuted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: TasteTrailSpacing.md),
            TasteCard(
              padding: const EdgeInsets.all(TasteTrailSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        '我的集合',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: c.textPrimary,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => _showCreateCollectionDialog(context, ref),
                        behavior: HitTestBehavior.opaque,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: 44,
                            minHeight: 40,
                          ),
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 6,
                              ),
                              child: Text(
                                '+ 新建集合',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: c.brandTextOnTint,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: TasteTrailSpacing.sm),
                  ...collections.map((TasteCollection col) {
                    final int shopCount = shops
                        .where(
                          (ShopAggregate s) => s.collections.any(
                            (TasteCollection sc) => sc.id == col.id,
                          ),
                        )
                        .length;
                    final bool isDefault = col.id == kDefaultCollectionId;
                    final String typeLabel = isDefault
                        ? '默认私藏'
                        : col.isWiki
                            ? (col.members.length > 1
                                ? '${col.members.length}人共享'
                                : '共享集合')
                            : '个人私藏';
                    return Padding(
                      padding: const EdgeInsets.only(
                        bottom: TasteTrailSpacing.sm,
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(TasteTrailSpacing.md),
                        decoration: BoxDecoration(
                          color: c.bgElevated,
                          borderRadius: BorderRadius.circular(
                            TasteTrailSpacing.radiusMd,
                          ),
                        ),
                        child: Column(
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    col.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TasteTrailTypography.serif(
                                      color: c.textPrimary,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: TasteTrailSpacing.sm),
                                Text(
                                  typeLabel,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: col.isWiki
                                        ? c.brandTextOnTint
                                        : c.textMuted,
                                  ),
                                ),
                                const SizedBox(width: TasteTrailSpacing.xs),
                                GestureDetector(
                                  key: Key('collection_menu_${col.id}'),
                                  onTap: () => _showCollectionMenuSheet(
                                    context,
                                    ref,
                                    collection: col,
                                    allCollections: collections,
                                    allShops: shops,
                                  ),
                                  behavior: HitTestBehavior.opaque,
                                  child: Semantics(
                                    label: '管理${col.name}',
                                    button: true,
                                    child: Padding(
                                      padding: const EdgeInsets.all(6),
                                      child: Icon(
                                        Icons.more_horiz_rounded,
                                        size: 18,
                                        color: c.textSecondary,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: TasteTrailSpacing.xs),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    col.isWiki
                                        ? '共 $shopCount 家店 · 成员：${col.members.join('、')}'
                                        : '共 $shopCount 家店',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: c.textSecondary,
                                    ),
                                  ),
                                ),
                                if (col.isWiki &&
                                    col.inviteCode != null &&
                                    col.inviteCode!.isNotEmpty)
                                  GestureDetector(
                                    onTap: () => _copyInviteCode(
                                      context,
                                      col.inviteCode!,
                                    ),
                                    behavior: HitTestBehavior.opaque,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                        vertical: 6,
                                      ),
                                      child: Text(
                                        '邀请好友',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: c.brandTextOnTint,
                                        ),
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
            if (kDebugMode) ...<Widget>[
              const SizedBox(height: TasteTrailSpacing.md),
              TasteCard(
                padding: const EdgeInsets.all(TasteTrailSpacing.md),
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
                    const SizedBox(height: TasteTrailSpacing.sm),
                    _EnvRow(
                      label: '高德 Web POI 服务',
                      configured: AppEnv.hasAmapKey,
                      hint: 'AMAP_WEB_KEY',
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

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    return TasteCard(
      borderRadius: TasteTrailSpacing.radiusMd,
      padding: const EdgeInsets.symmetric(vertical: TasteTrailSpacing.md),
      child: Column(
        children: <Widget>[
          Text(
            value,
            style: TasteTrailTypography.mono(
              color: c.brandPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: TasteTrailSpacing.xs),
          Text(
            label,
            style: TextStyle(fontSize: 12, color: c.textSecondary),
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
    final Duration duration = TasteTrailMotion.resolve(
      context,
      TasteTrailMotion.fast,
    );
    return Expanded(
      child: TastePressScale(
        pressedScale: 0.96,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: duration,
            curve: TasteTrailMotion.easeOut,
            padding: const EdgeInsets.symmetric(vertical: 9),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: active ? c.brandTint : c.bgElevated,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(
                color: active ? c.brandPrimary : Colors.transparent,
              ),
            ),
            child: AnimatedDefaultTextStyle(
              duration: duration,
              curve: TasteTrailMotion.easeOut,
              style: TextStyle(
                fontSize: 12,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? c.brandPrimary : c.textSecondary,
              ),
              child: Text(label),
            ),
          ),
        ),
      ),
    );
  }
}

class _CollectionFormDialog extends StatefulWidget {
  const _CollectionFormDialog({
    required this.title,
    required this.confirmLabel,
    required this.initialName,
    required this.initialIsShared,
    required this.isDefaultCollection,
    required this.hintText,
    required this.inputKey,
    required this.saveButtonKey,
  });

  final String title;
  final String confirmLabel;
  final String initialName;
  final bool initialIsShared;
  final bool isDefaultCollection;
  final String hintText;
  final Key inputKey;
  final Key saveButtonKey;

  @override
  State<_CollectionFormDialog> createState() => _CollectionFormDialogState();
}

class _CollectionFormDialogState extends State<_CollectionFormDialog> {
  late final TextEditingController _nameController;
  late bool _isShared;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _isShared = widget.initialIsShared;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _submit() {
    final String name = _nameController.text.trim();
    if (name.isEmpty) return;
    Navigator.of(context).pop((name: name, isShared: _isShared));
  }

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    return Dialog(
      backgroundColor: c.bgSurface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(TasteTrailSpacing.radiusLg),
        side: BorderSide(color: c.borderSubtle, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(TasteTrailSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              widget.title,
              style: TasteTrailTypography.serif(
                color: c.textPrimary,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: TasteTrailSpacing.md),
            TasteTextField(
              key: widget.inputKey,
              controller: _nameController,
              hintText: widget.hintText,
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: TasteTrailSpacing.md),
            if (widget.isDefaultCollection)
              Text(
                '默认个人集合不可删除，仅支持修改名称。',
                style: TextStyle(fontSize: 12, color: c.textSecondary),
              )
            else
              Row(
                children: <Widget>[
                  Expanded(
                    child: TasteChip(
                      label: '共享集合',
                      selected: _isShared,
                      onTap: () => setState(() => _isShared = true),
                    ),
                  ),
                  const SizedBox(width: TasteTrailSpacing.sm),
                  Expanded(
                    child: TasteChip(
                      label: '个人私藏',
                      selected: !_isShared,
                      onTap: () => setState(() => _isShared = false),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: TasteTrailSpacing.xl),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: <Widget>[
                TasteDialogCancelButton(
                  onTap: () => Navigator.of(context).pop(),
                ),
                const SizedBox(width: TasteTrailSpacing.sm),
                TasteButton(
                  key: widget.saveButtonKey,
                  label: widget.confirmLabel,
                  height: 40,
                  borderRadius: TasteTrailSpacing.radiusSm,
                  fontSize: 13,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  onTap: _submit,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CollectionActionTile extends StatelessWidget {
  const _CollectionActionTile({
    super.key,
    required this.label,
    required this.subtitle,
    required this.textColor,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final Color textColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    return TasteCard(
      onTap: onTap,
      backgroundColor: c.bgElevated,
      borderRadius: TasteTrailSpacing.radiusMd,
      padding: const EdgeInsets.symmetric(
        horizontal: TasteTrailSpacing.md,
        vertical: TasteTrailSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: TextStyle(fontSize: 12, color: c.textSecondary),
          ),
        ],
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
