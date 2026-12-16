import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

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
      ref.read(lbsServiceProvider).initialize(context, privacyAgreed: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final ThemeMode themeMode = ref.watch(appThemeModeProvider);

    return MaterialApp.router(
      title: '味迹 TasteTrail',
      debugShowCheckedModeBanner: false,
      locale: const Locale('zh', 'CN'),
      supportedLocales: const <Locale>[
        Locale('zh', 'CN'),
        Locale('en', 'US'),
      ],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: TasteTrailTheme.light(),
      darkTheme: TasteTrailTheme.dark(),
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
