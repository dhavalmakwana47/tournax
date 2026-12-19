import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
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
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: AppColors.error,
                size: 48,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                state.errorMessage ?? 'Failed to load dashboard.',
                style: AppTextStyles.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.lg),
              ElevatedButton.icon(
                onPressed: () => ref
                    .read(playerDashboardControllerProvider.notifier)
                    .fetch(refresh: true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                ),
                icon: const Icon(
                  Icons.refresh_rounded,
                  color: AppColors.textPrimary,
                ),
                label: const Text('Retry', style: AppTextStyles.labelLarge),
              ),
            ],
          ),
        ),
      );
    }

    if (dashboard == null) {
      return const SizedBox.shrink();
    }

    final firstName = (profileName ?? 'Player').trim().split(' ').first;

    return RefreshIndicator(
      onRefresh: () => ref
          .read(playerDashboardControllerProvider.notifier)
          .fetch(refresh: true),
      color: AppColors.primary,
      backgroundColor: AppColors.cardBackground,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Text(
            'Hey, $firstName 👋',
            style: AppTextStyles.headlineMedium.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Your tournaments, next match, and career snapshot.',
            style: AppTextStyles.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.lg),
          DashboardKpiGrid(kpis: dashboard.kpis),
          const SizedBox(height: AppSpacing.md),
          InkWell(
            onTap: () => context.pushNamed(AppRoutes.playerMatches),
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.cardBackground,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.35),
                ),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.sports_esports_rounded,
                    color: AppColors.primary,
                  ),
                  SizedBox(width: AppSpacing.sm + 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Match Center',
                          style: AppTextStyles.titleMedium,
                        ),
                        Text(
                          'Room ID/Password, check-in, scorecards & proofs',
                          style: AppTextStyles.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm + 2),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => context.pushNamed(AppRoutes.playerStats),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.cardBackground,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.insights_rounded,
                            color: AppColors.accent, size: 20),
                        SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Career Stats',
                            style: AppTextStyles.titleMedium,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm + 2),
              Expanded(
                child: InkWell(
                  onTap: () => context.pushNamed(AppRoutes.playerScrims),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.cardBackground,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.bolt_rounded,
                            color: AppColors.success, size: 20),
                        SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Scrims',
                            style: AppTextStyles.titleMedium,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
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
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }
}
