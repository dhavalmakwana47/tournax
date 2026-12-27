import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/api/api_constants.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/constants/app_assets.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/portal_ui.dart';
import '../../../authentication/presentation/controller/login_controller.dart';
import '../../../organizer_dashboard/presentation/pages/organizer_dashboard_page.dart';
import '../../../organizer_dashboard/presentation/pages/organizer_requests_page.dart';
import '../../../organizer_scrims/presentation/pages/organizer_scrims_page.dart';
import '../../../player_dashboard/presentation/pages/player_dashboard_page.dart';
import '../../../player_requests/presentation/pages/player_requests_page.dart';
import '../../../player_squads/presentation/pages/player_squads_page.dart';
import '../../../profile/presentation/controller/profile_controller.dart';
import '../../../profile/presentation/pages/profile_page.dart';
import '../../../tournament/presentation/pages/organizer/tournament_list_page.dart';
import '../../../tournament/presentation/pages/player/player_tournament_list_page.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(profileControllerProvider.notifier).fetch();
    });
  }

  bool _isOrganizer(String? role) {
    if (role == null) return false;
    final r = role.toLowerCase();
    return r.contains('organizer') || r.contains('organiser');
  }

  @override
  Widget build(BuildContext context) {
    // --- Primary: role from SecureStorage (available instantly) ---
    final roleAsync = ref.watch(userRoleProvider);

    // --- Fallbacks from in-memory state (for cases where storage read is
    //     still in-flight, or after a same-session login) ---
    final profileRole = ref.watch(profileControllerProvider).profile?.role;
    final loginRole = ref.watch(loginControllerProvider).user?.role;

    // Resolve role: storage → profile API → login state → null (show loading)
    final resolvedRole = roleAsync.maybeWhen(
      data: (r) => r ?? profileRole ?? loginRole,
      orElse: () => profileRole ?? loginRole,
    );

    // While role is genuinely unknown (storage hasn't returned yet and no
    // in-memory fallback), show a minimal loading indicator so we never
    // accidentally flash the wrong screen.
    if (resolvedRole == null && roleAsync.isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    final isOrganizer = _isOrganizer(resolvedRole);

    final List<Widget> pages = isOrganizer
        ? [
            OrganizerDashboardPage(
              onViewTournaments: () => setState(() => _currentIndex = 1),
              onViewScrims: () => setState(() => _currentIndex = 2),
              onViewRequests: () => setState(() => _currentIndex = 3),
            ),
            const TournamentListPage(),
            const OrganizerScrimsPage(embedded: true),
            const OrganizerRequestsPage(),
            const ProfilePage(),
          ]
        : [
            PlayerDashboardPage(
              onBrowseTournaments: () => setState(() => _currentIndex = 1),
            ),
            const PlayerTournamentListPage(),
            const PlayerSquadsPage(),
            PlayerRequestsPage(
              onBrowseTournaments: () => setState(() => _currentIndex = 1),
            ),
            const ProfilePage(),
          ];

    final safeIndex = _currentIndex < pages.length ? _currentIndex : 0;
    final useRail = PortalBreakpoints.useNavRail(context);
    final bodyContent = IndexedStack(index: safeIndex, children: pages);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(),
      body: useRail
          ? Row(
              children: [
                _buildNavigationRail(isOrganizer, safeIndex),
                const VerticalDivider(
                  color: AppColors.divider,
                  width: 1,
                  thickness: 1,
                ),
                Expanded(child: bodyContent),
              ],
            )
          : bodyContent,
      floatingActionButton: (isOrganizer && safeIndex == 1)
          ? FloatingActionButton(
              onPressed: () => context.pushNamed(AppRoutes.createTournament),
              backgroundColor: AppColors.primary,
              elevation: 4,
              shape: const CircleBorder(),
              child: const Icon(
                Icons.add_rounded,
                color: AppColors.textPrimary,
                size: 28,
              ),
            )
          : null,
      bottomNavigationBar:
          useRail ? null : _buildBottomNavigationBar(isOrganizer, safeIndex),
    );
  }

  bool _openingWebsite = false;

  void _showWebsiteError(String message) {
    if (!mounted) return;
    showPortalSnackBar(context, message, isError: true);
  }

  Future<void> _openWebsite() async {
    if (_openingWebsite) return;
    setState(() => _openingWebsite = true);

    try {
      final response = await ref
          .read(apiClientProvider)
          .post(ApiConstants.webHandoff);
      final data = response['data'] as Map<String, dynamic>?;
      final url = data?['url'] as String?;
      if (url == null || url.isEmpty) {
        _showWebsiteError('Could not create website sign-in link.');
        return;
      }

      final launched = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        _showWebsiteError('Could not open the website in your browser.');
      }
    } on ApiException catch (e) {
      _showWebsiteError(e.message);
    } catch (_) {
      _showWebsiteError('Could not open the website.');
    } finally {
      if (mounted) setState(() => _openingWebsite = false);
    }
  }

  AppBar _buildAppBar() {
    return AppBar(
      automaticallyImplyLeading: false,
      titleSpacing: AppSpacing.md,
      actions: [
        Center(
          child: InkWell(
            onTap: _openingWebsite ? null : _openWebsite,
            borderRadius: BorderRadius.circular(AppRadius.full),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppRadius.full),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.38),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_openingWebsite)
                    const SizedBox(
                      width: 13,
                      height: 13,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    )
                  else
                    const Icon(
                      Icons.open_in_new_rounded,
                      size: 13.5,
                      color: AppColors.primary,
                    ),
                  const SizedBox(width: 5),
                  const Text(
                    'Website',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),
        IconButton(
          tooltip: 'Settings',
          onPressed: () => context.pushNamed(AppRoutes.settings),
          icon: const Icon(
            Icons.settings_outlined,
            size: 21,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(width: 6),
      ],
      title: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
            ),
            child: Image.asset(
              AppAssets.logo,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.sports_esports_rounded,
                color: AppColors.primary,
                size: 26,
              ),
            ),
          ),
          const SizedBox(width: 8),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'TOURNAX',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: 1.1,
                ),
              ),
              Text(
                'COMPETE. RANK. CONQUER',
                style: TextStyle(
                  fontSize: 8.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.7,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationRail(bool isOrganizer, int safeIndex) {
    final destinations = isOrganizer
        ? const [
            NavigationRailDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard_rounded),
              label: Text('Home'),
            ),
            NavigationRailDestination(
              icon: Icon(Icons.emoji_events_outlined),
              selectedIcon: Icon(Icons.emoji_events_rounded),
              label: Text('Events'),
            ),
            NavigationRailDestination(
              icon: Icon(Icons.bolt_outlined),
              selectedIcon: Icon(Icons.bolt_rounded),
              label: Text('Scrims'),
            ),
            NavigationRailDestination(
              icon: Icon(Icons.assignment_outlined),
              selectedIcon: Icon(Icons.assignment_rounded),
              label: Text('Requests'),
            ),
            NavigationRailDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: Text('Profile'),
            ),
          ]
        : const [
            NavigationRailDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard_rounded),
              label: Text('Home'),
            ),
            NavigationRailDestination(
              icon: Icon(Icons.emoji_events_outlined),
              selectedIcon: Icon(Icons.emoji_events_rounded),
              label: Text('Events'),
            ),
            NavigationRailDestination(
              icon: Icon(Icons.groups_outlined),
              selectedIcon: Icon(Icons.groups_rounded),
              label: Text('Squads'),
            ),
            NavigationRailDestination(
              icon: Icon(Icons.assignment_outlined),
              selectedIcon: Icon(Icons.assignment_rounded),
              label: Text('Requests'),
            ),
            NavigationRailDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: Text('Profile'),
            ),
          ];

    return NavigationRail(
      selectedIndex: safeIndex,
      onDestinationSelected: (index) => setState(() => _currentIndex = index),
      backgroundColor: AppColors.surface,
      labelType: NavigationRailLabelType.all,
      indicatorColor: AppColors.primary.withValues(alpha: 0.16),
      selectedIconTheme: const IconThemeData(color: AppColors.primary),
      unselectedIconTheme: const IconThemeData(color: AppColors.textSecondary),
      selectedLabelTextStyle: const TextStyle(
        color: AppColors.primary,
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
      ),
      unselectedLabelTextStyle: const TextStyle(
        color: AppColors.textSecondary,
        fontSize: 11.5,
        fontWeight: FontWeight.w500,
      ),
      destinations: destinations,
    );
  }

  Widget _buildBottomNavigationBar(bool isOrganizer, int safeIndex) {
    final items = isOrganizer
        ? const [
            BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_outlined),
              activeIcon: Icon(
                Icons.dashboard_rounded,
                color: AppColors.primary,
              ),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.emoji_events_outlined),
              activeIcon: Icon(
                Icons.emoji_events_rounded,
                color: AppColors.primary,
              ),
              label: 'Events',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.bolt_outlined),
              activeIcon: Icon(
                Icons.bolt_rounded,
                color: AppColors.primary,
              ),
              label: 'Scrims',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.assignment_outlined),
              activeIcon: Icon(
                Icons.assignment_rounded,
                color: AppColors.primary,
              ),
              label: 'Requests',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded),
              activeIcon: Icon(Icons.person_rounded, color: AppColors.primary),
              label: 'Profile',
            ),
          ]
        : const [
            BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_outlined),
              activeIcon: Icon(
                Icons.dashboard_rounded,
                color: AppColors.primary,
              ),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.emoji_events_outlined),
              activeIcon: Icon(
                Icons.emoji_events_rounded,
                color: AppColors.primary,
              ),
              label: 'Events',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.groups_outlined),
              activeIcon: Icon(
                Icons.groups_rounded,
                color: AppColors.primary,
              ),
              label: 'Squads',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.assignment_outlined),
              activeIcon: Icon(
                Icons.assignment_rounded,
                color: AppColors.primary,
              ),
              label: 'Requests',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded),
              activeIcon: Icon(Icons.person_rounded, color: AppColors.primary),
              label: 'Profile',
            ),
          ];

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.divider, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: BottomNavigationBar(
          currentIndex: safeIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          type: BottomNavigationBarType.fixed,
          backgroundColor: AppColors.surface,
          selectedItemColor: AppColors.primary,
          unselectedItemColor: AppColors.textSecondary,
          selectedFontSize: 11,
          unselectedFontSize: 11,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500),
          elevation: 0,
          items: items,
        ),
      ),
    );
  }
}
