import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/portal_ui.dart';
import '../../domain/entities/player_match_entity.dart';
import '../controller/player_match_controller.dart';

class PlayerMatchesPage extends ConsumerStatefulWidget {
  const PlayerMatchesPage({
    super.key,
    this.tournamentId,
    this.tournamentName,
  });

  final int? tournamentId;
  final String? tournamentName;

  @override
  ConsumerState<PlayerMatchesPage> createState() => _PlayerMatchesPageState();
}

class _PlayerMatchesPageState extends ConsumerState<PlayerMatchesPage> {
  final _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    Future.microtask(
      () => ref.read(playerMatchControllerProvider.notifier).fetch(
            status: 'all',
            tournamentId: widget.tournamentId,
            tournamentName: widget.tournamentName,
            updateTournament: true,
          ),
    );
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 200) {
      ref.read(playerMatchControllerProvider.notifier).loadMore();
    }
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(playerMatchControllerProvider);
    final notifier = ref.read(playerMatchControllerProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          state.tournamentId != null
              ? (state.tournamentName ?? 'Tournament Matches')
              : 'Match Center',
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            if (state.tournamentId != null)
              Container(
                width: double.infinity,
                color: AppColors.primary.withValues(alpha: 0.12),
                child: ResponsivePageBody(
                  maxWidth: 960,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: PortalBreakpoints.horizontalPadding(context),
                      vertical: 6,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.filter_alt_rounded,
                          size: 15,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Filtered: ${state.tournamentName ?? 'Tournament #${state.tournamentId}'}',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        TextButton(
                          onPressed: () => notifier.fetch(
                            status: state.selectedStatus,
                            tournamentId: null,
                            tournamentName: null,
                            updateTournament: true,
                          ),
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          child: const Text(
                            'Show All',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(
                  bottom: BorderSide(color: AppColors.divider, width: 1),
                ),
              ),
              child: ResponsivePageBody(
                maxWidth: 960,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: PortalBreakpoints.horizontalPadding(context),
                    vertical: AppSpacing.sm + 4,
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _Chip(
                          label: 'All',
                          count: state.summary.totalCount,
                          selected: state.selectedStatus == 'all',
                          color: AppColors.primary,
                          onTap: () => notifier.fetch(status: 'all'),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        _Chip(
                          label: 'Live',
                          count: state.summary.liveCount,
                          selected: state.selectedStatus == 'live',
                          color: AppColors.liveStatus,
                          onTap: () => notifier.fetch(status: 'live'),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        _Chip(
                          label: 'Upcoming',
                          count: state.summary.upcomingCount,
                          selected: state.selectedStatus == 'upcoming',
                          color: AppColors.upcomingStatus,
                          onTap: () => notifier.fetch(status: 'upcoming'),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        _Chip(
                          label: 'Completed',
                          count: state.summary.completedCount,
                          selected: state.selectedStatus == 'completed',
                          color: AppColors.completedStatus,
                          onTap: () => notifier.fetch(status: 'completed'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => notifier.fetch(refresh: true),
                color: AppColors.primary,
                backgroundColor: AppColors.cardBackground,
                child: ResponsivePageBody(
                  maxWidth: 960,
                  child: _buildBody(state),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(PlayerMatchState state) {
    if (state.isLoading && state.matches.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (state.errorMessage != null && state.matches.isEmpty) {
      return PortalStateView.error(
        message: state.errorMessage!,
        onRetry: () => ref
            .read(playerMatchControllerProvider.notifier)
            .fetch(refresh: true),
      );
    }

    if (state.matches.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 48),
          PortalStateView(
            icon: Icons.sports_esports_outlined,
            title: 'No matches scheduled yet',
            message:
                'Once your squad is assigned to a match lobby, room info and scorecards will appear here.',
          ),
        ],
      );
    }

    return ListView.builder(
      controller: _scrollCtrl,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: state.matches.length + (state.isLoadingMore ? 1 : 0),
      itemBuilder: (context, i) {
        if (i >= state.matches.length) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          );
        }
        return _MatchCard(match: state.matches[i]);
      },
    );
  }
}

class _MatchCard extends ConsumerWidget {
  const _MatchCard({required this.match});

  final PlayerMatchEntity match;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusColor = match.isLive
        ? AppColors.liveStatus
        : (match.isCompleted
            ? AppColors.completedStatus
            : AppColors.upcomingStatus);

    return GestureDetector(
      onTap: () => context.pushNamed(
        AppRoutes.playerMatchDetail,
        extra: match.id,
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.md),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: match.isLive
                ? AppColors.liveStatus.withValues(alpha: 0.45)
                : AppColors.cardBorder,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _Badge(
                  label: (match.status ?? 'UPCOMING').toUpperCase(),
                  color: statusColor,
                ),
                const SizedBox(width: 6),
                if (match.roomAccess.canViewRoom)
                  const _Badge(
                    label: 'ROOM READY',
                    color: AppColors.success,
                  )
                else if (match.roomAccess.canCheckIn)
                  const _Badge(
                    label: 'CHECK-IN OPEN',
                    color: AppColors.warning,
                  ),
                const Spacer(),
                if (match.relativeTime != null)
                  Text(
                    match.relativeTime!,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              match.name ?? 'Match #${match.matchNumber ?? match.id}',
              style: AppTextStyles.titleMedium,
            ),
            if (match.tournamentName != null) ...[
              const SizedBox(height: 2),
              Text(
                match.tournamentName!,
                style: AppTextStyles.bodySmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (match.map != null)
                  Text(match.map!, style: AppTextStyles.bodySmall),
                if (match.scheduledLabel != null)
                  Text('• ${match.scheduledLabel!}',
                      style: AppTextStyles.bodySmall),
                if (match.assignedSlot != null)
                  Text(
                    '• Slot ${match.assignedSlot!}',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.count,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: 0.18)
              : AppColors.cardBackground,
          borderRadius: BorderRadius.circular(AppRadius.full),
          border: Border.all(
            color: selected ? color : AppColors.cardBorder,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Text(
          '$label ($count)',
          style: AppTextStyles.bodySmall.copyWith(
            color: selected ? color : AppColors.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}
