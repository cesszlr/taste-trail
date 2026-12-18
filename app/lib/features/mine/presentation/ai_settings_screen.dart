import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/llm/ai_recommendation_models.dart';
import '../../../core/llm/llm_config.dart';
import '../../../core/llm/llm_config_provider.dart';
import '../../../core/llm/llm_provider.dart';
import '../../../core/theme/taste_trail_theme.dart';
import '../../../core/widgets/widgets.dart';

class AiSettingsScreen extends ConsumerStatefulWidget {
  const AiSettingsScreen({super.key});

  @override
  ConsumerState<AiSettingsScreen> createState() => _AiSettingsScreenState();
}

class _AiSettingsScreenState extends ConsumerState<AiSettingsScreen> {
  late final TextEditingController _baseUrlController;
  late final TextEditingController _apiKeyController;
  late final TextEditingController _modelController;

  bool _obscureKey = true;
  bool _testing = false;
  bool _saving = false;
  String? _statusMessage;
  bool _statusIsError = false;

  @override
  void initState() {
    super.initState();
    final LlmConfig current = ref.read(llmConfigControllerProvider);
    _baseUrlController = TextEditingController(text: current.baseUrl);
    _apiKeyController = TextEditingController(text: current.apiKey);
    _modelController = TextEditingController(text: current.model);
  }

  @override
  void dispose() {
    _baseUrlController.dispose();
    _apiKeyController.dispose();
    _modelController.dispose();
    super.dispose();
  }

  LlmConfig _buildDraftConfig() {
    return LlmConfig(
      baseUrl: _baseUrlController.text.trim(),
      apiKey: _apiKeyController.text.trim(),
      model: _modelController.text.trim(),
    );
  }

  void _applyPreset(LlmProviderPreset preset) {
    setState(() {
      _baseUrlController.text = preset.baseUrl;
      _modelController.text = preset.defaultModel;
      _statusMessage = null;
    });
  }

  Future<void> _testConnection() async {
    if (_testing) return;
    final LlmConfig draft = _buildDraftConfig();
    setState(() {
      _testing = true;
      _statusMessage = null;
      _statusIsError = false;
    });
    try {
      final String result = await ref
          .read(aiRecommenderServiceProvider)
          .testConnection(draft);
      if (!mounted) return;
      setState(() {
        _statusMessage = result;
        _statusIsError = false;
      });
    } on AiRecommendException catch (e) {
      if (!mounted) return;
      setState(() {
        _statusMessage = e.message;
        _statusIsError = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _statusMessage = '测试失败：$e';
        _statusIsError = true;
      });
    } finally {
      if (mounted) {
        setState(() => _testing = false);
      }
    }
  }

  Future<void> _saveConfig() async {
    if (_saving) return;
    final LlmConfig draft = _buildDraftConfig();
    if (!draft.isConfigured) {
      setState(() {
        _statusMessage = '请完整填写接口地址、API Key 和模型名称';
        _statusIsError = true;
      });
      return;
    }

    setState(() {
      _saving = true;
      _statusMessage = null;
    });
    try {
      await ref.read(llmConfigControllerProvider.notifier).save(draft);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('AI 模型配置已保存'),
          duration: Duration(milliseconds: 1400),
        ),
      );
      Navigator.of(context).pop();
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _clearConfig() async {
    await ref.read(llmConfigControllerProvider.notifier).clear();
    if (!mounted) return;
    const LlmConfig defaults = LlmConfig();
    setState(() {
      _baseUrlController.text = defaults.baseUrl;
      _apiKeyController.text = '';
      _modelController.text = defaults.model;
      _statusMessage = '已清除本地模型配置';
      _statusIsError = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    final LlmConfig savedConfig = ref.watch(llmConfigControllerProvider);

    return Scaffold(
      backgroundColor: c.bgCanvas,
      appBar: AppBar(
        backgroundColor: c.bgCanvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: c.textPrimary),
        title: Text(
          'AI 模型配置',
          style: TasteTrailTypography.serif(
            color: c.textPrimary,
            fontSize: 19,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            TasteTrailSpacing.lg,
            TasteTrailSpacing.sm,
            TasteTrailSpacing.lg,
            TasteTrailSpacing.xxl,
          ),
          children: <Widget>[
            TasteCard(
              padding: const EdgeInsets.all(TasteTrailSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    '快捷厂商预设',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: TasteTrailSpacing.xs),
                  Text(
                    '支持任意 OpenAI 兼容的 Chat Completions 接口，点选预设可快速填入地址与推荐模型。',
                    style: TextStyle(
                      fontSize: 12,
                      color: c.textSecondary,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: TasteTrailSpacing.sm),
                  Wrap(
                    spacing: TasteTrailSpacing.sm,
                    runSpacing: TasteTrailSpacing.sm,
                    children: LlmProviderPreset.builtIn.map((
                      LlmProviderPreset preset,
                    ) {
                      final bool active =
                          _baseUrlController.text.trim().replaceAll(
                            RegExp(r'/+$'),
                            '',
                          ) ==
                          preset.baseUrl;
                      return TasteChip(
                        key: Key('llm_preset_${preset.id}'),
                        label: preset.label,
                        selected: active,
                        fontSize: 12,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 6,
                        ),
                        onTap: () => _applyPreset(preset),
                      );
                    }).toList(growable: false),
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
                  TasteTextField(
                    key: const Key('ai_settings_base_url_input'),
                    controller: _baseUrlController,
                    label: '接口地址（Base URL）',
                    hintText: 'https://api.deepseek.com/v1',
                    keyboardType: TextInputType.url,
                    autocorrect: false,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: TasteTrailSpacing.md),
                  TasteTextField(
                    key: const Key('ai_settings_api_key_input'),
                    controller: _apiKeyController,
                    label: 'API Key',
                    hintText: 'sk-...',
                    obscureText: _obscureKey,
                    autocorrect: false,
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureKey
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 18,
                        color: c.textMuted,
                      ),
                      onPressed: () => setState(() {
                        _obscureKey = !_obscureKey;
                      }),
                    ),
                  ),
                  const SizedBox(height: TasteTrailSpacing.md),
                  TasteTextField(
                    key: const Key('ai_settings_model_input'),
                    controller: _modelController,
                    label: '模型名称（Model）',
                    hintText: 'deepseek-chat',
                    autocorrect: false,
                  ),
                  if (_statusMessage != null) ...<Widget>[
                    const SizedBox(height: TasteTrailSpacing.md),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: TasteTrailSpacing.md,
                        vertical: TasteTrailSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: _statusIsError
                            ? c.bgElevated
                            : c.brandTint,
                        borderRadius: BorderRadius.circular(
                          TasteTrailSpacing.radiusSm,
                        ),
                        border: _statusIsError
                            ? Border.all(color: c.brandPrimary)
                            : null,
                      ),
                      child: Text(
                        _statusMessage!,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _statusIsError
                              ? c.brandPrimary
                              : c.brandTextOnTint,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: TasteTrailSpacing.lg),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: TasteButton(
                          key: const Key('ai_settings_test_button'),
                          label: _testing ? '测试中…' : '测试连接',
                          variant: TasteButtonVariant.tinted,
                          onTap: _testing ? null : _testConnection,
                        ),
                      ),
                      const SizedBox(width: TasteTrailSpacing.sm),
                      Expanded(
                        child: TasteButton(
                          key: const Key('ai_settings_save_button'),
                          label: _saving ? '保存中…' : '保存配置',
                          onTap: _saving ? null : _saveConfig,
                        ),
                      ),
                    ],
                  ),
                  if (savedConfig.isConfigured) ...<Widget>[
                    const SizedBox(height: TasteTrailSpacing.sm),
                    SizedBox(
                      width: double.infinity,
                      child: TasteButton(
                        key: const Key('ai_settings_clear_button'),
                        label: '清除已保存配置',
                        variant: TasteButtonVariant.subtle,
                        height: 38,
                        fontSize: 13,
                        onTap: _clearConfig,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: TasteTrailSpacing.md),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: TasteTrailSpacing.xs,
              ),
              child: Text(
                '说明：API Key 与模型配置仅存储在你的本机设备中，请求时仅将当前选中集合内可推荐（非「止于一刷」「不再去」）的店铺摘要发送至你配置的模型接口。',
                style: TextStyle(
                  fontSize: 12,
                  color: c.textMuted,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
