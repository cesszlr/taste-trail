import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/widgets/taste_trail_bottom_nav.dart';
import '../features/decide/presentation/decide_screen.dart';
import '../features/library/presentation/library_screen.dart';
import '../features/log_entry/presentation/quick_log_sheet.dart';
import '../features/mine/presentation/ai_settings_screen.dart';
import '../features/mine/presentation/mine_screen.dart';
import '../features/shop_detail/presentation/shop_detail_screen.dart';
import '../features/shop_map/domain/shop_map_filter.dart';
import '../features/shop_map/presentation/shop_map_screen.dart';

part 'router.g.dart';

@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  return GoRouter(
    initialLocation: '/library',
    routes: <RouteBase>[
      StatefulShellRoute.indexedStack(
        builder: (
          BuildContext context,
          GoRouterState state,
          StatefulNavigationShell navigationShell,
        ) {
          return _TasteTrailShell(navigationShell: navigationShell);
        },
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/library',
                builder: (BuildContext context, GoRouterState state) =>
                    const LibraryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/decide',
                builder: (BuildContext context, GoRouterState state) =>
                    const DecideScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/mine',
                builder: (BuildContext context, GoRouterState state) =>
                    const MineScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/shop/:id',
        builder: (BuildContext context, GoRouterState state) {
          final String shopId = state.pathParameters['id'] ?? '';
          return ShopDetailScreen(shopId: shopId);
        },
      ),
      GoRoute(
        path: '/map',
        builder: (BuildContext context, GoRouterState state) {
          final Object? extra = state.extra;
          final ShopMapInitialArgs args = extra is ShopMapInitialArgs
              ? extra
              : const ShopMapInitialArgs();
          return ShopMapScreen(initialArgs: args);
        },
      ),
      GoRoute(
        path: '/settings/ai',
        builder: (BuildContext context, GoRouterState state) =>
            const AiSettingsScreen(),
      ),
    ],
  );
}

class _TasteTrailShell extends StatelessWidget {
  const _TasteTrailShell({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: TasteTrailBottomNav(
        currentIndex: navigationShell.currentIndex,
        onSelectTab: (int index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
        onOpenQuickLog: () => showQuickLogSheet(context),
      ),
    );
  }
}
