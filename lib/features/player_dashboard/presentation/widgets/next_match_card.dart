import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/player_dashboard_entity.dart';

class NextMatchCard extends StatelessWidget {
  const NextMatchCard({super.key, required this.match});

  final DashboardNextMatchEntity match;

  void _copy(BuildContext context, String label, String value) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$label copied',
          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textPrimary),
        ),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        margin: const EdgeInsets.all(AppSpacing.md),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final room = match.roomAccess;
    final isLive = (match.status ?? '').toLowerCase() == 'live';
    final statusColor = isLive ? AppColors.liveStatus : AppColors.upcomingStatus;

    final metaParts = <String>[
      if (match.stageName != null) match.stageName!,
      if (match.roundName != null) match.roundName!,
      if (match.lobbyGroup != null) match.lobbyGroup!,
    ];

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.cardBackground,
            (isLive ? AppColors.liveStatus : AppColors.primary)
                .withValues(alpha: 0.12),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: (isLive ? AppColors.liveStatus : AppColors.primary)
              .withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  border: Border.all(color: statusColor.withValues(alpha: 0.4)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isLive ? Icons.sensors_rounded : Icons.schedule_rounded,
                      size: 12,
                      color: statusColor,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      (match.status ?? 'UPCOMING').toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: statusColor,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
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
            match.name ?? 'Match #${match.matchNumber ?? '-'}',
            style: AppTextStyles.titleMedium.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (match.tournamentName != null) ...[
            const SizedBox(height: 2),
            Text(
              match.tournamentName!,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textPrimary.withValues(alpha: 0.8),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (metaParts.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              metaParts.join(' • '),
              style: AppTextStyles.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs + 2,
            children: [
              if (match.map != null)
                _InfoPill(icon: Icons.map_outlined, label: match.map!),
              if (match.scheduledLabel != null)
                _InfoPill(
                  icon: Icons.calendar_today_rounded,
                  label: match.scheduledLabel!,
                ),
              if (match.teamName != null)
                _InfoPill(
                  icon: Icons.groups_rounded,
                  label: match.teamShortName != null
                      ? '${match.teamName} (${match.teamShortName})'
                      : match.teamName!,
                ),
              if (match.assignedSlot != null)
                _InfoPill(
                  icon: Icons.tag_rounded,
                  label: 'Slot ${match.assignedSlot}',
                  color: AppColors.primary,
                ),
              if (room.isCheckedIn)
                const _InfoPill(
                  icon: Icons.verified_rounded,
                  label: 'Checked In',
                  color: AppColors.success,
                )
              else if (room.checkInRequired)
                const _InfoPill(
                  icon: Icons.how_to_reg_outlined,
                  label: 'Check-In Required',
                  color: AppColors.warning,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm + 4),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: room.canViewRoom &&
                    (room.roomId != null || room.roomPassword != null)
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.vpn_key_rounded,
                            size: 14,
                            color: AppColors.success,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'ROOM ACCESS',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.success,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          if (room.roomId != null)
                            Expanded(
                              child: _CredentialTile(
                                label: 'Room ID',
                                value: room.roomId!,
                                onCopy: () =>
                                    _copy(context, 'Room ID', room.roomId!),
                              ),
                            ),
                          if (room.roomId != null && room.roomPassword != null)
                            const SizedBox(width: AppSpacing.sm),
                          if (room.roomPassword != null)
                            Expanded(
                              child: _CredentialTile(
                                label: 'Password',
                                value: room.roomPassword!,
                                onCopy: () => _copy(
                                  context,
                                  'Password',
                                  room.roomPassword!,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  )
                : Row(
                    children: [
                      Icon(
                        room.roomPublished
                            ? Icons.lock_outline_rounded
                            : Icons.hourglass_empty_rounded,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          room.roomPublished
                              ? 'Room credentials are locked until check-in or approval.'
                              : 'Room ID & password will appear here once published.',
                          style: AppTextStyles.bodySmall,
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({
    required this.icon,
    required this.label,
    this.color,
  });

  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? AppColors.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color != null
            ? tint.withValues(alpha: 0.14)
            : AppColors.inputFill,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(
          color: color != null
              ? tint.withValues(alpha: 0.35)
              : AppColors.cardBorder,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: tint),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              style: AppTextStyles.bodySmall.copyWith(
                color: color ?? AppColors.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 11,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _CredentialTile extends StatelessWidget {
  const _CredentialTile({
    required this.label,
    required this.value,
    required this.onCopy,
  });

  final String label;
  final String value;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onCopy,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm + 2,
          vertical: AppSpacing.sm,
        ),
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
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: AppTextStyles.titleMedium.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.copy_rounded,
              size: 16,
              color: AppColors.primary,
            ),
          ],
        ),
      ),
    );
  }
}
