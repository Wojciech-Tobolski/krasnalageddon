import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/providers.dart';
import '../features/building/building_screen.dart';
import '../features/dwarf/dwarf_details_screen.dart';
import '../features/inventory/inventory_screen.dart';
import '../features/map/map_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/shell/home_shell.dart';
import '../features/stats/stats_screen.dart';

/// Building codes may contain "/" (e.g. "C-3/C-4"), so they are encoded in paths.
String buildingLocation(String code) => '/map/building/${Uri.encodeComponent(code)}';
String dwarfLocation(int id) => '/dwarf/$id';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref.listen(sessionProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/map',
    refreshListenable: refresh,
    redirect: (context, state) {
      final joined = ref.read(sessionProvider).hasJoined;
      final atOnboarding = state.matchedLocation == '/onboarding';
      if (!joined) return atOnboarding ? null : '/onboarding';
      return atOnboarding ? '/map' : null;
    },
    routes: [
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
      GoRoute(
        path: '/dwarf/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) => DwarfDetailsScreen(dwarfId: int.tryParse(state.pathParameters['id']!) ?? -1),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => HomeShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/map',
                builder: (_, _) => const MapScreen(),
                routes: [
                  GoRoute(
                    path: 'building/:code',
                    builder: (_, state) => BuildingScreen(code: state.pathParameters['code']!),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/inventory', builder: (_, _) => const InventoryScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/stats', builder: (_, _) => const StatsScreen())],
          ),
        ],
      ),
    ],
  );
});
