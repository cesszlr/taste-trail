import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/app_env.dart';
import '../core/lbs/lbs_provider.dart';
import '../core/theme/taste_trail_theme.dart';
import '../core/theme/theme_mode_provider.dart';
import 'router.dart';

class TasteTrailApp extends ConsumerStatefulWidget {
  const TasteTrailApp({super.key});

  @override
  ConsumerState<TasteTrailApp> createState() => _TasteTrailAppState();
}

class _TasteTrailAppState extends ConsumerState<TasteTrailApp> {
  bool _lbsInitialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_lbsInitialized && AppEnv.hasAmapKey) {
      _lbsInitialized = true;
      // Only mark privacy agreed once the user accepts the in-app privacy prompt.
      ref.read(lbsServiceProvider).initialize(context, privacyAgreed: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final ThemeMode themeMode = ref.watch(appThemeModeProvider);

    return MaterialApp.router(
      title: '味迹 TasteTrail',
      debugShowCheckedModeBanner: false,
      theme: TasteTrailTheme.light(),
      darkTheme: TasteTrailTheme.dark(),
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
