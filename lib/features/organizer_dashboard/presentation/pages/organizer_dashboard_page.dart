import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../profile/presentation/controller/profile_controller.dart';
import '../controller/organizer_dashboard_controller.dart';
import 'organizer_requests_page.dart';

class OrganizerDashboardPage extends ConsumerStatefulWidget {
  const OrganizerDashboardPage({
    super.key,
    this.onViewRequests,
    this.onViewTournaments,
  });

  final VoidCallback? onViewRequests;
  final VoidCallback? onViewTournaments;

  @override
  ConsumerState<OrganizerDashboardPage> createState() =>
      _OrganizerDashboardPageState();
}

class _OrganizerDashboardPageState
    extends ConsumerState<OrganizerDashboardPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(organizerDashboardControllerProvider.notifier).fetch(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(organizerDashboardControllerProvider);
    final isMutating = ref.watch(
      organizerRequestsControllerProvider.select((s) => s.isMutating),
    );
    final profileName = ref.watch(
      profileControllerProvider.select((s) => s.profile?.name),
    );
    final dashboard = state.dashboard;

    if (state.isLoading && dashboard == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (state.errorMessage != null && dashboard == null) {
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
                state.errorMessage!,
                style: AppTextStyles.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.lg),
              ElevatedButton(
                onPressed: () => ref
                    .read(organizerDashboardControllerProvider.notifier)
                    .fetch(refresh: true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                ),
                child: const Text('Retry', style: AppTextStyles.labelLarge),
              ),
            ],
          ),
        ),
      );
    }

    if (dashboard == null) return const SizedBox.shrink();

    final s = dashboard.stats;
    final m = s.matchStats;
    final org = dashboard.organization;
    final firstName = (profileName ?? 'Organizer').trim().split(' ').first;

    return RefreshIndicator(
      onRefresh: () => ref
          .read(organizerDashboardControllerProvider.notifier)
          .fetch(refresh: true),
      color: AppColors.primary,
      backgroundColor: AppColors.cardBackground,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hey, $firstName 👋',
                      style: AppTextStyles.headlineMedium.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      org.name ?? 'Organizer Command Center',
                      style: AppTextStyles.bodyMedium,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  'ORG ${org.completionPercent}%',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: _KpiTile(
                  label: 'Tournaments',
                  value: '${s.totalTournaments}',
                  icon: Icons.emoji_events_rounded,
                  color: AppColors.primary,
                  onTap: widget.onViewTournaments,
                ),
              ),
              const SizedBox(width: AppSpacing.sm + 2),
              Expanded(
                child: _KpiTile(
                  label: 'Enrolled Teams',
                  value: '${s.totalEnrolledTeams}',
                  icon: Icons.groups_rounded,
                  color: AppColors.upcomingStatus,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm + 2),
          Row(
            children: [
              Expanded(
                child: _KpiTile(
                  label: 'Pending Requests',
                  value: '${s.pendingRequestsCount}',
                  icon: Icons.assignment_outlined,
                  color: AppColors.warning,
                  onTap: widget.onViewRequests,
                ),
              ),
              const SizedBox(width: AppSpacing.sm + 2),
              Expanded(
                child: _KpiTile(
                  label: 'Open Regs',
                  value: '${s.openRegistrationsCount}',
                  icon: Icons.how_to_reg_rounded,
                  color: AppColors.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Matches Overview', style: AppTextStyles.titleMedium),
                const SizedBox(height: AppSpacing.sm + 2),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _MatchMini('Live', '${m.live}', AppColors.liveStatus),
                    _MatchMini(
                      'Scheduled',
                      '${m.scheduled}',
                      AppColors.upcomingStatus,
                    ),
                    _MatchMini(
                      'Completed',
                      '${m.completed}',
                      AppColors.completedStatus,
                    ),
                    _MatchMini('Total', '${m.total}', AppColors.primary),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          InkWell(
            onTap: () => context.pushNamed(AppRoutes.organizerScrims),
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
                  Icon(Icons.bolt_rounded, color: AppColors.primary),
                  SizedBox(width: AppSpacing.sm + 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Scrims Management',
                          style: AppTextStyles.titleMedium,
                        ),
                        Text(
                          'Series, sessions, bookings, lock & room credentials',
                          style: AppTextStyles.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: AppColors.primary),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              const Icon(
                Icons.pending_actions_rounded,
                size: 18,
                color: AppColors.warning,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Pending Requests (${s.pendingRequestsCount})',
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (widget.onViewRequests != null)
                TextButton(
                  onPressed: widget.onViewRequests,
                  child: const Text('View All', style: AppTextStyles.link),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          if (dashboard.pendingRequests.isEmpty)
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppColors.cardBackground,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: const Text(
                'All caught up — no pending team applications right now.',
                style: AppTextStyles.bodyMedium,
                textAlign: TextAlign.center,
              ),
            )
          else
            ...dashboard.pendingRequests.take(5).map(
                  (r) => OrganizerRequestCard(
                    request: r,
                    isMutating: isMutating,
                  ),
                ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(AppRadius.sm + 2),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: AppSpacing.sm + 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: AppTextStyles.headlineMedium.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    label,
                    style: AppTextStyles.bodySmall.copyWith(fontSize: 11),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MatchMini extends StatelessWidget {
  const _MatchMini(this.label, this.value, this.color);

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: AppTextStyles.titleMedium.copyWith(
            color: color,
            fontWeight: FontWeight.w800,
            fontSize: 16,
          ),
        ),
        Text(label, style: AppTextStyles.bodySmall.copyWith(fontSize: 10)),
      ],
    );
  }
}
