import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/portal_ui.dart';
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
    showPortalSnackBar(
      context,
      '$label copied',
      duration: const Duration(seconds: 2),
    );
  }

  void _showError(String msg) {
    showPortalSnackBar(context, msg, isError: true);
  }

  Future<void> _showClaimSlotDialog() async {
    final tokenCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: const BorderSide(color: AppColors.cardBorder),
        ),
        title: const Row(
          children: [
            Icon(Icons.vpn_key_rounded, color: AppColors.primary, size: 20),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Claim Roster Slot',
                style: AppTextStyles.titleMedium,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter the invite code (e.g. TXC-XXXXXX) shared by your captain or organizer to link your account.',
              style: AppTextStyles.bodySmall,
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: tokenCtrl,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              style: AppTextStyles.titleMedium,
              decoration: const InputDecoration(
                labelText: 'Claim Code',
                hintText: 'TXC-XXXXXXXXXX',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel', style: AppTextStyles.bodyMedium),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
            ),
            child: const Text('Claim', style: AppTextStyles.labelLarge),
          ),
        ],
      ),
    );
    final code = tokenCtrl.text.trim();
    WidgetsBinding.instance.addPostFrameCallback((_) => tokenCtrl.dispose());
    if (ok != true || !mounted) return;
    if (code.length < 4) {
      _showError('Please enter a valid claim code.');
      return;
    }
    final result =
        await ref.read(playerSquadControllerProvider.notifier).claimSlot(code);
    if (!mounted) return;
    if (result.$1) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.$2,
            style:
                AppTextStyles.bodyMedium.copyWith(color: AppColors.textPrimary),
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      _showError(result.$2);
    }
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
    final activeTab = state.selectedTab == 1 ? 1 : 0;

    final hPad = PortalBreakpoints.horizontalPadding(context);

    return Column(
      children: [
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
              padding: EdgeInsets.symmetric(horizontal: hPad, vertical: AppSpacing.sm),
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _SubTab(
                        label: 'Presets',
                        count: overview?.presets.length,
                        isSelected: activeTab == 0,
                        onTap: () => notifier.selectTab(0),
                      ),
                    ),
                    const SizedBox(width: 3),
                    Expanded(
                      child: _SubTab(
                        label: 'Game UIDs',
                        count: overview?.gameProfiles.length,
                        isSelected: activeTab == 1,
                        onTap: () => notifier.selectTab(1),
                      ),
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
              child: _buildBody(state, overview, activeTab),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBody(
    PlayerSquadState state,
    PlayerSquadsOverviewEntity? overview,
    int activeTab,
  ) {
    if (state.isLoading && overview == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (state.errorMessage != null && overview == null) {
      return PortalStateView.error(
        message: state.errorMessage!,
        onRetry: () => ref
            .read(playerSquadControllerProvider.notifier)
            .fetch(refresh: true),
      );
    }

    if (overview == null) return const SizedBox.shrink();

    return activeTab == 0
        ? _buildPresetsTab(overview)
        : _buildGameProfilesTab(overview);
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
            IconButton(
              tooltip: 'Claim Slot via Code',
              onPressed: _showClaimSlotDialog,
              icon: const Icon(
                Icons.vpn_key_outlined,
                color: AppColors.accent,
                size: 20,
              ),
              visualDensity: VisualDensity.compact,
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
                'Save your regular squad to autofill tournament & scrim forms in one tap.',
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
                            (pl) => InkWell(
                              onTap: pl.username?.isNotEmpty == true
                                  ? () => context.pushNamed(
                                        AppRoutes.publicPlayerProfile,
                                        extra: pl.username!,
                                      )
                                  : null,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.sm),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.inputFill,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.sm),
                                  border: Border.all(
                                    color: pl.username?.isNotEmpty == true
                                        ? AppColors.primary
                                            .withValues(alpha: 0.35)
                                        : AppColors.cardBorder,
                                  ),
                                ),
                                child: Text(
                                  '${pl.name}${pl.username?.isNotEmpty == true ? ' (@${pl.username})' : ''} • ${pl.role.toUpperCase()}',
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.textPrimary,
                                    fontSize: 11,
                                  ),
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
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.sm + 1),
        ),
        child: Text(
          count != null ? '$label ($count)' : label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: isSelected ? Colors.white : AppColors.textSecondary,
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
