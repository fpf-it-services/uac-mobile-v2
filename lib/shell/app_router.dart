import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uac_app/core/utils/breakpoints.dart';
import 'package:uac_app/features/admin/screens/admin_stats_screen.dart';
import 'package:uac_app/features/admin/screens/audit_screen.dart';
import 'package:uac_app/features/admin/screens/referentials_management_screen.dart';
import 'package:uac_app/features/admin/screens/user_form_screen.dart';
import 'package:uac_app/features/admin/screens/users_screen.dart';
import 'package:uac_app/features/admin/screens/partners_management_screen.dart';
import 'package:uac_app/features/admin/screens/agreement_models_management_screen.dart';
import 'package:uac_app/features/admin/screens/entities_management_screen.dart';
import 'package:uac_app/features/admin/screens/success_stories_management_screen.dart';
import 'package:uac_app/features/admin/screens/testimonials_management_screen.dart';
import 'package:uac_app/features/admin/screens/tags_management_screen.dart';
import 'package:uac_app/features/admin/screens/partner_collection_forms_admin_screen.dart';
import 'package:uac_app/features/agreements/models/agreement.dart';
import 'package:uac_app/features/agreements/screens/agreement_edit_screen.dart';
import 'package:uac_app/features/agreements/screens/agreement_upload_screen.dart';
import 'package:uac_app/features/agreements/screens/agreements_screen.dart';
import 'package:uac_app/features/notifications/screens/notification_preferences_screen.dart';
import 'package:uac_app/features/partner_collection/screens/national_partner_dashboard.dart';
import 'package:uac_app/features/partner_collection/screens/partner_collection_form_screen.dart';
import 'package:uac_app/features/partner_collection/screens/partner_collection_history_screen.dart';
import 'package:uac_app/features/projects/screens/my_projects_screen.dart';
import 'package:uac_app/features/analytics/screens/analytics_screen.dart';
import 'package:uac_app/features/projects/models/project.dart';
import 'package:uac_app/features/projects/screens/project_form_screen.dart';
import 'package:uac_app/features/reports/screens/annual_reports_screen.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';
import 'package:uac_app/features/auth/screens/forgot_password_screen.dart';
import 'package:uac_app/features/auth/screens/login_screen.dart';
import 'package:uac_app/features/auth/screens/otp_screen.dart';
import 'package:uac_app/features/auth/screens/reset_password_screen.dart';
import 'package:uac_app/features/dashboard/screens/dashboard_screen.dart';
import 'package:uac_app/features/notifications/screens/notifications_screen.dart';
import 'package:uac_app/features/partnerships/models/partnership.dart';
import 'package:uac_app/features/partnerships/screens/partnership_detail_screen.dart';
import 'package:uac_app/features/partnerships/screens/partnership_form_screen.dart';
import 'package:uac_app/features/partnerships/screens/partnerships_screen.dart';
import 'package:uac_app/features/profile/screens/profile_screen.dart';
import 'package:uac_app/features/projects/screens/project_detail_screen.dart';
import 'package:uac_app/features/projects/screens/projects_screen.dart';
import 'package:uac_app/features/updates/providers/update_provider.dart';
import 'package:uac_app/features/updates/screens/update_required_screen.dart';
import 'package:uac_app/shared/models/user.dart';
import 'package:uac_app/shell/desktop_shell.dart';
import 'package:uac_app/shell/mobile_shell.dart';
import 'package:uac_app/shell/public_shell.dart';
import 'package:uac_app/features/splash/screens/splash_screen.dart';
import 'package:uac_app/features/splash/providers/splash_provider.dart';
import 'package:uac_app/features/public_space/screens/home_screen.dart';
import 'package:uac_app/features/public_space/screens/public_partnerships_screen.dart';
import 'package:uac_app/features/public_space/screens/map_screen.dart';
import 'package:uac_app/features/public_space/screens/models_screen.dart';
import 'package:uac_app/features/public_space/screens/stats_screen.dart';
import 'package:uac_app/features/public_space/screens/projects_screen.dart';
import 'package:uac_app/features/public_space/screens/agreements_screen.dart';
import 'package:uac_app/features/public_space/screens/analytics_screen.dart';
import 'package:uac_app/features/public_space/screens/ai_tools_screen.dart';
import 'package:uac_app/features/ai_chat/screens/ai_chat_screen.dart';
import 'package:uac_app/features/admin/screens/agreement_categories_screen.dart';
import 'package:uac_app/features/admin/screens/partner_categories_screen.dart';
import 'package:uac_app/features/admin/screens/agreement_national_stats_screen.dart';
import 'package:uac_app/features/admin/screens/national_partner_accounts_screen.dart';
import 'package:uac_app/features/admin/screens/international_users_management_screen.dart';
import 'package:uac_app/features/admin/screens/international_stats_screen.dart';
import 'package:uac_app/features/profile/screens/change_password_screen.dart';
import 'package:uac_app/features/help/screens/quick_help_screen.dart';
import 'package:uac_app/features/help/screens/user_manual_screen.dart';
import 'package:uac_app/features/settings/screens/settings_screen.dart';
import 'package:uac_app/features/admin/screens/email_config_screen.dart';

// ─── Provider ──────────────────────────────────────────────────────────────

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = _RouterNotifier(ref);
  return GoRouter(
    refreshListenable: notifier,
    initialLocation: '/splash',
    redirect: notifier._redirect,
    routes: _routes,
  );
});

// ─── Notifier ───────────────────────────────────────────────────────────────

class _RouterNotifier extends ChangeNotifier {
  _RouterNotifier(this._ref) {
    _ref.listen(authProvider, (_, _) => notifyListeners());
    _ref.listen(forceUpdateProvider, (_, _) => notifyListeners());
    _ref.listen(splashCompleteProvider, (_, _) => notifyListeners());
  }

  final Ref _ref;

  String? _redirect(BuildContext context, GoRouterState state) {
    final auth = _ref.read(authProvider);
    return resolveRedirect(
      location: state.matchedLocation,
      forceUpdate: _ref.read(forceUpdateProvider),
      authIsLoading: auth.isLoading,
      isAuthenticated: auth.valueOrNull?.isAuthenticated ?? false,
      role: auth.valueOrNull?.user?.role,
      splashComplete: _ref.read(splashCompleteProvider),
    );
  }
}

// ─── Logique de redirection (pure, testable) ────────────────────────────────

/// Décide de la destination d'une navigation à partir de l'état applicatif.
///
/// Fonction pure : aucune dépendance au BuildContext ni aux providers, pour que
/// les gardes par rôle soient couvertes exhaustivement par les tests.
String? resolveRedirect({
  required String location,
  required bool forceUpdate,
  required bool authIsLoading,
  required bool isAuthenticated,
  required String? role,
  required bool splashComplete,
}) {
    // Force update takes priority over everything.
    if (forceUpdate) {
      return location == '/update-required' ? null : '/update-required';
    }

    // Auth guard
    if (authIsLoading) return null;

    final loc = location;
    final isAuthRoute = loc.startsWith('/login') ||
        loc.startsWith('/otp') ||
        loc.startsWith('/forgot-password') ||
        loc.startsWith('/reset-password');

    final isPublicRoute = loc.startsWith('/public') || loc == '/splash' || loc == '/ai-chat';

    if (!splashComplete) {
      return loc == '/splash' ? null : '/splash';
    } else if (loc == '/splash') {
      return isAuthenticated ? '/' : '/public';
    }

    if (!isAuthenticated && !isAuthRoute && !isPublicRoute) return '/public';
    if (isAuthenticated && isAuthRoute) return '/';

    // partenaire_national : redirige le dashboard vers son espace dédié
    if (isAuthenticated && loc == '/' &&
        role == 'partenaire_national') {
      return '/partner-dashboard';
    }

    // Admin guard: /admin/* requires admin-like roles
    if (loc.startsWith('/admin')) {
      final r = role ?? '';
      const adminLikeRoles = {
        'admin', 'super_admin',
        'admin_national', 'admin_international',
        'charge_cooperation_national',
        'charge_cooperation_international',
        'charge_cooperation_entite',
      };
      if (!adminLikeRoles.contains(r)) return '/';

      const superAdminOnlyRoutes = ['/admin/stats', '/admin/audit',
        '/admin/agreement-categories', '/admin/partner-categories',
        '/admin/email-config'];
      if (superAdminOnlyRoutes.any((r) => loc.startsWith(r))) {
        if (r != 'super_admin' && r != 'admin') return '/';
      }

      const nationalOnlyRoutes = ['/admin/national-partner-accounts', '/admin/national-stats'];
      if (nationalOnlyRoutes.any((r) => loc.startsWith(r))) {
        const nationalRoles = {'charge_cooperation_national', 'admin_national', 'super_admin', 'admin'};
        if (!nationalRoles.contains(r)) return '/';
      }

      const internationalOnlyRoutes = ['/admin/international-users', '/admin/international-stats'];
      if (internationalOnlyRoutes.any((r) => loc.startsWith(r))) {
        const intlRoles = {
          'charge_cooperation_international', 'charge_cooperation_entite',
          'admin_international', 'super_admin', 'admin',
        };
        if (!intlRoles.contains(r)) return '/';
      }

      // Collections : scope national uniquement
      if (loc.startsWith('/admin/partner-collection-forms')) {
        const natRoles = {'charge_cooperation_national', 'admin_national', 'super_admin', 'admin'};
        if (!natRoles.contains(r)) return '/';
      }
    }

    // Guard /reports/annual : scope international uniquement
    if (loc.startsWith('/reports/annual')) {
      final r = role ?? '';
      const annualReportRoles = {
        'super_admin', 'admin',
        'admin_international',
        'charge_cooperation_international',
        'charge_cooperation_entite',
      };
      if (!annualReportRoles.contains(r)) return '/';
    }

    // Guard /my-projects : porteur_projets uniquement
    if (loc.startsWith('/my-projects')) {
      final r = role ?? '';
      if (r != 'porteur_projets') return '/';
    }

    // Guard /partner-collection : partenaire_national (et admin_national pour l'admin)
    if (loc.startsWith('/partner-collection')) {
      final r = role ?? '';
      const allowed = {'partenaire_national', 'admin_national', 'charge_cooperation_national', 'super_admin', 'admin'};
      if (!allowed.contains(r)) return '/';
    }

    return null;
}

// ─── Routes ─────────────────────────────────────────────────────────────────

final _routes = <RouteBase>[
  // ── Splash (no shell) ──────────────────────────
  GoRoute(
    path: '/splash',
    builder: (_, _) => const SplashScreen(),
  ),

  // ── Force update (no shell) ────────────────────
  GoRoute(
    path: '/update-required',
    builder: (_, _) => const UpdateRequiredScreen(),
  ),

  // ── Auth (no shell) ────────────────────────────
  GoRoute(
    path: '/login',
    builder: (_, _) => const LoginScreen(),
  ),
  GoRoute(
    path: '/otp',
    builder: (_, state) {
      final extra = state.extra as Map<String, dynamic>? ?? {};
      return OtpScreen(
        userId: extra['userId'] as int? ?? 0,
        email: extra['email'] as String? ?? '',
      );
    },
  ),
  GoRoute(
    path: '/forgot-password',
    builder: (_, _) => const ForgotPasswordScreen(),
  ),
  GoRoute(
    path: '/reset-password',
    builder: (_, state) {
      final extra = state.extra as Map<String, dynamic>? ?? {};
      return ResetPasswordScreen(email: extra['email'] as String? ?? '');
    },
  ),

  // ── Public shell ───────────────────────────────
  StatefulShellRoute.indexedStack(
    builder: (context, _, navigationShell) => PublicShell(navigationShell: navigationShell),
    branches: [
      StatefulShellBranch(routes: [GoRoute(path: '/public', builder: (_, _) => const PublicHomeScreen())]),
      StatefulShellBranch(routes: [GoRoute(path: '/public/partnerships', builder: (_, _) => const PublicPartnershipsScreen())]),
      StatefulShellBranch(routes: [GoRoute(path: '/public/map', builder: (_, _) => const PublicMapScreen())]),
      StatefulShellBranch(routes: [GoRoute(path: '/public/models', builder: (_, _) => const PublicModelsScreen())]),
      StatefulShellBranch(routes: [GoRoute(path: '/public/stats', builder: (_, _) => const PublicStatsScreen())]),
      StatefulShellBranch(routes: [GoRoute(path: '/public/projects', builder: (_, _) => const PublicProjectsScreen())]),
      StatefulShellBranch(routes: [GoRoute(path: '/public/agreements', builder: (_, _) => const PublicAgreementsScreen())]),
      StatefulShellBranch(routes: [GoRoute(path: '/public/analytics', builder: (_, _) => const PublicAnalyticsScreen())]),
    ],
  ),
  GoRoute(
    path: '/public/ai-tools',
    builder: (_, _) => const PublicAiToolsScreen(),
  ),

  // ── Authenticated shell ────────────────────────
  // AppShell wraps all authenticated routes with sidebar on desktop.
  // On mobile or unauthenticated, AppShell returns child directly.
  // StatefulShellRoute is nested LAST to prevent :id from capturing specific paths.
  ShellRoute(
    builder: (context, state, child) => AppShell(
      location: state.matchedLocation,
      child: child,
    ),
    routes: [
      // Forms (before StatefulShellRoute to avoid :id conflicts)
      GoRoute(
        path: '/partnerships/new',
        builder: (_, _) => const PartnershipFormScreen(),
      ),
      GoRoute(
        path: '/partnerships/:id/edit',
        builder: (_, state) => PartnershipFormScreen(
          partnership: state.extra as Partnership?,
        ),
      ),
      GoRoute(
        path: '/projects/new',
        builder: (_, _) => const ProjectFormScreen(),
      ),
      GoRoute(
        path: '/projects/:id/edit',
        builder: (_, state) => ProjectFormScreen(
          project: state.extra as Project?,
        ),
      ),
      GoRoute(
        path: '/agreements/new',
        builder: (_, _) => const AgreementUploadScreen(),
      ),
      GoRoute(
        path: '/agreements/:id/edit',
        builder: (_, state) => AgreementEditScreen(
          agreement: state.extra as Agreement,
        ),
      ),

      // Admin routes (specific paths before dynamic ones)
      GoRoute(path: '/admin/users/new', builder: (_, state) => UserFormScreen(isInternational: state.extra == true)),
      GoRoute(
        path: '/admin/users/:id',
        builder: (_, state) => UserFormScreen(user: state.extra as AppUser?),
      ),
      GoRoute(path: '/admin/users', builder: (_, _) => const UsersScreen()),
      GoRoute(path: '/admin/referentials', builder: (_, _) => const ReferentialsManagementScreen()),
      GoRoute(path: '/admin/entities', builder: (_, _) => const EntitiesManagementScreen()),
      GoRoute(path: '/admin/partners', builder: (_, _) => const PartnersManagementScreen()),
      GoRoute(path: '/admin/agreement-models', builder: (_, _) => const AgreementModelsManagementScreen()),
      GoRoute(path: '/admin/success-stories', builder: (_, _) => const SuccessStoriesManagementScreen()),
      GoRoute(path: '/admin/testimonials', builder: (_, _) => const TestimonialsManagementScreen()),
      GoRoute(path: '/admin/tags', builder: (_, _) => const TagsManagementScreen()),
      GoRoute(path: '/admin/partner-collection-forms', builder: (_, _) => const PartnerCollectionFormsAdminScreen()),
      GoRoute(path: '/admin/audit', builder: (_, _) => const AuditScreen()),
      GoRoute(path: '/admin/stats', builder: (_, _) => const AdminStatsScreen()),
      GoRoute(path: '/admin/agreement-categories', builder: (_, _) => const AgreementCategoriesScreen()),
      GoRoute(path: '/admin/partner-categories', builder: (_, _) => const PartnerCategoriesScreen()),
      GoRoute(path: '/admin/national-stats', builder: (_, _) => const AgreementNationalStatsScreen()),
      GoRoute(path: '/admin/national-partner-accounts', builder: (_, _) => const NationalPartnerAccountsScreen()),
      GoRoute(path: '/admin/international-stats', builder: (_, _) => const InternationalStatsScreen()),
      GoRoute(path: '/admin/international-users', builder: (_, _) => const InternationalUsersManagementScreen()),
      GoRoute(path: '/admin/email-config', builder: (_, _) => const EmailConfigScreen()),

      // Tools
      GoRoute(path: '/ai-chat', builder: (_, _) => const AiChatScreen()),
      GoRoute(path: '/analytics', builder: (_, _) => const AnalyticsScreen()),
      GoRoute(path: '/agreements', builder: (_, _) => const AgreementsScreen()),
      GoRoute(path: '/reports/annual', builder: (_, _) => const AnnualReportsScreen()),

      // Profile, preferences, help
      GoRoute(path: '/profile/change-password', builder: (_, _) => const ChangePasswordScreen()),
      GoRoute(path: '/notifications/preferences', builder: (_, _) => const NotificationPreferencesScreen()),
      GoRoute(path: '/help/manual', builder: (_, _) => const UserManualScreen()),
      GoRoute(path: '/help/quick', builder: (_, _) => const QuickHelpScreen()),
      GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),

      // Partner collection (partenaire_national)
      GoRoute(path: '/partner-collection/new', builder: (_, _) => const PartnerCollectionFormScreen()),
      GoRoute(path: '/partner-collection', builder: (_, _) => const PartnerCollectionHistoryScreen()),
      GoRoute(path: '/partner-dashboard', builder: (_, _) => const NationalPartnerDashboard()),

      // Porteur de projets
      GoRoute(path: '/my-projects', builder: (_, _) => const MyProjectsScreen()),

      // Main authenticated branches — LAST (StatefulShellRoute preserves tab state)
      StatefulShellRoute.indexedStack(
        builder: (context, _, navigationShell) {
          if (Breakpoints.isDesktop(context)) return navigationShell;
          return MobileShell(navigationShell: navigationShell);
        },
        branches: [
          // 0 — Dashboard
          StatefulShellBranch(
            routes: [GoRoute(path: '/', builder: (_, _) => const DashboardScreen())],
          ),
          // 1 — Partnerships
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/partnerships',
                builder: (_, _) => const PartnershipsScreen(),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (_, state) => PartnershipDetailScreen(
                      slug: state.pathParameters['id']!,
                    ),
                  ),
                  GoRoute(
                    path: 'agreements',
                    builder: (_, _) => const AgreementsScreen(),
                  ),
                ],
              ),
            ],
          ),
          // 2 — Projects
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/projects',
                builder: (_, _) => const ProjectsScreen(),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (_, state) => ProjectDetailScreen(
                      slug: state.pathParameters['id']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          // 3 — Notifications
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/notifications', builder: (_, _) => const NotificationsScreen()),
            ],
          ),
          // 4 — Profile
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
            ],
          ),
        ],
      ),
    ],
  ),
];
