import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

enum TournamentAction {
  edit,
  leaderboard,
  addTeams,
  updateStatus,
  toggleRegistration,
  polls,
  copyPublicLink,
  copyObsLink,
}

class TournamentPopupMenu extends StatelessWidget {
  const TournamentPopupMenu({
    super.key,
    required this.onSelected,
    this.isOrganizer = false,
    this.hasObsToken = false,
    this.registrationIsOpen,
  });

  final ValueChanged<TournamentAction> onSelected;
  final bool isOrganizer;
  final bool hasObsToken;
  final bool? registrationIsOpen;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<TournamentAction>(
      icon: const Icon(
        Icons.more_vert_rounded,
        color: AppColors.textSecondary,
        size: 20,
      ),
      color: AppColors.surface,
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.cardBorder, width: 1),
      ),
      onSelected: onSelected,
      itemBuilder: (context) => [
        if (isOrganizer) ...[
          _buildItem(
            value: TournamentAction.edit,
            icon: Icons.edit_outlined,
            label: 'Edit',
          ),
          _buildItem(
            value: TournamentAction.addTeams,
            icon: Icons.groups_2_outlined,
            label: 'Manage Teams',
          ),
          _buildItem(
            value: TournamentAction.updateStatus,
            icon: Icons.flag_outlined,
            label: 'Update Status',
          ),
          _buildItem(
            value: TournamentAction.toggleRegistration,
            icon: registrationIsOpen == true
                ? Icons.lock_outline_rounded
                : Icons.how_to_reg_outlined,
            label: registrationIsOpen == true
                ? 'Close Registration'
                : 'Open Registration',
          ),
          _buildItem(
            value: TournamentAction.polls,
            icon: Icons.poll_outlined,
            label: 'Polls',
          ),
          const PopupMenuDivider(height: 1),
        ],
        _buildItem(
          value: TournamentAction.leaderboard,
          icon: Icons.emoji_events_outlined,
          label: 'Leaderboard',
        ),
        if (isOrganizer) ...[
          _buildItem(
            value: TournamentAction.copyPublicLink,
            icon: Icons.link_rounded,
            label: 'Copy Public Link',
          ),
          if (hasObsToken)
            _buildItem(
              value: TournamentAction.copyObsLink,
              icon: Icons.cast_rounded,
              label: 'Copy OBS Link',
            ),
        ],
      ],
    );
  }


  PopupMenuItem<TournamentAction> _buildItem({
    required TournamentAction value,
    required IconData icon,
    required String label,
    bool isDestructive = false,
  }) {
    final color = isDestructive ? AppColors.error : AppColors.textPrimary;

    return PopupMenuItem<TournamentAction>(
      value: value,
      height: 40,
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
