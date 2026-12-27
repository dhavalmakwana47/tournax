import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_cached_network_image.dart';
import '../../../../core/widgets/portal_ui.dart';
import '../../../tournament/domain/entities/tournament_entity.dart';
import '../../domain/entities/player_match_entity.dart';
import '../controller/player_match_controller.dart';
import '../widgets/proof_submission_sheet.dart';

final _matchDetailProvider = FutureProvider.autoDispose
    .family<PlayerMatchEntity, int>((ref, matchId) async {
  return ref.read(playerMatchRepositoryProvider).showMatch(matchId);
});

class PlayerMatchDetailPage extends ConsumerWidget {
  const PlayerMatchDetailPage({super.key, required this.matchId});

  final int matchId;

  void _copy(BuildContext context, String label, String value) {
    Clipboard.setData(ClipboardData(text: value));
    showPortalSnackBar(
      context,
      '$label copied',
      duration: const Duration(seconds: 2),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncMatch = ref.watch(_matchDetailProvider(matchId));
    final isMutating = ref.watch(
      playerMatchControllerProvider.select((s) => s.isMutating),
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Match Details'),
      ),
      body: SafeArea(
        top: false,
        child: asyncMatch.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
          error: (e, _) => PortalStateView.error(
            message: 'Failed to load match details.',
            onRetry: () => ref.invalidate(_matchDetailProvider(matchId)),
          ),
          data: (match) {
            final room = match.roomAccess;
            final standing = match.groupStanding;
            final scorecard = match.scorecard;
            final proof = match.proofInfo;
            final isMatchCompleted = match.isCompleted ||
                (match.status ?? '').toLowerCase() == 'completed';

            final hierarchy = [
              if (match.stageName != null) match.stageName!,
              if (match.roundName != null) match.roundName!,
              if (match.groupName != null) match.groupName!,
            ].join(' • ');

            return RefreshIndicator(
              onRefresh: () async =>
                  ref.invalidate(_matchDetailProvider(matchId)),
              color: AppColors.primary,
              backgroundColor: AppColors.cardBackground,
              child: ResponsivePageBody(
                maxWidth: 920,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.all(
                    PortalBreakpoints.horizontalPadding(context),
                  ),
                children: [
                  // Header card
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.cardBackground,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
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
                            _Tag(
                              label: (match.status ?? 'UPCOMING').toUpperCase(),
                              color: match.isLive
                                  ? AppColors.liveStatus
                                  : (match.isCompleted
                                      ? AppColors.completedStatus
                                      : AppColors.upcomingStatus),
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
                        const SizedBox(height: AppSpacing.sm + 2),
                        Text(
                          match.name ?? 'Match #${match.matchNumber ?? match.id}',
                          style: AppTextStyles.headlineMedium,
                        ),
                        if (match.tournamentName != null) ...[
                          const SizedBox(height: 4),
                          InkWell(
                            onTap: match.tournamentId != null
                                ? () => context.pushNamed(
                                      AppRoutes.playerTournamentDetail,
                                      extra: TournamentEntity(
                                        id: match.tournamentId!,
                                        name: match.tournamentName!,
                                        slug: '',
                                        mode: match.tournamentMode ?? 'squad',
                                        tournamentType: 'battle_royale',
                                        status: 'published',
                                        maxTeams: 0,
                                        maxPlayersPerTeam: 4,
                                        gameName: match.tournamentGame,
                                      ),
                                    )
                                : null,
                            borderRadius: BorderRadius.circular(6),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    match.tournamentName!,
                                    style: AppTextStyles.bodyMedium.copyWith(
                                      color: match.tournamentId != null
                                          ? AppColors.primary
                                          : AppColors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (match.tournamentId != null) ...[
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.open_in_new_rounded,
                                    size: 14,
                                    color: AppColors.primary,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                        if (hierarchy.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(hierarchy, style: AppTextStyles.bodySmall),
                        ],
                        const SizedBox(height: AppSpacing.md),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: 6,
                          children: [
                            if (match.map != null)
                              _Tag(label: match.map!, color: AppColors.primary),
                            if (match.scheduledLabel != null)
                              _Tag(
                                label: match.scheduledLabel!,
                                color: AppColors.textSecondary,
                              ),
                            if (match.teamName != null)
                              _Tag(
                                label: match.assignedSlot != null
                                    ? '${match.teamName} • Slot ${match.assignedSlot}'
                                    : match.teamName!,
                                color: AppColors.accent,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppSpacing.md),

                  // Check-In Action
                  if (room.canCheckIn &&
                      match.tournamentId != null &&
                      match.teamId != null) ...[
                    SizedBox(
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: isMutating
                            ? null
                            : () async {
                                final (ok, msg) = await ref
                                    .read(
                                      playerMatchControllerProvider.notifier,
                                    )
                                    .checkIn(
                                      tournamentId: match.tournamentId!,
                                      teamId: match.teamId!,
                                    );
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      msg,
                                      style: AppTextStyles.bodyMedium.copyWith(
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    backgroundColor:
                                        ok ? AppColors.success : AppColors.error,
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                                if (ok) {
                                  ref.invalidate(_matchDetailProvider(matchId));
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.success,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.full),
                          ),
                        ),
                        icon: const Icon(
                          Icons.how_to_reg_rounded,
                          color: AppColors.textPrimary,
                        ),
                        label: const Text(
                          'Check In Now',
                          style: AppTextStyles.labelLarge,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],

                  // Room Access Vault
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.cardBackground,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(
                        color: room.canViewRoom
                            ? AppColors.success.withValues(alpha: 0.4)
                            : AppColors.cardBorder,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.vpn_key_rounded,
                              size: 16,
                              color: room.canViewRoom
                                  ? AppColors.success
                                  : AppColors.textSecondary,
                            ),
                            const SizedBox(width: 6),
                            const Text(
                              'Room Credentials',
                              style: AppTextStyles.titleMedium,
                            ),
                            const Spacer(),
                            if (room.isCheckedIn)
                              const _Tag(
                                label: 'CHECKED IN',
                                color: AppColors.success,
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm + 2),
                        if (room.canViewRoom &&
                            (room.roomId != null || room.roomPassword != null))
                          Row(
                            children: [
                              if (room.roomId != null)
                                Expanded(
                                  child: _CredBox(
                                    label: 'Room ID',
                                    value: room.roomId!,
                                    onTap: () =>
                                        _copy(context, 'Room ID', room.roomId!),
                                  ),
                                ),
                              if (room.roomId != null &&
                                  room.roomPassword != null)
                                const SizedBox(width: AppSpacing.sm),
                              if (room.roomPassword != null)
                                Expanded(
                                  child: _CredBox(
                                    label: 'Password',
                                    value: room.roomPassword!,
                                    onTap: () => _copy(
                                      context,
                                      'Password',
                                      room.roomPassword!,
                                    ),
                                  ),
                                ),
                            ],
                          )
                        else
                          Text(
                            room.roomPublished
                                ? 'Room credentials are locked until check-in or team approval.'
                                : 'Room ID & password have not been published yet.',
                            style: AppTextStyles.bodySmall,
                          ),
                      ],
                    ),
                  ),

                  // Group Standing
                  if (standing != null) ...[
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
                          const Text(
                            'Group Standing',
                            style: AppTextStyles.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.sm + 2),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _StatCol('Rank', '#${standing.rank}'),
                              _StatCol('Points', '${standing.points}'),
                              _StatCol('Kills', '${standing.kills}'),
                              _StatCol('Wins', '${standing.wins}'),
                              _StatCol('Matches', '${standing.matches}'),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Scorecard
                  if (scorecard != null && scorecard.hasSummary) ...[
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
                          const Text(
                            'Match Scorecard',
                            style: AppTextStyles.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.sm + 2),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _StatCol(
                                'Rank',
                                scorecard.placement != null
                                    ? '#${scorecard.placement}'
                                    : '--',
                              ),
                              _StatCol('Kills', '${scorecard.kills}'),
                              _StatCol(
                                'Pos Pts',
                                '${scorecard.placementPoints}',
                              ),
                              _StatCol('Total', '${scorecard.totalPoints}'),
                            ],
                          ),
                          if (scorecard.players.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.md),
                            const Divider(color: AppColors.divider, height: 1),
                            const SizedBox(height: AppSpacing.sm),
                            ...scorecard.players.map(
                              (p) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        p.isCurrentUser
                                            ? '${p.name ?? 'Player'} (You)'
                                            : (p.name ?? 'Player'),
                                        style: AppTextStyles.bodyMedium.copyWith(
                                          color: p.isCurrentUser
                                              ? AppColors.primary
                                              : AppColors.textPrimary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${p.kills}K • ${p.assists}A • ${p.damage} DMG',
                                      style: AppTextStyles.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],

                  // Proof / Disputes (only after match completes, or if submissions exist)
                  if (isMatchCompleted || proof.submissions.isNotEmpty) ...[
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
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Proof & Disputes',
                                style: AppTextStyles.titleMedium,
                              ),
                            ),
                            if (proof.hasPendingDispute)
                              const _Tag(
                                label: 'DISPUTE PENDING',
                                color: AppColors.warning,
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        if (isMatchCompleted && proof.canSubmit)
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () async {
                                final submitted =
                                    await showProofSubmissionSheet(
                                  context,
                                  match: match,
                                );
                                if (submitted == true) {
                                  ref.invalidate(_matchDetailProvider(matchId));
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.full),
                                ),
                              ),
                              icon: const Icon(
                                Icons.upload_file_rounded,
                                color: AppColors.textPrimary,
                                size: 18,
                              ),
                              label: const Text(
                                'Upload Proof / Flag Dispute',
                                style: AppTextStyles.labelLarge,
                              ),
                            ),
                          )
                        else if (proof.lockReason != null)
                          Text(
                            proof.lockReason!,
                            style: AppTextStyles.bodySmall,
                          ),
                        if (proof.submissions.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.md),
                          ...proof.submissions.map(
                            (s) => Container(
                              margin: const EdgeInsets.only(
                                bottom: AppSpacing.sm,
                              ),
                              padding: const EdgeInsets.all(AppSpacing.sm + 2),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.sm),
                                border: Border.all(color: AppColors.divider),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      _Tag(
                                        label: (s.type ?? 'proof').toUpperCase(),
                                        color: s.type == 'dispute'
                                            ? AppColors.warning
                                            : AppColors.upcomingStatus,
                                      ),
                                      const SizedBox(width: 6),
                                      _Tag(
                                        label:
                                            (s.status ?? 'pending').toUpperCase(),
                                        color: s.status == 'approved'
                                            ? AppColors.success
                                            : (s.status == 'rejected'
                                                ? AppColors.error
                                                : AppColors.warning),
                                      ),
                                    ],
                                  ),
                                  if (s.claimedRank != null ||
                                      s.claimedKills != null) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      [
                                        if (s.claimedRank != null)
                                          'Claimed Rank: #${s.claimedRank}',
                                        if (s.claimedKills != null)
                                          'Kills: ${s.claimedKills}',
                                      ].join(' • '),
                                      style: AppTextStyles.bodySmall.copyWith(
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ],
                                  if (s.reason != null) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      s.reason!,
                                      style: AppTextStyles.bodySmall,
                                    ),
                                  ],
                                  if (s.organizerNote != null) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      'Organizer note: ${s.organizerNote}',
                                      style: AppTextStyles.bodySmall.copyWith(
                                        color: AppColors.accent,
                                      ),
                                    ),
                                  ],
                                  if (s.imageUrls.isNotEmpty) ...[
                                    const SizedBox(height: AppSpacing.sm),
                                    SizedBox(
                                      height: 64,
                                      child: ListView.separated(
                                        scrollDirection: Axis.horizontal,
                                        itemCount: s.imageUrls.length,
                                        separatorBuilder: (_, __) =>
                                            const SizedBox(width: 6),
                                        itemBuilder: (_, idx) => ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            AppRadius.sm,
                                          ),
                                          child: AppCachedNetworkImage(
                                            imageUrl: s.imageUrls[idx],
                                            width: 64,
                                            height: 64,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  ],
                ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CredBox extends StatelessWidget {
  const _CredBox({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm + 2),
        decoration: BoxDecoration(
          color: AppColors.inputFill,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: AppTextStyles.bodySmall.copyWith(fontSize: 10),
                  ),
                  Text(
                    value,
                    style: AppTextStyles.titleMedium.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(Icons.copy_rounded, size: 16, color: AppColors.primary),
          ],
        ),
      ),
    );
  }
}

class _StatCol extends StatelessWidget {
  const _StatCol(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: AppTextStyles.titleMedium.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(label, style: AppTextStyles.bodySmall.copyWith(fontSize: 10)),
      ],
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: color,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}
