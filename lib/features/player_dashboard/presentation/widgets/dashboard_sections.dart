import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/portal_ui.dart';
import '../../domain/entities/player_dashboard_entity.dart';

class DashboardSectionHeader extends StatelessWidget {
  const DashboardSectionHeader({
    super.key,
    required this.title,
    this.icon,
    this.trailing,
  });

  final String title;
  final IconData? icon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return PortalSectionHeader(
      title: title,
      icon: icon,
      trailing: trailing,
    );
  }
}

class DashboardKpiGrid extends StatelessWidget {
  const DashboardKpiGrid({super.key, required this.kpis});

  final DashboardKpisEntity kpis;

  @override
  Widget build(BuildContext context) {
    final avgFinishText = kpis.avgFinish != null
        ? '#${kpis.avgFinish!.toStringAsFixed(kpis.avgFinish! % 1 == 0 ? 0 : 1)}'
        : '--';

    final cards = [
      _KpiCard(
        label: 'Active Events',
        value: '${kpis.activeTournaments}',
        icon: Icons.emoji_events_rounded,
        color: AppColors.primary,
      ),
      _KpiCard(
        label: 'Matches Played',
        value: '${kpis.matchesPlayed}',
        icon: Icons.sports_esports_rounded,
        color: AppColors.upcomingStatus,
      ),
      _KpiCard(
        label: 'Total Kills',
        value: '${kpis.totalKills}',
        icon: Icons.gps_fixed_rounded,
        color: AppColors.error,
      ),
      _KpiCard(
        label: 'Avg Finish',
        value: avgFinishText,
        icon: Icons.leaderboard_rounded,
        color: AppColors.success,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 680;
        return Column(
          children: [
            if (wide)
              Row(
                children: [
                  for (var i = 0; i < cards.length; i++) ...[
                    Expanded(child: cards[i]),
                    if (i < cards.length - 1)
                      const SizedBox(width: AppSpacing.sm + 2),
                  ],
                ],
              )
            else ...[
              Row(
                children: [
                  Expanded(child: cards[0]),
                  const SizedBox(width: AppSpacing.sm + 2),
                  Expanded(child: cards[1]),
                ],
              ),
              const SizedBox(height: AppSpacing.sm + 2),
              Row(
                children: [
                  Expanded(child: cards[2]),
                  const SizedBox(width: AppSpacing.sm + 2),
                  Expanded(child: cards[3]),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.sm + 2),
            Row(
              children: [
                Expanded(
                  child: _MiniStatChip(
                    label: 'Damage',
                    value: '${kpis.totalDamage}',
                    color: AppColors.warning,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _MiniStatChip(
                    label: 'Pending',
                    value: '${kpis.pendingApplications}',
                    color: AppColors.draftStatus,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _MiniStatChip(
                    label: 'Approved',
                    value: '${kpis.approvedApplications}',
                    color: AppColors.success,
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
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
    );
  }
}

class _MiniStatChip extends StatelessWidget {
  const _MiniStatChip({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.sm + 2),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: AppTextStyles.titleMedium.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(fontSize: 10),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class JoinedTournamentsSection extends StatelessWidget {
  const JoinedTournamentsSection({
    super.key,
    required this.tournaments,
  });

  final List<DashboardJoinedTournamentEntity> tournaments;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DashboardSectionHeader(
          title: 'Joined Tournaments (${tournaments.length})',
          icon: Icons.emoji_events_rounded,
        ),
        ...tournaments.map(
          (t) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
            child: _JoinedTournamentCard(tournament: t),
          ),
        ),
      ],
    );
  }
}

class _JoinedTournamentCard extends StatelessWidget {
  const _JoinedTournamentCard({required this.tournament});

  final DashboardJoinedTournamentEntity tournament;

  Color _statusColor(String? status) {
    switch ((status ?? '').toLowerCase()) {
      case 'live':
      case 'active':
        return AppColors.liveStatus;
      case 'published':
      case 'upcoming':
        return AppColors.upcomingStatus;
      case 'completed':
        return AppColors.completedStatus;
      default:
        return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final sColor = _statusColor(tournament.status);
    final standing = tournament.standing;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  tournament.name ?? 'Tournament',
                  style: AppTextStyles.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              _StatusTag(
                label: (tournament.statusLabel ?? tournament.status ?? '')
                    .toUpperCase(),
                color: sColor,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              if (tournament.game != null) ...[
                Text(tournament.game!, style: AppTextStyles.bodySmall),
                if (tournament.mode != null)
                  const Text(' • ', style: AppTextStyles.bodySmall),
              ],
              if (tournament.mode != null)
                Text(
                  tournament.mode!.toUpperCase(),
                  style: AppTextStyles.bodySmall,
                ),
              if (tournament.teamName != null) ...[
                const Text(' • ', style: AppTextStyles.bodySmall),
                Flexible(
                  child: Text(
                    tournament.teamName!,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
          if (standing != null) ...[
            const SizedBox(height: AppSpacing.sm + 2),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm + 2,
                vertical: AppSpacing.xs + 3,
              ),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(color: AppColors.divider),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _StandingStat(label: 'Rank', value: '#${standing.rank}'),
                  _StandingStat(label: 'Points', value: '${standing.points}'),
                  _StandingStat(label: 'Kills', value: '${standing.kills}'),
                  _StandingStat(label: 'Wins', value: '${standing.wins}'),
                ],
              ),
            ),
          ],
          if (tournament.checkInEnabled) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Icon(
                  tournament.isCheckedIn
                      ? Icons.verified_rounded
                      : Icons.pending_outlined,
                  size: 14,
                  color: tournament.isCheckedIn
                      ? AppColors.success
                      : AppColors.warning,
                ),
                const SizedBox(width: 4),
                Text(
                  tournament.isCheckedIn ? 'Checked In' : 'Check-in Pending',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: tournament.isCheckedIn
                        ? AppColors.success
                        : AppColors.warning,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _StandingStat extends StatelessWidget {
  const _StandingStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(label, style: AppTextStyles.bodySmall.copyWith(fontSize: 10)),
      ],
    );
  }
}

class SquadsSection extends StatelessWidget {
  const SquadsSection({super.key, required this.squads});

  final List<DashboardSquadEntity> squads;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DashboardSectionHeader(
          title: 'My Squads (${squads.length})',
          icon: Icons.groups_rounded,
        ),
        ...squads.map(
          (s) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.cardBackground,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          s.shortName != null
                              ? '${s.name ?? 'Squad'} (${s.shortName})'
                              : (s.name ?? 'Squad'),
                          style: AppTextStyles.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (s.myRole != null)
                        _StatusTag(
                          label: s.myRole!.toUpperCase(),
                          color: AppColors.primary,
                        ),
                    ],
                  ),
                  if (s.myIgn != null || s.myGameUid != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      [
                        if (s.myIgn != null) 'IGN: ${s.myIgn}',
                        if (s.myGameUid != null) 'UID: ${s.myGameUid}',
                      ].join(' • '),
                      style: AppTextStyles.bodySmall,
                    ),
                  ],
                  if (s.members.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: s.members
                          .map(
                            (m) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: m.isCurrentUser
                                    ? AppColors.primary.withValues(alpha: 0.14)
                                    : AppColors.inputFill,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.sm),
                                border: Border.all(
                                  color: m.isCurrentUser
                                      ? AppColors.primary
                                          .withValues(alpha: 0.4)
                                      : AppColors.cardBorder,
                                ),
                              ),
                              child: Text(
                                m.isCurrentUser
                                    ? '${m.name ?? 'Player'} (You)'
                                    : (m.name ?? 'Player'),
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: m.isCurrentUser
                                      ? AppColors.primary
                                      : AppColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class RecentApplicationsSection extends StatelessWidget {
  const RecentApplicationsSection({super.key, required this.applications});

  final List<DashboardApplicationEntity> applications;

  Color _statusColor(String? status) {
    switch ((status ?? '').toLowerCase()) {
      case 'approved':
        return AppColors.success;
      case 'rejected':
        return AppColors.error;
      default:
        return AppColors.warning;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DashboardSectionHeader(
          title: 'Recent Applications',
          icon: Icons.assignment_outlined,
        ),
        ...applications.map(
          (a) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.cardBackground,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          a.tournamentName ?? a.teamName ?? 'Application',
                          style: AppTextStyles.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      _StatusTag(
                        label: (a.statusLabel ?? a.status ?? 'PENDING')
                            .toUpperCase(),
                        color: _statusColor(a.status),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      if (a.teamName != null)
                        Flexible(
                          child: Text(
                            a.teamName!,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textPrimary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      if (a.referenceCode != null) ...[
                        const Text(' • ', style: AppTextStyles.bodySmall),
                        GestureDetector(
                          onTap: () {
                            Clipboard.setData(
                              ClipboardData(text: a.referenceCode!),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Reference code copied',
                                  style: AppTextStyles.bodyMedium.copyWith(
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                backgroundColor: AppColors.success,
                                behavior: SnackBarBehavior.floating,
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          },
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                a.referenceCode!,
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 3),
                              const Icon(
                                Icons.copy_rounded,
                                size: 12,
                                color: AppColors.primary,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (a.rejectionReason != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Reason: ${a.rejectionReason}',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class GameProfilesSection extends StatelessWidget {
  const GameProfilesSection({super.key, required this.profiles});

  final List<DashboardGameProfileEntity> profiles;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DashboardSectionHeader(
          title: 'Saved Game UIDs',
          icon: Icons.badge_outlined,
        ),
        ...profiles.map(
          (p) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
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
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppRadius.sm + 2),
                    ),
                    child: const Icon(
                      Icons.videogame_asset_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm + 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.gameName ?? 'Game',
                          style: AppTextStyles.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          [
                            if (p.inGameName != null) p.inGameName!,
                            if (p.preferredRole != null)
                              p.preferredRole!.toUpperCase(),
                          ].join(' • '),
                          style: AppTextStyles.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  if (p.gameUid != null)
                    InkWell(
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: p.gameUid!));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'UID copied',
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: AppColors.textPrimary,
                              ),
                            ),
                            backgroundColor: AppColors.success,
                            behavior: SnackBarBehavior.floating,
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.inputFill,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              p.gameUid!,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.copy_rounded,
                              size: 12,
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class DashboardEmptyCard extends StatelessWidget {
  const DashboardEmptyCard({super.key, this.onBrowseTournaments});

  final VoidCallback? onBrowseTournaments;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.emoji_events_outlined,
              color: AppColors.primary,
              size: 28,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const Text(
            'Ready to compete?',
            style: AppTextStyles.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xs),
          const Text(
            'Join a tournament to see your next match, room credentials, squad, and live standings here.',
            style: AppTextStyles.bodyMedium,
            textAlign: TextAlign.center,
          ),
          if (onBrowseTournaments != null) ...[
            const SizedBox(height: AppSpacing.lg),
            ElevatedButton.icon(
              onPressed: onBrowseTournaments,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm + 4,
                ),
              ),
              icon: const Icon(
                Icons.explore_rounded,
                color: AppColors.textPrimary,
                size: 18,
              ),
              label: const Text(
                'Browse Tournaments',
                style: AppTextStyles.labelLarge,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusTag extends StatelessWidget {
  const _StatusTag({required this.label, required this.color});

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
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
