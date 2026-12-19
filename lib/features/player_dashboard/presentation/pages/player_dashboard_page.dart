import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
          const SizedBox(height: AppSpacing.lg),
          if (dashboard.nextMatch != null) ...[
            const DashboardSectionHeader(
              title: 'Next Match',
              icon: Icons.play_circle_outline_rounded,
            ),
            NextMatchCard(match: dashboard.nextMatch!),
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
