import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/portal_ui.dart';
import '../../../profile/presentation/controller/profile_controller.dart';
import '../controller/player_dashboard_controller.dart';
import '../widgets/dashboard_sections.dart';
import '../widgets/next_match_card.dart';

class PlayerDashboardPage extends ConsumerStatefulWidget {
  const PlayerDashboardPage({
    super.key,
    this.onBrowseTournaments,
  });

  final VoidCallback? onBrowseTournaments;

  @override
  ConsumerState<PlayerDashboardPage> createState() =>
      _PlayerDashboardPageState();
}

class _PlayerDashboardPageState extends ConsumerState<PlayerDashboardPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(playerDashboardControllerProvider.notifier).fetch(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(playerDashboardControllerProvider);
    final profileName = ref.watch(
      profileControllerProvider.select((s) => s.profile?.name),
    );
    final dashboard = state.dashboard;

    if (state.status == PlayerDashboardStatus.loading && dashboard == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (state.status == PlayerDashboardStatus.error && dashboard == null) {
      return PortalStateView.error(
        message: state.errorMessage ?? 'Failed to load dashboard.',
        onRetry: () => ref
            .read(playerDashboardControllerProvider.notifier)
            .fetch(refresh: true),
      );
    }

    if (dashboard == null) {
      return const SizedBox.shrink();
    }

    final firstName = (profileName ?? 'Player').trim().split(' ').first;
    final hPad = PortalBreakpoints.horizontalPadding(context);

    return RefreshIndicator(
      onRefresh: () => ref
          .read(playerDashboardControllerProvider.notifier)
          .fetch(refresh: true),
      color: AppColors.primary,
      backgroundColor: AppColors.cardBackground,
      child: ResponsivePageBody(
        maxWidth: 1040,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(hPad, AppSpacing.md, hPad, AppSpacing.xl),
          children: [
            // Clean Welcome Header
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Welcome back, $firstName',
                        style: AppTextStyles.headlineMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Track matches, lobbies, and career stats at a glance.',
                        style: AppTextStyles.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (widget.onBrowseTournaments != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  OutlinedButton.icon(
                    onPressed: widget.onBrowseTournaments,
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: AppColors.primary.withValues(alpha: 0.45),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      minimumSize: const Size(0, 36),
                    ),
                    icon: const Icon(
                      Icons.explore_outlined,
                      size: 15,
                      color: AppColors.primary,
                    ),
                    label: const Text(
                      'Events',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.md + 2),
            DashboardKpiGrid(kpis: dashboard.kpis),
            const SizedBox(height: AppSpacing.md),

            // Match Center Primary Shortcut
            PortalCard(
              onTap: () => context.pushNamed(AppRoutes.playerMatches),
              borderColor: AppColors.primary.withValues(alpha: 0.35),
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppRadius.sm + 2),
                    ),
                    child: const Icon(
                      Icons.sports_esports_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Match Center', style: AppTextStyles.titleMedium),
                        SizedBox(height: 1),
                        Text(
                          'Room ID & password, check-in, scorecards & proofs',
                          style: AppTextStyles.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm + 2),

            // Quick Actions Row
            Row(
              children: [
                Expanded(
                  child: _QuickActionTile(
                    icon: Icons.insights_rounded,
                    color: AppColors.accent,
                    label: 'Career Stats',
                    onTap: () => context.pushNamed(AppRoutes.playerStats),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _QuickActionTile(
                    icon: Icons.calendar_month_rounded,
                    color: AppColors.info,
                    label: 'Calendar',
                    onTap: () => context.pushNamed(AppRoutes.playerCalendar),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _QuickActionTile(
                    icon: Icons.bolt_rounded,
                    color: AppColors.success,
                    label: 'Scrims',
                    onTap: () => context.pushNamed(AppRoutes.playerScrims),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),

            if (dashboard.nextMatch != null) ...[
              const DashboardSectionHeader(
                title: 'Next Match',
                icon: Icons.play_circle_outline_rounded,
              ),
              GestureDetector(
                onTap: dashboard.nextMatch!.id != null
                    ? () => context.pushNamed(
                          AppRoutes.playerMatchDetail,
                          extra: dashboard.nextMatch!.id!,
                        )
                    : null,
                child: NextMatchCard(match: dashboard.nextMatch!),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            if (dashboard.isEmpty) ...[
              DashboardEmptyCard(
                onBrowseTournaments: widget.onBrowseTournaments,
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            if (dashboard.joinedTournaments.isNotEmpty) ...[
              JoinedTournamentsSection(
                tournaments: dashboard.joinedTournaments,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (dashboard.squads.isNotEmpty) ...[
              SquadsSection(squads: dashboard.squads),
              const SizedBox(height: AppSpacing.md),
            ],
            if (dashboard.recentApplications.isNotEmpty) ...[
              RecentApplicationsSection(
                applications: dashboard.recentApplications,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (dashboard.gameProfiles.isNotEmpty) ...[
              GameProfilesSection(profiles: dashboard.gameProfiles),
            ],
          ],
        ),
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PortalCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(AppRadius.sm + 2),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
