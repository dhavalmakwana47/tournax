import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/whatsapp_helper.dart';
import '../../domain/entities/player_tournament_detail_entity.dart';
import '../../domain/entities/tournament_entity.dart';

/// Compact, player-focused tournament card. Kept separate from organizer's
/// [TournamentCard] so players see participation state, slots, and instant
/// join/check-in actions without organizer controls or clutter.
class PlayerTournamentCard extends StatelessWidget {
  const PlayerTournamentCard({
    super.key,
    required this.tournament,
    this.participation,
    required this.onOpenDetails,
    required this.onParticipate,
    required this.onViewRegistrations,
    required this.onOpenStandings,
    required this.onOpenMatchCenter,
    this.onCheckIn,
    this.isBusy = false,
  });

  final TournamentEntity tournament;
  final PlayerTournamentParticipationSummary? participation;
  final VoidCallback onOpenDetails;
  final VoidCallback onParticipate;
  final VoidCallback onViewRegistrations;
  final VoidCallback onOpenStandings;
  final VoidCallback onOpenMatchCenter;
  final VoidCallback? onCheckIn;
  final bool isBusy;

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'live':
        return AppColors.liveStatus;
      case 'completed':
        return AppColors.completedStatus;
      case 'published':
        return AppColors.upcomingStatus;
      default:
        return AppColors.textSecondary;
    }
  }

  String _statusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'live':
        return 'LIVE';
      case 'completed':
        return 'ENDED';
      case 'published':
        return 'OPEN';
      default:
        return status.toUpperCase();
    }
  }

  (Color bg, Color accent, IconData icon) _gameTheme() {
    final g = '${tournament.gameName ?? ''} ${tournament.name}'.toLowerCase();
    if (g.contains('valorant')) {
      return (
        const Color(0xFF3E1826),
        const Color(0xFFFF4B6E),
        Icons.gps_fixed_rounded,
      );
    }
    if (g.contains('free fire') || g.contains('ff')) {
      return (
        const Color(0xFF3D2614),
        const Color(0xFFFF9F43),
        Icons.local_fire_department_rounded,
      );
    }
    if (g.contains('cod') || g.contains('call of duty')) {
      return (
        const Color(0xFF1A332A),
        const Color(0xFF4ADE80),
        Icons.military_tech_rounded,
      );
    }
    return (
      const Color(0xFF281D45),
      AppColors.primary,
      Icons.sports_esports_rounded,
    );
  }

  String _formatDate(String? iso) {
    if (iso == null) return 'TBA';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return iso;
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${dt.day} ${months[dt.month - 1]}';
  }

  String? _regCountdown(String? endIso) {
    if (endIso == null) return null;
    final end = DateTime.tryParse(endIso)?.toLocal();
    if (end == null) return null;
    final diff = end.difference(DateTime.now());
    if (diff.isNegative || diff.inDays > 14) return null;
    if (diff.inDays >= 1) return 'Closes in ${diff.inDays}d';
    if (diff.inHours >= 1) return 'Closes in ${diff.inHours}h';
    final mins = diff.inMinutes < 1 ? 1 : diff.inMinutes;
    return 'Closes in ${mins}m';
  }

  @override
  Widget build(BuildContext context) {
    final (themeBg, themeAccent, gameIcon) = _gameTheme();
    final statusColor = _statusColor(tournament.status);
    final statusText = _statusLabel(tournament.status);
    final p = participation;
    final isJoined = p?.isJoined ?? false;
    final isCheckedIn = p?.isCheckedIn ?? false;
    final canCheckIn = p?.canCheckIn ?? false;
    final reqStatus = p?.requestStatus?.toLowerCase();
    final isPending = !isJoined && reqStatus == 'pending';
    final isRejected = !isJoined && reqStatus == 'rejected';
    final regOpen = tournament.registrationIsOpen;
    final isCompleted = tournament.status.toLowerCase() == 'completed';
    final isFull = tournament.maxTeams > 0 &&
        (tournament.registeredTeamsCount ?? 0) >= tournament.maxTeams;
    final countdown = regOpen && !isFull
        ? _regCountdown(tournament.registrationEnd)
        : null;

    final teamsText = tournament.registeredTeamsCount != null
        ? (tournament.maxTeams > 0
            ? '${tournament.registeredTeamsCount}/${tournament.maxTeams}'
            : '${tournament.registeredTeamsCount}')
        : (tournament.maxTeams > 0 ? '${tournament.maxTeams} max' : 'Open');

    // Participation badge
    String? badgeLabel;
    Color? badgeColor;
    if (isCheckedIn) {
      badgeLabel = 'CHECKED IN';
      badgeColor = AppColors.success;
    } else if (isJoined) {
      badgeLabel = canCheckIn ? 'CHECK-IN OPEN' : 'JOINED';
      badgeColor = canCheckIn ? AppColors.warning : AppColors.success;
    } else if (isPending) {
      badgeLabel = p?.referenceCode != null
          ? 'PENDING • ${p!.referenceCode}'
          : 'APPLIED';
      badgeColor = AppColors.warning;
    } else if (isRejected) {
      badgeLabel = 'REJECTED';
      badgeColor = AppColors.error;
    } else if (isFull && !isCompleted) {
      badgeLabel = 'FULL';
      badgeColor = AppColors.error;
    } else if (regOpen) {
      badgeLabel = 'REG OPEN';
      badgeColor = AppColors.success;
    }

    // Primary action button configuration
    late final String primaryLabel;
    late final IconData primaryIcon;
    late final Color primaryColor;
    late final VoidCallback primaryTap;

    if (canCheckIn && onCheckIn != null) {
      primaryLabel = 'Check In';
      primaryIcon = Icons.verified_rounded;
      primaryColor = AppColors.success;
      primaryTap = onCheckIn!;
    } else if (isJoined) {
      primaryLabel = 'Match Center';
      primaryIcon = Icons.sports_esports_rounded;
      primaryColor = AppColors.primary;
      primaryTap = onOpenMatchCenter;
    } else if (isPending) {
      primaryLabel = 'Track Reg';
      primaryIcon = Icons.assignment_outlined;
      primaryColor = AppColors.warning;
      primaryTap = onViewRegistrations;
    } else if (isRejected && regOpen) {
      primaryLabel = 'Re-apply';
      primaryIcon = Icons.replay_rounded;
      primaryColor = AppColors.primary;
      primaryTap = onParticipate;
    } else if (regOpen) {
      primaryLabel = 'Participate';
      primaryIcon = Icons.how_to_reg_rounded;
      primaryColor = AppColors.primary;
      primaryTap = onParticipate;
    } else if (isCompleted || tournament.status.toLowerCase() == 'live') {
      primaryLabel = 'Standings';
      primaryIcon = Icons.emoji_events_outlined;
      primaryColor = AppColors.primary;
      primaryTap = onOpenStandings;
    } else {
      primaryLabel = 'Details';
      primaryIcon = Icons.arrow_forward_rounded;
      primaryColor = AppColors.primary;
      primaryTap = onOpenDetails;
    }

    return InkWell(
      onTap: onOpenDetails,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isJoined || isPending
                ? (badgeColor ?? AppColors.primary).withValues(alpha: 0.4)
                : AppColors.cardBorder,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Row 1: Compact game icon + title/subtitle + status pill
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: themeBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: themeAccent.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Icon(gameIcon, color: themeAccent, size: 22),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              tournament.name,
                              style: AppTextStyles.titleMedium.copyWith(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          _TinyPill(label: statusText, color: statusColor),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [
                          if (tournament.gameName != null) tournament.gameName!,
                          tournament.mode.toUpperCase(),
                          if (tournament.organizationName != null)
                            tournament.organizationName!,
                        ].join(' • '),
                        style: AppTextStyles.bodySmall.copyWith(fontSize: 11),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Row 2: Compact info chips (date, teams, team size, participation badge)
            Wrap(
              spacing: 8,
              runSpacing: 5,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _MetaItem(
                  icon: Icons.calendar_today_rounded,
                  text: _formatDate(tournament.startDate),
                ),
                _MetaItem(
                  icon: Icons.groups_rounded,
                  text: '$teamsText teams',
                ),
                _MetaItem(
                  icon: Icons.person_outline_rounded,
                  text: '${tournament.maxPlayersPerTeam}/team',
                ),
                if (badgeLabel != null && badgeColor != null)
                  _TinyPill(label: badgeLabel, color: badgeColor),
                if (countdown != null)
                  Text(
                    countdown,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.warning,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),

            // Row 3: Clean compact action row
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 36,
                    child: ElevatedButton.icon(
                      onPressed: isBusy ? null : primaryTap,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        disabledBackgroundColor:
                            primaryColor.withValues(alpha: 0.4),
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                      ),
                      icon: isBusy
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Icon(primaryIcon, size: 15, color: Colors.white),
                      label: Text(
                        primaryLabel,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
                if (primaryLabel != 'Details') ...[
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 36,
                    child: OutlinedButton(
                      onPressed: onOpenDetails,
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.cardBorder),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                      ),
                      child: const Text(
                        'View',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
                if (tournament.whatsappNumber != null &&
                    tournament.whatsappNumber!.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Tooltip(
                    message: 'Chat on WhatsApp',
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      child: InkWell(
                        onTap: () => WhatsAppHelper.openChat(
                          context,
                          whatsappDigits: tournament.whatsappNumber!,
                          message: WhatsAppHelper.buildInquiryMessage(
                            eventType: 'tournament',
                            eventName: tournament.name,
                            slug: tournament.slug,
                          ),
                        ),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        child: Ink(
                          width: 40,
                          height: 36,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF1FAF54), Color(0xFF16A34A)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                            border: Border.all(
                              color: const Color(0xFF4ADE80)
                                  .withValues(alpha: 0.45),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF16A34A)
                                    .withValues(alpha: 0.25),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: const Center(
                            child: WhatsAppIcon(size: 18),
                          ),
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
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: AppColors.textSecondary),
        const SizedBox(width: 3),
        Text(
          text,
          style: AppTextStyles.bodySmall.copyWith(
            fontSize: 11,
            color: AppColors.textPrimary.withValues(alpha: 0.9),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _TinyPill extends StatelessWidget {
  const _TinyPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          color: color,
          letterSpacing: 0.3,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
