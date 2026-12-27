import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hg_flutter/app/container.dart';
import 'package:hg_flutter/app/splash_screen.dart';
import 'package:hg_flutter/core/session/session.dart';
import 'package:hg_flutter/core/telemetry/telemetry.dart';
import 'package:hg_flutter/features/auth/presentation/forgot_password_screen.dart';
import 'package:hg_flutter/features/auth/presentation/sign_in_screen.dart';
import 'package:hg_flutter/features/auth/presentation/sign_up_screen.dart';
import 'package:hg_flutter/features/auth/presentation/welcome_screen.dart';
import 'package:hg_flutter/features/home/presentation/home_screen.dart';
import 'package:hg_flutter/features/home/presentation/item_detail_screen.dart';
import 'package:hg_flutter/features/notifications/presentation/notifications_controller.dart';
import 'package:hg_flutter/features/notifications/presentation/notifications_screen.dart';
import 'package:hg_flutter/features/onboarding/onboarding_screen.dart';
import 'package:hg_flutter/features/profile/presentation/profile_screen.dart';
import 'package:hg_flutter/features/settings/presentation/settings_screen.dart';
import 'package:hg_flutter/shared/theme/app_theme.dart';
import 'package:hg_flutter/shared/theme/tokens.dart';
import 'package:hg_flutter/shared/ui/icons/app_icon.dart';

String? normalizeDeepLink(String raw) {
  final uri = Uri.tryParse(raw.trim());
  if (uri == null) {
    return null;
  }
  if (uri.scheme == 'hgapp') {
    final host = uri.host;
    final path = uri.path;
    final combined = '/$host$path'.replaceAll('//', '/');
    return combined == '/' ? '/home' : combined;
  }
  if (uri.scheme == 'https' && uri.host == 'hgapp.example.com') {
    return uri.path.isEmpty ? '/home' : uri.path;
  }
  if (raw.startsWith('/')) {
    return raw;
  }
  return null;
}

class _TelemetryRouteObserver extends NavigatorObserver {
  _TelemetryRouteObserver(this._telemetry);

  final DefaultTelemetryService _telemetry;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    final name = route.settings.name;
    if (name != null && name.isNotEmpty) {
      _telemetry.trackScreen(name);
    }
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final session = ref.watch(sessionProvider);
  final onboardingDone = ref.watch(onboardingDoneProvider);
  final telemetry = ref.watch(telemetryProvider);

  const authRoutes = <String>{
    '/welcome',
    '/sign-in',
    '/sign-up',
    '/forgot-password',
  };

  return GoRouter(
    initialLocation: '/splash',
    observers: <NavigatorObserver>[_TelemetryRouteObserver(telemetry)],
    redirect: (context, state) {
      final loc = state.matchedLocation;

      if (session.status == SessionStatus.unknown) {
        return loc == '/splash' ? null : '/splash';
      }

      if (!onboardingDone) {
        return loc == '/onboarding' ? null : '/onboarding';
      }

      if (!session.isAuthenticated) {
        if (authRoutes.contains(loc)) {
          return null;
        }
        return '/welcome';
      }

      if (loc == '/splash' ||
          loc == '/onboarding' ||
          authRoutes.contains(loc)) {
        return '/home';
      }
      return null;
    },
    routes: <RouteBase>[
      GoRoute(
        path: '/splash',
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        name: 'onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/welcome',
        name: 'welcome',
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: '/sign-in',
        name: 'sign-in',
        builder: (context, state) => const SignInScreen(),
      ),
      GoRoute(
        path: '/sign-up',
        name: 'sign-up',
        builder: (context, state) => const SignUpScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        name: 'forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _AppTabsScaffold(navigationShell: navigationShell);
        },
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/home',
                name: 'home',
                builder: (context, state) => const HomeScreen(),
                routes: <RouteBase>[
                  GoRoute(
                    path: 'items/:id',
                    name: 'item-detail',
                    builder: (context, state) => ItemDetailScreen(
                      itemId: state.pathParameters['id'] ?? '',
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/notifications',
                name: 'notifications',
                builder: (context, state) => const NotificationsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/profile',
                name: 'profile',
                builder: (context, state) => const ProfileScreen(),
                routes: <RouteBase>[
                  GoRoute(
                    path: 'settings',
                    name: 'settings',
                    builder: (context, state) => const SettingsScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

class _AppTabsScaffold extends ConsumerWidget {
  const _AppTabsScaffold({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final unread = ref.watch(notificationsProvider).unreadCount;
    final colors = context.colors;

    final tabs = <({AppIconName icon, String label, int badge, String id})>[
      (
        icon: AppIconName.home,
        label: s.t('tabs.home'),
        badge: 0,
        id: 'nav.home',
      ),
      (
        icon: AppIconName.bell,
        label: s.t('tabs.notifications'),
        badge: unread,
        id: 'nav.notifications',
      ),
      (
        icon: AppIconName.user,
        label: s.t('tabs.profile'),
        badge: 0,
        id: 'nav.profile',
      ),
    ];

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: colors.tabBarBg,
          border: Border(top: BorderSide(color: colors.border)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: List<Widget>.generate(tabs.length, (idx) {
                final tab = tabs[idx];
                final active = idx == navigationShell.currentIndex;
                final tint = active ? colors.primary : colors.textMuted;
                final tabSemanticLabel = tab.badge > 0
                    ? '${tab.label}, ${tab.badge} unread'
                    : tab.label;
                return Expanded(
                  child: Semantics(
                    button: true,
                    selected: active,
                    label: tabSemanticLabel,
                    identifier: tab.id,
                    child: GestureDetector(
                      key: ValueKey<String>(tab.id),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => navigationShell.goBranch(
                        idx,
                        initialLocation: idx == navigationShell.currentIndex,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                AppIcon(tab.icon, size: 22, color: tint),
                                if (tab.badge > 0)
                                  Positioned(
                                    right: -8,
                                    top: -4,
                                    child: ExcludeSemantics(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 5,
                                          vertical: 1,
                                        ),
                                        decoration: BoxDecoration(
                                          color: colors.danger,
                                          borderRadius: BorderRadius.circular(
                                            AppRadii.full,
                                          ),
                                        ),
                                        child: Text(
                                          tab.badge > 9 ? '9+' : '${tab.badge}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              tab.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  appTextStyle(
                                    AppTextVariant.caption,
                                    color: tint,
                                  ).copyWith(
                                    fontWeight: active
                                        ? FontWeight.w600
                                        : FontWeight.w400,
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
          ),
        ),
      ),
    );
  }
}
