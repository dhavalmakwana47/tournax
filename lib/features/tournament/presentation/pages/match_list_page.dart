import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/app_toast.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/widgets/portal_ui.dart';
import '../../../authentication/presentation/controller/login_controller.dart';
import '../../../profile/presentation/controller/profile_controller.dart';
import '../../domain/entities/group_entity.dart';
import '../../domain/entities/match_entity.dart';
import '../../domain/entities/tournament_entity.dart';
import '../controller/match_controller.dart';
import '../widgets/organizer_tournament_sheets.dart';
import 'match_results_dialog.dart';

class MatchListPage extends ConsumerStatefulWidget {
  const MatchListPage({
    super.key,
    required this.tournament,
    required this.group,
    this.isOrganizer = false,
  });

  final TournamentEntity tournament;
  final GroupEntity group;
  final bool isOrganizer;

  @override
  ConsumerState<MatchListPage> createState() => _MatchListPageState();
}

class _MatchListPageState extends ConsumerState<MatchListPage> {
  String _selectedStatusFilter = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(matchControllerProvider(widget.group.id).notifier).loadMatches();
    });
  }

  void _showMatchDialog({MatchEntity? match, int existingCount = 0}) {
    showDialog(
      context: context,
      builder: (ctx) => _MatchFormDialog(
        groupId: widget.group.id,
        match: match,
        nextMatchNumber: existingCount + 1,
        onSuccess: () {
          ref.read(matchControllerProvider(widget.group.id).notifier).loadMatches();
        },
      ),
    );
  }

  Future<void> _deleteMatch(MatchEntity match) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.cardBorder),
        ),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppColors.error, size: 22),
            SizedBox(width: 8),
            Text('Delete Match', style: AppTextStyles.titleMedium),
          ],
        ),
        content: Text(
          'Are you sure you want to delete Match ${match.matchNumber} (${match.map ?? 'No map'})?',
          style: AppTextStyles.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final success = await ref
          .read(matchControllerProvider(widget.group.id).notifier)
          .deleteMatch(match.id);
      if (success && mounted) {
        AppToast.showSuccess(context, 'Match #${match.matchNumber} deleted successfully');
      }
    }
  }

  void _showResultsDialog(MatchEntity match) {
    showDialog(
      context: context,
      builder: (ctx) => MatchResultsDialog(
        match: match,
        onSuccess: () {
          ref.read(matchControllerProvider(widget.group.id).notifier).loadMatches();
        },
      ),
    );
  }

  Future<void> _openRoomSheet(MatchEntity match) async {
    final changed = await showTournamentMatchRoomSheet(
      context,
      ref: ref,
      match: match,
      tournamentName: widget.tournament.name,
    );
    if (changed == true && mounted) {
      ref
          .read(matchControllerProvider(widget.group.id).notifier)
          .loadMatches(status: _selectedStatusFilter);
    }
  }

  Future<void> _openBulkGenerateMatches() async {
    final changed = await showGenerateMatchesDialog(
      context,
      ref: ref,
      groupId: widget.group.id,
    );
    if (changed == true && mounted) {
      ref
          .read(matchControllerProvider(widget.group.id).notifier)
          .loadMatches(status: _selectedStatusFilter);
    }
  }

  void _onStatusFilterSelected(String filter) {
    setState(() => _selectedStatusFilter = filter);
    ref.read(matchControllerProvider(widget.group.id).notifier).loadMatches(status: filter);
  }

  @override
  Widget build(BuildContext context) {
    final roleAsync = ref.watch(userRoleProvider);
    final profileRole = ref.watch(profileControllerProvider).profile?.role;
    final loginRole = ref.watch(loginControllerProvider).user?.role;
    final resolvedRole = roleAsync.maybeWhen(
      data: (r) => r ?? profileRole ?? loginRole,
      orElse: () => profileRole ?? loginRole,
    );
    final isOrganizer = widget.isOrganizer ||
        (resolvedRole != null &&
            (resolvedRole.toLowerCase().contains('organizer') ||
                resolvedRole.toLowerCase().contains('organiser')));

    final state = ref.watch(matchControllerProvider(widget.group.id));
    final isLoading = state.status == MatchActionStatus.loading;

    ref.listen(matchControllerProvider(widget.group.id), (_, next) {
      if (next.errorMessage != null && next.status == MatchActionStatus.error) {
        AppToast.showError(context, next.errorMessage!);
      }
    });

    final allMatches = state.matches;
    final totalMatches = allMatches.length;
    final liveMatches = allMatches.where((m) => m.status.toLowerCase() == 'live').length;
    final completedMatches = allMatches.where((m) => m.status.toLowerCase() == 'completed').length;
    final upcomingMatches = allMatches.where((m) => m.status.toLowerCase() == 'scheduled' || m.status.toLowerCase() == 'upcoming').length;

    final filteredMatches = allMatches.where((m) {
      final status = m.status.toLowerCase();
      if (_selectedStatusFilter == 'live') return status == 'live';
      if (_selectedStatusFilter == 'upcoming') return status == 'scheduled' || status == 'upcoming';
      if (_selectedStatusFilter == 'completed') return status == 'completed';
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
          onPressed: () => context.pop(),
        ),
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Matches & Fixtures',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              '${widget.tournament.name} • ${widget.group.name}',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: isOrganizer
          ? FloatingActionButton.extended(
              onPressed: () => _showMatchDialog(existingCount: totalMatches),
              backgroundColor: AppColors.primary,
              elevation: 6,
              icon: const Icon(Icons.add_rounded, color: Colors.white, size: 24),
              label: const Text(
                'Add Match',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
              ),
            )
          : null,
      body: SafeArea(
        top: false,
        child: isLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () => ref
                    .read(matchControllerProvider(widget.group.id).notifier)
                    .loadMatches(status: _selectedStatusFilter),
                child: ResponsivePageBody(
                  maxWidth: 960,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.all(
                      PortalBreakpoints.horizontalPadding(context),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    // Top Overview Quick Stats Card
                    _QuickStatsOverview(
                      groupName: widget.group.name,
                      totalMatches: totalMatches,
                      liveMatches: liveMatches,
                      completedMatches: completedMatches,
                      upcomingMatches: upcomingMatches,
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Status Filter Tabs Row
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _FilterChip(
                            label: 'All ($totalMatches)',
                            isSelected: _selectedStatusFilter == 'all',
                            onTap: () => _onStatusFilterSelected('all'),
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: 'Live ($liveMatches)',
                            isSelected: _selectedStatusFilter == 'live',
                            badgeColor: Colors.amber,
                            onTap: () => _onStatusFilterSelected('live'),
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: 'Upcoming ($upcomingMatches)',
                            isSelected: _selectedStatusFilter == 'upcoming',
                            badgeColor: AppColors.primary,
                            onTap: () => _onStatusFilterSelected('upcoming'),
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: 'Completed ($completedMatches)',
                            isSelected: _selectedStatusFilter == 'completed',
                            badgeColor: AppColors.success,
                            onTap: () => _onStatusFilterSelected('completed'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // Section Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'Fixtures',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${filteredMatches.length}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (isOrganizer)
                          Wrap(
                            spacing: 6,
                            children: [
                              OutlinedButton.icon(
                                onPressed: _openBulkGenerateMatches,
                                icon: const Icon(
                                  Icons.bolt_rounded,
                                  color: AppColors.primary,
                                  size: 14,
                                ),
                                label: const Text(
                                  'Bulk',
                                  style: TextStyle(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 11.5,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  minimumSize: const Size(0, 32),
                                  side: BorderSide(
                                    color: AppColors.primary
                                        .withValues(alpha: 0.5),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                              if (allMatches.isNotEmpty)
                                OutlinedButton.icon(
                                  onPressed: () => context.pushNamed(
                                    AppRoutes.slotListGenerator,
                                    extra: SlotListGeneratorArgs(
                                      tournament: widget.tournament,
                                      group: widget.group,
                                      match: allMatches.first,
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.auto_awesome_rounded,
                                    color: AppColors.primary,
                                    size: 14,
                                  ),
                                  label: const Text(
                                    'Slot Graphic',
                                    style: TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    minimumSize: const Size(0, 32),
                                    side: const BorderSide(
                                      color: AppColors.cardBorder,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),

                    if (filteredMatches.isEmpty)
                      _buildEmptyState(isOrganizer, totalMatches)
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: filteredMatches.length,
                        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
                        itemBuilder: (context, idx) {
                          final match = filteredMatches[idx];
                          return _MatchCard(
                            match: match,
                            tournament: widget.tournament,
                            group: widget.group,
                            isOrganizer: isOrganizer,
                            onEdit: () => _showMatchDialog(match: match),
                            onDelete: () => _deleteMatch(match),
                            onResults: () => _showResultsDialog(match),
                            onRoom: () => _openRoomSheet(match),
                            onProofs: () => showTournamentMatchProofsSheet(
                              context,
                              match: match,
                            ),
                            onManageTeams: () => context.pushNamed(
                              AppRoutes.matchTeamList,
                              extra: MatchTeamListArgs(
                                tournament: widget.tournament,
                                group: widget.group,
                                match: match,
                              ),
                            ),
                          );
                        },
                      ),
                    const SizedBox(height: 80), // Padding for FloatingActionButton
                  ],
                ),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildEmptyState(bool isOrganizer, int totalCount) {
    final isFiltered = _selectedStatusFilter != 'all' && totalCount > 0;
    return Container(
      padding: const EdgeInsets.all(32),
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary.withValues(alpha: 0.1),
            ),
            child: const Icon(
              Icons.sports_esports_outlined,
              size: 48,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            isFiltered ? 'No ${_selectedStatusFilter.toUpperCase()} Matches' : 'No Matches Scheduled',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isFiltered
                ? 'Try selecting "All" or a different filter category.'
                : (isOrganizer
                    ? 'Tap "+ Add Match" to create match fixtures for this group.'
                    : 'Matches will appear here once the organizer schedules them.'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          if (isOrganizer && !isFiltered) ...[
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () => _showMatchDialog(existingCount: totalCount),
              icon: const Icon(Icons.add_rounded, size: 18, color: Colors.white),
              label: const Text('Add First Match', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.badgeColor,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Color? badgeColor;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.cardBorder,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.3),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (badgeColor != null && !isSelected) ...[
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: badgeColor,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : AppColors.textSecondary,
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickStatsOverview extends StatelessWidget {
  const _QuickStatsOverview({
    required this.groupName,
    required this.totalMatches,
    required this.liveMatches,
    required this.completedMatches,
    required this.upcomingMatches,
  });

  final String groupName;
  final int totalMatches;
  final int liveMatches;
  final int completedMatches;
  final int upcomingMatches;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.cardBackground,
            AppColors.surface,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _StatItem(
            icon: Icons.sports_esports_rounded,
            iconBg: const Color(0xFF6C5CE7),
            value: '$totalMatches',
            label: 'Total',
          ),
          Container(width: 1, height: 32, color: AppColors.divider),
          _StatItem(
            icon: Icons.sensors_rounded,
            iconBg: Colors.amber,
            value: '$liveMatches',
            label: 'Live',
            isPulsing: liveMatches > 0,
          ),
          Container(width: 1, height: 32, color: AppColors.divider),
          _StatItem(
            icon: Icons.schedule_rounded,
            iconBg: AppColors.primary,
            value: '$upcomingMatches',
            label: 'Upcoming',
          ),
          Container(width: 1, height: 32, color: AppColors.divider),
          _StatItem(
            icon: Icons.check_circle_outline_rounded,
            iconBg: AppColors.success,
            value: '$completedMatches',
            label: 'Done',
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.icon,
    required this.iconBg,
    required this.value,
    required this.label,
    this.isPulsing = false,
  });

  final IconData icon;
  final Color iconBg;
  final String value;
  final String label;
  final bool isPulsing;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: iconBg.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconBg, size: 16),
            ),
            if (isPulsing)
              Positioned(
                right: -1,
                top: -1,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Colors.amber,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _MatchCard extends StatelessWidget {
  const _MatchCard({
    required this.match,
    required this.tournament,
    required this.group,
    required this.onEdit,
    required this.onDelete,
    required this.onResults,
    required this.onRoom,
    required this.onProofs,
    required this.onManageTeams,
    this.isOrganizer = false,
  });

  final MatchEntity match;
  final TournamentEntity tournament;
  final GroupEntity group;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onResults;
  final VoidCallback onRoom;
  final VoidCallback onProofs;
  final VoidCallback onManageTeams;
  final bool isOrganizer;

  @override
  Widget build(BuildContext context) {
    final teamsCount = match.teams.length;
    final statusLower = match.status.toLowerCase();
    final statusColor = switch (statusLower) {
      'completed' => AppColors.success,
      'live' => Colors.amber,
      'cancelled' => AppColors.error,
      _ => AppColors.primary,
    };

    final formattedDate = match.scheduledAt != null
        ? DateFormat('MMM d, yyyy • HH:mm').format(DateTime.parse(match.scheduledAt!).toLocal())
        : 'Not scheduled';

    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder, width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 5,
              child: Container(color: statusColor),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header Row: Match Number Badge + Details + Status + Popup Menu
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: statusColor.withValues(alpha: 0.15),
                          border: Border.all(
                            color: statusColor,
                            width: 1.5,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            '#${match.matchNumber}',
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              match.name ?? 'Match ${match.matchNumber}',
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.map_outlined,
                                      size: 12,
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(width: 3),
                                    Text(
                                      match.map ?? 'TBD Map',
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.schedule_rounded,
                                      size: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                    const SizedBox(width: 3),
                                    Text(
                                      formattedDate,
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      // Status & Popup Menu
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: statusColor.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Text(
                              match.status.toUpperCase(),
                              style: TextStyle(
                                color: statusColor,
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          PopupMenuButton<String>(
                            icon: const Icon(
                              Icons.more_vert_rounded,
                              size: 18,
                              color: AppColors.textSecondary,
                            ),
                            color: AppColors.surface,
                            elevation: 8,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: const BorderSide(
                                color: AppColors.cardBorder,
                              ),
                            ),
                            onSelected: (val) {
                              if (val == 'slot_list') {
                                context.pushNamed(
                                  AppRoutes.slotListGenerator,
                                  extra: SlotListGeneratorArgs(
                                    tournament: tournament,
                                    group: group,
                                    match: match,
                                  ),
                                );
                              }
                              if (val == 'standings') {
                                context.pushNamed(
                                  AppRoutes.leaderboard,
                                  extra: LeaderboardArgs(
                                    tournament: tournament,
                                    type: LeaderboardType.match,
                                    id: match.id,
                                    name: match.name ?? 'Match ${match.matchNumber}',
                                  ),
                                );
                              }
                              if (val == 'leaderboard_graphic') {
                                context.pushNamed(
                                  AppRoutes.leaderboardGenerator,
                                  extra: LeaderboardGeneratorArgs(
                                    tournament: tournament,
                                    args: LeaderboardArgs(
                                      tournament: tournament,
                                      type: LeaderboardType.match,
                                      id: match.id,
                                      name: match.name ?? 'Match ${match.matchNumber}',
                                    ),
                                  ),
                                );
                              }
                              if (val == 'room') onRoom();
                              if (val == 'proofs') onProofs();
                              if (val == 'edit') onEdit();
                              if (val == 'delete') onDelete();
                            },
                            itemBuilder: (context) => [
                              if (isOrganizer)
                                const PopupMenuItem(
                                  value: 'room',
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.meeting_room_outlined,
                                        size: 16,
                                        color: AppColors.primary,
                                      ),
                                      SizedBox(width: 8),
                                      Text(
                                        'Room ID & Password',
                                        style: TextStyle(fontSize: 13),
                                      ),
                                    ],
                                  ),
                                ),
                              if (isOrganizer)
                                const PopupMenuItem(
                                  value: 'proofs',
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.fact_check_outlined,
                                        size: 16,
                                        color: AppColors.accent,
                                      ),
                                      SizedBox(width: 8),
                                      Text(
                                        'Proofs & Disputes',
                                        style: TextStyle(fontSize: 13),
                                      ),
                                    ],
                                  ),
                                ),
                              if (isOrganizer)
                                const PopupMenuItem(
                                  value: 'slot_list',
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.dashboard_customize_outlined,
                                        size: 16,
                                        color: AppColors.primary,
                                      ),
                                      SizedBox(width: 8),
                                      Text(
                                        'Generate Slot List',
                                        style: TextStyle(fontSize: 13),
                                      ),
                                    ],
                                  ),
                                ),
                              if (isOrganizer)
                                const PopupMenuItem(
                                  value: 'leaderboard_graphic',
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.palette_outlined,
                                        size: 16,
                                        color: AppColors.primary,
                                      ),
                                      SizedBox(width: 8),
                                      Text(
                                        'Generate Leaderboard',
                                        style: TextStyle(fontSize: 13),
                                      ),
                                    ],
                                  ),
                                ),
                              const PopupMenuItem(
                                value: 'standings',
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.emoji_events_outlined,
                                      size: 16,
                                      color: AppColors.primary,
                                    ),
                                    SizedBox(width: 8),
                                    Text(
                                      'View Standings',
                                      style: TextStyle(fontSize: 13),
                                    ),
                                  ],
                                ),
                              ),
                              if (isOrganizer)
                                const PopupMenuItem(
                                  value: 'edit',
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.edit_outlined,
                                        size: 16,
                                        color: AppColors.textPrimary,
                                      ),
                                      SizedBox(width: 8),
                                      Text(
                                        'Edit Match',
                                        style: TextStyle(fontSize: 13),
                                      ),
                                    ],
                                  ),
                                ),
                              if (isOrganizer) const PopupMenuDivider(height: 1),
                              if (isOrganizer)
                                const PopupMenuItem(
                                  value: 'delete',
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.delete_outline_rounded,
                                        size: 16,
                                        color: AppColors.error,
                                      ),
                                      SizedBox(width: 8),
                                      Text(
                                        'Delete Match',
                                        style: TextStyle(
                                          color: AppColors.error,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  const Divider(color: AppColors.divider, height: 1),
                  const SizedBox(height: 10),

                  // Action Row: Teams (X), Room, Scores / Results
                  Row(
                    children: [
                      if (isOrganizer) ...[
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: onManageTeams,
                            icon: const Icon(
                              Icons.people_alt_rounded,
                              color: AppColors.textPrimary,
                              size: 15,
                            ),
                            label: Text(
                              'Teams ($teamsCount)',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: AppColors.inputFill,
                              side: const BorderSide(
                                color: AppColors.cardBorder,
                              ),
                              minimumSize: const Size(0, 38),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: onRoom,
                            icon: Icon(
                              Icons.meeting_room_outlined,
                              color: match.isRoomPublished
                                  ? AppColors.success
                                  : AppColors.primary,
                              size: 15,
                            ),
                            label: Text(
                              match.isRoomPublished ? 'Room Live' : 'Room',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: match.isRoomPublished
                                    ? AppColors.success
                                    : AppColors.primary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(
                                color: (match.isRoomPublished
                                        ? AppColors.success
                                        : AppColors.primary)
                                    .withValues(alpha: 0.5),
                              ),
                              minimumSize: const Size(0, 38),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: onResults,
                            icon: Icon(
                              match.status == 'completed'
                                  ? Icons.emoji_events_rounded
                                  : Icons.scoreboard_outlined,
                              color: Colors.white,
                              size: 15,
                            ),
                            label: Text(
                              match.status == 'completed'
                                  ? 'Results'
                                  : 'Scores',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              elevation: 0,
                              minimumSize: const Size(0, 38),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                      ] else ...[
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => context.pushNamed(
                              AppRoutes.leaderboard,
                              extra: LeaderboardArgs(
                                tournament: tournament,
                                type: LeaderboardType.match,
                                id: match.id,
                                name: match.name ?? 'Match ${match.matchNumber}',
                              ),
                            ),
                            icon: const Icon(
                              Icons.emoji_events_outlined,
                              color: Colors.white,
                              size: 16,
                            ),
                            label: const Text(
                              'View Standings',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              elevation: 0,
                              minimumSize: const Size(0, 38),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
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

class _MatchFormDialog extends ConsumerStatefulWidget {
  const _MatchFormDialog({
    required this.groupId,
    this.match,
    this.nextMatchNumber = 1,
    required this.onSuccess,
  });

  final int groupId;
  final MatchEntity? match;
  final int nextMatchNumber;
  final VoidCallback onSuccess;

  @override
  ConsumerState<_MatchFormDialog> createState() => _MatchFormDialogState();
}

class _MatchFormDialogState extends ConsumerState<_MatchFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _numberCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _mapCtrl = TextEditingController();
  final _scheduledAtCtrl = TextEditingController();

  String _status = 'scheduled';
  DateTime? _scheduledDateTime;

  @override
  void initState() {
    super.initState();
    if (widget.match != null) {
      _numberCtrl.text = widget.match!.matchNumber.toString();
      _nameCtrl.text = widget.match!.name ?? '';
      _mapCtrl.text = widget.match!.map ?? '';
      _status = widget.match!.status;
      if (widget.match!.scheduledAt != null) {
        _scheduledDateTime = DateTime.parse(widget.match!.scheduledAt!).toLocal();
        _scheduledAtCtrl.text = DateFormat('MMM d, yyyy • HH:mm').format(_scheduledDateTime!);
      }
    } else {
      _numberCtrl.text = widget.nextMatchNumber.toString();
    }
  }

  @override
  void dispose() {
    _numberCtrl.dispose();
    _nameCtrl.dispose();
    _mapCtrl.dispose();
    _scheduledAtCtrl.dispose();
    super.dispose();
  }

  Future<void> _selectDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _scheduledDateTime ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.primary,
              surface: AppColors.surface,
            ),
          ),
          child: child!,
        );
      },
    );

    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_scheduledDateTime ?? DateTime.now()),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.primary,
              surface: AppColors.surface,
            ),
          ),
          child: child!,
        );
      },
    );

    if (time == null) return;

    setState(() {
      _scheduledDateTime = DateTime(date.year, date.month, date.day, time.hour, time.minute);
      _scheduledAtCtrl.text = DateFormat('MMM d, yyyy • HH:mm').format(_scheduledDateTime!);
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final number = int.parse(_numberCtrl.text.trim());
    final name = _nameCtrl.text.trim();
    final map = _mapCtrl.text.trim();
    final scheduledStr = _scheduledDateTime != null
        ? DateFormat('yyyy-MM-dd HH:mm:ss').format(_scheduledDateTime!)
        : null;

    final notifier = ref.read(matchControllerProvider(widget.groupId).notifier);
    final bool success;

    if (widget.match != null) {
      success = await notifier.updateMatch(
        matchId: widget.match!.id,
        matchNumber: number,
        name: name.isEmpty ? null : name,
        map: map.isEmpty ? null : map,
        scheduledAt: scheduledStr,
        status: _status,
      );
    } else {
      success = await notifier.createMatch(
        matchNumber: number,
        name: name.isEmpty ? null : name,
        map: map.isEmpty ? null : map,
        scheduledAt: scheduledStr,
        status: _status,
      );
    }

    if (success && mounted) {
      widget.onSuccess();
      Navigator.of(context).pop();
      AppToast.showSuccess(
        context,
        widget.match != null ? 'Match updated successfully!' : 'Match #$number created successfully!',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(matchControllerProvider(widget.groupId));
    final isSaving = state.saveStatus == MatchActionStatus.loading;
    final errors = state.fieldErrors;

    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.cardBorder),
      ),
      title: Row(
        children: [
          Icon(
            widget.match != null ? Icons.edit_note_rounded : Icons.add_circle_outline_rounded,
            color: AppColors.primary,
            size: 24,
          ),
          const SizedBox(width: 10),
          Text(widget.match != null ? 'Edit Match' : 'Create Match', style: AppTextStyles.titleMedium),
        ],
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _numberCtrl,
                style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: _inputDecoration('Match Number').copyWith(
                  errorText: errors['match_number'],
                  prefixIcon: const Icon(Icons.pin_rounded, color: AppColors.primary, size: 20),
                ),
                validator: (v) => Validators.required(v),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _nameCtrl,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: _inputDecoration('Match Name (optional)').copyWith(
                  errorText: errors['name'],
                  prefixIcon: const Icon(Icons.label_outline_rounded, color: AppColors.primary, size: 20),
                  hintText: 'e.g. Match 1 - Erangel',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _mapCtrl,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: _inputDecoration('Map Name (optional)').copyWith(
                  errorText: errors['map'],
                  prefixIcon: const Icon(Icons.map_outlined, color: AppColors.primary, size: 20),
                  hintText: 'e.g. Erangel, Miramar, Sanhok',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _scheduledAtCtrl,
                style: const TextStyle(color: AppColors.textPrimary),
                readOnly: true,
                onTap: _selectDateTime,
                decoration: _inputDecoration('Scheduled Date & Time (optional)').copyWith(
                  errorText: errors['scheduled_at'],
                  prefixIcon: const Icon(Icons.calendar_today_rounded, color: AppColors.primary, size: 20),
                  suffixIcon: const Icon(Icons.access_time_rounded, color: AppColors.textSecondary, size: 18),
                  hintText: 'Tap to select schedule',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                value: _status,
                style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textPrimary),
                dropdownColor: AppColors.surface,
                decoration: _inputDecoration('Match Status').copyWith(
                  prefixIcon: const Icon(Icons.flag_outlined, color: AppColors.primary, size: 20),
                ),
                items: const [
                  DropdownMenuItem(value: 'scheduled', child: Text('Scheduled')),
                  DropdownMenuItem(value: 'live', child: Text('Live')),
                  DropdownMenuItem(value: 'completed', child: Text('Completed')),
                  DropdownMenuItem(value: 'cancelled', child: Text('Cancelled')),
                ],
                onChanged: (v) {
                  if (v != null) {
                    setState(() => _status = v);
                  }
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
        ),
        FilledButton.icon(
          onPressed: isSaving ? null : _submit,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          icon: isSaving ? const SizedBox.shrink() : const Icon(Icons.check_rounded, size: 18),
          label: isSaving
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Text(widget.match != null ? 'Update' : 'Create'),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration(String label) => InputDecoration(
        labelText: label,
        labelStyle: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
        filled: true,
        fillColor: AppColors.inputFill,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.inputBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.inputBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
      );
}
