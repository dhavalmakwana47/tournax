import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/player_squad_entity.dart';
import '../controller/player_squad_controller.dart';
import '../widgets/game_profile_form_sheet.dart';
import '../widgets/squad_preset_form_sheet.dart';

class PlayerSquadsPage extends ConsumerStatefulWidget {
  const PlayerSquadsPage({super.key});

  @override
  ConsumerState<PlayerSquadsPage> createState() => _PlayerSquadsPageState();
}

class _PlayerSquadsPageState extends ConsumerState<PlayerSquadsPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(playerSquadControllerProvider.notifier).fetch(),
    );
  }

  void _copy(String label, String value) {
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
      ),
    );
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textPrimary),
        ),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _showClaimSlotSheet() async {
    final ctrl = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (ctx) {
        final bottomInset = MediaQuery.viewInsetsOf(ctx).bottom;
        final bottomSafe = MediaQuery.viewPaddingOf(ctx).bottom;
        final bottomPad =
            (bottomInset > bottomSafe ? bottomInset : bottomSafe) +
                AppSpacing.lg;

        return Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            bottomPad,
          ),
        child: Consumer(
          builder: (_, sheetRef, __) {
            final isMutating = sheetRef.watch(
              playerSquadControllerProvider.select((s) => s.isMutating),
            );
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Claim a Roster Slot',
                  style: AppTextStyles.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                const Text(
                  'Enter the claim code shared by your captain or organizer.',
                  style: AppTextStyles.bodySmall,
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: ctrl,
                  textCapitalization: TextCapitalization.characters,
                  style: AppTextStyles.titleMedium,
                  decoration: const InputDecoration(
                    hintText: 'Claim code',
                    prefixIcon: Icon(
                      Icons.vpn_key_rounded,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: isMutating
                        ? null
                        : () async {
                            final token = ctrl.text.trim();
                            if (token.length < 6) {
                              _showError('Enter a valid claim code.');
                              return;
                            }
                            final (ok, msg) = await sheetRef
                                .read(playerSquadControllerProvider.notifier)
                                .claimSlot(token);
                            if (!ctx.mounted) return;
                            if (ok) {
                              Navigator.of(ctx).pop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    msg,
                                    style: AppTextStyles.bodyMedium.copyWith(
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  backgroundColor: AppColors.success,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            } else {
                              _showError(msg);
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.full),
                      ),
                    ),
                    child: isMutating
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.textPrimary,
                            ),
                          )
                        : const Text(
                            'Claim Slot',
                            style: AppTextStyles.labelLarge,
                          ),
                  ),
                ),
              ],
            );
          },
        ),
      );
      },
    );
    ctrl.dispose();
  }

  Future<bool> _confirmDelete(String title, String message) async {
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppColors.cardBackground,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              side: const BorderSide(color: AppColors.cardBorder),
            ),
            title: Text(title, style: AppTextStyles.titleMedium),
            content: Text(message, style: AppTextStyles.bodyMedium),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Cancel', style: AppTextStyles.bodyMedium),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.error,
                ),
                child: const Text('Delete', style: AppTextStyles.labelLarge),
              ),
            ],
          ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(playerSquadControllerProvider);
    final notifier = ref.read(playerSquadControllerProvider.notifier);
    final overview = state.overview;

    return Column(
      children: [
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: _SubTab(
                  label: 'Teams',
                  count: overview?.teams.length,
                  isSelected: state.selectedTab == 0,
                  onTap: () => notifier.selectTab(0),
                ),
              ),
              const SizedBox(width: AppSpacing.xs + 2),
              Expanded(
                child: _SubTab(
                  label: 'Presets',
                  count: overview?.presets.length,
                  isSelected: state.selectedTab == 1,
                  onTap: () => notifier.selectTab(1),
                ),
              ),
              const SizedBox(width: AppSpacing.xs + 2),
              Expanded(
                child: _SubTab(
                  label: 'Game UIDs',
                  count: overview?.gameProfiles.length,
                  isSelected: state.selectedTab == 2,
                  onTap: () => notifier.selectTab(2),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => notifier.fetch(refresh: true),
            color: AppColors.primary,
            backgroundColor: AppColors.cardBackground,
            child: _buildBody(state, overview),
          ),
        ),
      ],
    );
  }

  Widget _buildBody(
    PlayerSquadState state,
    PlayerSquadsOverviewEntity? overview,
  ) {
    if (state.isLoading && overview == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (state.errorMessage != null && overview == null) {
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
              ElevatedButton.icon(
                onPressed: () =>
                    ref.read(playerSquadControllerProvider.notifier).fetch(
                          refresh: true,
                        ),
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

    if (overview == null) return const SizedBox.shrink();

    return switch (state.selectedTab) {
      0 => _buildTeamsTab(overview),
      1 => _buildPresetsTab(overview),
      _ => _buildGameProfilesTab(overview),
    };
  }

  Widget _buildTeamsTab(PlayerSquadsOverviewEntity overview) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        InkWell(
          onTap: _showClaimSlotSheet,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.35),
              ),
            ),
            child: const Row(
              children: [
                Icon(Icons.vpn_key_rounded, color: AppColors.primary),
                SizedBox(width: AppSpacing.sm + 2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Claim a Roster Slot',
                        style: AppTextStyles.titleMedium,
                      ),
                      Text(
                        'Have an invite code from your captain? Link your account.',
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
        const SizedBox(height: AppSpacing.md),
        if (overview.teams.isEmpty)
          const _EmptyBox(
            icon: Icons.groups_outlined,
            title: 'No tournament teams yet',
            subtitle:
                'Join a tournament or claim a roster slot to see your squads here.',
          )
        else
          ...overview.teams.map(_buildTeamCard),
      ],
    );
  }

  Widget _buildTeamCard(SquadTeamEntity team) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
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
                  team.shortName != null
                      ? '${team.name} (${team.shortName})'
                      : team.name,
                  style: AppTextStyles.titleMedium,
                ),
              ),
              if (team.myRole != null)
                _Pill(
                  label: team.myRole!.toUpperCase(),
                  color: AppColors.primary,
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${team.linkedMemberCount}/${team.memberCount} linked • ${team.tournaments.length} tournament(s)',
            style: AppTextStyles.bodySmall,
          ),
          if (team.tournaments.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: team.tournaments
                  .map(
                    (t) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Text(
                        t.name,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textPrimary,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          if (team.members.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm + 2),
            const Divider(color: AppColors.divider, height: 1),
            const SizedBox(height: AppSpacing.sm),
            ...team.members.map(
              (m) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Row(
                  children: [
                    Icon(
                      m.isLinked
                          ? Icons.verified_user_rounded
                          : Icons.person_outline_rounded,
                      size: 16,
                      color: m.isLinked
                          ? AppColors.success
                          : AppColors.textSecondary,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.isCurrentUser ? '${m.name} (You)' : m.name,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            [
                              if (m.role != null) m.role!.toUpperCase(),
                              if (m.gameUid != null) 'UID: ${m.gameUid}',
                            ].join(' • '),
                            style: AppTextStyles.bodySmall.copyWith(fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    if (!m.isLinked && m.claimToken != null)
                      InkWell(
                        onTap: () => _copy('Claim code', m.claimToken!),
                        child: _Pill(
                          label: m.claimToken!,
                          color: AppColors.accent,
                          icon: Icons.copy_rounded,
                        ),
                      )
                    else if (!m.isLinked && team.canManageInvites)
                      TextButton(
                        onPressed: () async {
                          final (token, err) = await ref
                              .read(playerSquadControllerProvider.notifier)
                              .generateClaimToken(
                                teamId: team.id,
                                playerId: m.id,
                              );
                          if (err != null) {
                            _showError(err);
                          } else if (token != null) {
                            _copy('Claim code', token);
                          }
                        },
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          'Get Code',
                          style: AppTextStyles.link,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPresetsTab(PlayerSquadsOverviewEntity overview) {
    final canCreate = overview.presets.length < overview.maxPresets;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Saved Presets (${overview.presets.length}/${overview.maxPresets})',
                style: AppTextStyles.titleMedium,
              ),
            ),
            if (canCreate)
              ElevatedButton.icon(
                onPressed: () => showSquadPresetFormSheet(
                  context,
                  games: overview.games,
                  roles: overview.playerRoles,
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                ),
                icon: const Icon(
                  Icons.add_rounded,
                  size: 18,
                  color: AppColors.textPrimary,
                ),
                label: Text(
                  'New Preset',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (overview.presets.isEmpty)
          const _EmptyBox(
            icon: Icons.bookmark_border_rounded,
            title: 'No squad presets saved',
            subtitle:
                'Save your regular squad to autofill tournament registration forms in one tap.',
          )
        else
          ...overview.presets.map(
            (p) => Container(
              margin: const EdgeInsets.only(bottom: AppSpacing.md),
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.cardBackground,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: p.isDefault
                      ? AppColors.primary.withValues(alpha: 0.45)
                      : AppColors.cardBorder,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          p.shortName != null
                              ? '${p.name} (${p.shortName})'
                              : p.name,
                          style: AppTextStyles.titleMedium,
                        ),
                      ),
                      if (p.isDefault)
                        const _Pill(
                          label: 'DEFAULT',
                          color: AppColors.primary,
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [
                      if (p.gameName != null) p.gameName!,
                      '${p.playersCount} player(s)',
                      if (p.updatedAt != null) p.updatedAt!,
                    ].join(' • '),
                    style: AppTextStyles.bodySmall,
                  ),
                  if (p.players.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: p.players
                          .map(
                            (pl) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.inputFill,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.sm),
                                border:
                                    Border.all(color: AppColors.cardBorder),
                              ),
                              child: Text(
                                '${pl.name} • ${pl.role.toUpperCase()}',
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.textPrimary,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton.icon(
                        onPressed: () => showSquadPresetFormSheet(
                          context,
                          games: overview.games,
                          roles: overview.playerRoles,
                          existing: p,
                        ),
                        icon: const Icon(
                          Icons.edit_outlined,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        label: const Text('Edit', style: AppTextStyles.link),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          final ok = await _confirmDelete(
                            'Delete Preset?',
                            'Remove "${p.name}" from your saved squad presets?',
                          );
                          if (!ok) return;
                          final err = await ref
                              .read(playerSquadControllerProvider.notifier)
                              .deletePreset(p.id);
                          if (err != null) _showError(err);
                        },
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 16,
                          color: AppColors.error,
                        ),
                        label: Text(
                          'Delete',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.error,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildGameProfilesTab(PlayerSquadsOverviewEntity overview) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Saved Game UIDs',
                style: AppTextStyles.titleMedium,
              ),
            ),
            ElevatedButton.icon(
              onPressed: () => showGameProfileFormSheet(
                context,
                games: overview.games,
                roles: overview.playerRoles,
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
              ),
              icon: const Icon(
                Icons.add_rounded,
                size: 18,
                color: AppColors.textPrimary,
              ),
              label: Text(
                'Add UID',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (overview.gameProfiles.isEmpty)
          const _EmptyBox(
            icon: Icons.badge_outlined,
            title: 'No Game UIDs saved',
            subtitle:
                'Save your default IGN, UID, and role per game for instant registration autofill.',
          )
        else
          ...overview.gameProfiles.map(
            (gp) => Container(
              margin: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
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
                          gp.gameName,
                          style: AppTextStyles.titleMedium,
                        ),
                      ),
                      _Pill(
                        label: gp.preferredRole.toUpperCase(),
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        'IGN: ${gp.inGameName}',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      InkWell(
                        onTap: () => _copy('Game UID', gp.gameUid),
                        child: _Pill(
                          label: gp.gameUid,
                          color: AppColors.accent,
                          icon: Icons.copy_rounded,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton.icon(
                        onPressed: () => showGameProfileFormSheet(
                          context,
                          games: overview.games,
                          roles: overview.playerRoles,
                          existing: gp,
                        ),
                        icon: const Icon(
                          Icons.edit_outlined,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        label: const Text('Edit', style: AppTextStyles.link),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          final ok = await _confirmDelete(
                            'Delete Game UID?',
                            'Remove saved ${gp.gameName} UID (${gp.gameUid})?',
                          );
                          if (!ok) return;
                          final err = await ref
                              .read(playerSquadControllerProvider.notifier)
                              .deleteGameProfile(gp.id);
                          if (err != null) _showError(err);
                        },
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 16,
                          color: AppColors.error,
                        ),
                        label: Text(
                          'Delete',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.error,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _SubTab extends StatelessWidget {
  const _SubTab({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.count,
  });

  final String label;
  final int? count;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.cardBackground,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.divider,
          ),
        ),
        child: Text(
          count != null ? '$label ($count)' : label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: isSelected ? AppColors.textPrimary : AppColors.textSecondary,
          ),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.color,
    this.icon,
  });

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: color,
              letterSpacing: 0.4,
            ),
          ),
          if (icon != null) ...[
            const SizedBox(width: 4),
            Icon(icon, size: 11, color: color),
          ],
        ],
      ),
    );
  }
}

class _EmptyBox extends StatelessWidget {
  const _EmptyBox({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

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
          Icon(icon, size: 46, color: AppColors.textSecondary),
          const SizedBox(height: AppSpacing.md),
          Text(
            title,
            style: AppTextStyles.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            subtitle,
            style: AppTextStyles.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
