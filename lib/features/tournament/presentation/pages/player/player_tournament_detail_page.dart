import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../../core/di/providers.dart';
import '../../../../../core/routes/app_router.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../player_requests/domain/entities/participation_request_entity.dart';
import '../../../../player_requests/presentation/controller/participation_request_controller.dart';
import '../../../domain/entities/tournament_entity.dart';
import '../../../domain/entities/tournament_stages_entity.dart';
import '../../widgets/tournament_badge.dart';

class _DetailBundle {
  const _DetailBundle({required this.tournament, this.form});
  final TournamentEntity tournament;
  final RegistrationFormEntity? form;
}

final _playerTournamentDetailProvider = FutureProvider.autoDispose
    .family<_DetailBundle, TournamentEntity>((ref, initial) async {
  TournamentEntity tournament = initial;
  try {
    final m = await ref
        .read(playerTournamentRemoteDatasourceProvider)
        .showTournament(initial.id);
    tournament = TournamentEntity(
      id: m.id,
      name: m.name,
      slug: m.slug,
      mode: m.mode,
      tournamentType: m.tournamentType,
      status: m.status,
      maxTeams: m.maxTeams,
      maxPlayersPerTeam: m.maxPlayersPerTeam,
      description: m.description,
      startDate: m.startDate,
      endDate: m.endDate,
      registrationStart: m.registrationStart,
      registrationEnd: m.registrationEnd,
      checkInEnabled: m.checkInEnabled,
      allowSubstitute: m.allowSubstitute,
      autoQualify: m.autoQualify,
      leaderboardType: m.leaderboardType,
      rules: m.rules,
      createdAt: m.createdAt,
      stages: m.stages != null
          ? TournamentStagesEntity(
              total: m.stages!.total,
              completed: m.stages!.completed,
              completedPercentage: m.stages!.completedPercentage,
            )
          : initial.stages,
    );
  } catch (_) {
    // Keep initial list entity if show call fails
  }

  RegistrationFormEntity? form;
  try {
    form = await ref
        .read(getRegistrationFormUseCaseProvider)
        .call(tournamentId: initial.id);
  } catch (_) {
    form = null;
  }

  return _DetailBundle(tournament: tournament, form: form);
});

class PlayerTournamentDetailPage extends ConsumerWidget {
  const PlayerTournamentDetailPage({
    super.key,
    required this.tournament,
  });

  final TournamentEntity tournament;

  void _showLookupSheet(BuildContext context, WidgetRef ref, int tournamentId) {
    final codeCtrl = TextEditingController();
    ref.read(participationRequestControllerProvider.notifier).clearLookup();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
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
            final state =
                sheetRef.watch(participationRequestControllerProvider);
            final lookup = state.lookupResult;

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Track Application by Code',
                  style: AppTextStyles.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                const Text(
                  'Enter the reference code received after applying.',
                  style: AppTextStyles.bodySmall,
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: codeCtrl,
                  textCapitalization: TextCapitalization.characters,
                  style: AppTextStyles.titleMedium,
                  decoration: const InputDecoration(
                    hintText: 'e.g. TX-ABC123',
                    prefixIcon: Icon(
                      Icons.confirmation_number_outlined,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                ElevatedButton(
                  onPressed: state.isLookingUp
                      ? null
                      : () {
                          final code = codeCtrl.text.trim();
                          if (code.length < 4) return;
                          sheetRef
                              .read(
                                participationRequestControllerProvider.notifier,
                              )
                              .lookup(
                                tournamentId: tournamentId,
                                referenceCode: code,
                              );
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                  ),
                  child: state.isLookingUp
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.textPrimary,
                          ),
                        )
                      : const Text(
                          'Check Status',
                          style: AppTextStyles.labelLarge,
                        ),
                ),
                if (state.lookupError != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    state.lookupError!,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.error,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
                if (lookup != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: lookup.found && lookup.request != null
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                lookup.request!.teamName,
                                style: AppTextStyles.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Code: ${lookup.request!.referenceCode} • Status: ${lookup.request!.status.toUpperCase()}',
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (lookup.request!.rejectionReason != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  'Reason: ${lookup.request!.rejectionReason}',
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.error,
                                  ),
                                ),
                              ],
                            ],
                          )
                        : Text(
                            'No application found for "${lookup.query}".',
                            style: AppTextStyles.bodySmall,
                            textAlign: TextAlign.center,
                          ),
                  ),
                ],
              ],
            );
          },
        ),
      );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bundleAsync = ref.watch(_playerTournamentDetailProvider(tournament));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Text(
          tournament.name,
          style: AppTextStyles.titleMedium,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        top: false,
        child: bundleAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Failed to load tournament details.',
                  style: AppTextStyles.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                ElevatedButton(
                  onPressed: () =>
                      ref.invalidate(_playerTournamentDetailProvider(tournament)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                  ),
                  child: const Text('Retry', style: AppTextStyles.labelLarge),
                ),
              ],
            ),
          ),
        ),
        data: (bundle) {
          final t = bundle.tournament;
          final summary = bundle.form?.summary;
          final isRegOpen = summary?.isOpen ?? false;

          return RefreshIndicator(
            onRefresh: () async =>
                ref.invalidate(_playerTournamentDetailProvider(tournament)),
            color: AppColors.primary,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.cardBackground,
                        AppColors.primary.withValues(alpha: 0.12),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          TournamentBadge(status: t.status),
                          const Spacer(),
                          if (summary != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: (isRegOpen
                                        ? AppColors.success
                                        : AppColors.warning)
                                    .withValues(alpha: 0.15),
                                borderRadius:
                                    BorderRadius.circular(AppRadius.full),
                                border: Border.all(
                                  color: (isRegOpen
                                          ? AppColors.success
                                          : AppColors.warning)
                                      .withValues(alpha: 0.4),
                                ),
                              ),
                              child: Text(
                                (summary.publicLabel ??
                                        (isRegOpen
                                            ? 'Registration Open'
                                            : 'Registration Closed'))
                                    .toUpperCase(),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: isRegOpen
                                      ? AppColors.success
                                      : AppColors.warning,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(t.name, style: AppTextStyles.headlineMedium),
                      if (bundle.form?.game != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          '${bundle.form!.game!} • ${t.mode.toUpperCase()} • ${t.tournamentType.replaceAll('_', ' ').toUpperCase()}',
                          style: AppTextStyles.bodyMedium,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Expanded(
                            child: _MetricTile(
                              label: 'Max Teams',
                              value: '${t.maxTeams}',
                              icon: Icons.groups_rounded,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: _MetricTile(
                              label: 'Remaining',
                              value: summary != null
                                  ? '${summary.remainingSlots}'
                                  : '--',
                              icon: Icons.event_seat_rounded,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: _MetricTile(
                              label: 'Squad Size',
                              value: summary != null
                                  ? '${summary.maxPlayersPerTeam}'
                                  : '${t.maxPlayersPerTeam}',
                              icon: Icons.person_outline_rounded,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                if (isRegOpen)
                  SizedBox(
                    height: 54,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        final submitted = await context.pushNamed<bool>(
                          AppRoutes.playerTournamentApply,
                          extra: TournamentApplyArgs(
                            tournamentId: t.id,
                            tournamentName: t.name,
                          ),
                        );
                        if (submitted == true) {
                          ref.invalidate(
                            _playerTournamentDetailProvider(tournament),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.full),
                        ),
                      ),
                      icon: const Icon(
                        Icons.how_to_reg_rounded,
                        color: AppColors.textPrimary,
                      ),
                      label: const Text(
                        'Apply / Register Team',
                        style: AppTextStyles.labelLarge,
                      ),
                    ),
                  ),
                if (isRegOpen) const SizedBox(height: AppSpacing.md),
                OutlinedButton.icon(
                  onPressed: () => _showLookupSheet(context, ref, t.id),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    side: const BorderSide(color: AppColors.cardBorder),
                    backgroundColor: AppColors.inputFill,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                  ),
                  icon: const Icon(
                    Icons.search_rounded,
                    color: AppColors.primary,
                  ),
                  label: const Text(
                    'Track Application by Reference Code',
                    style: AppTextStyles.titleMedium,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => context.pushNamed(
                          AppRoutes.stageList,
                          extra: StageArgs(tournament: t, isOrganizer: false),
                        ),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          side: const BorderSide(color: AppColors.cardBorder),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                        ),
                        icon: const Icon(
                          Icons.account_tree_rounded,
                          size: 18,
                          color: AppColors.textPrimary,
                        ),
                        label: const Text(
                          'Stages',
                          style: AppTextStyles.titleMedium,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => context.pushNamed(
                          AppRoutes.leaderboard,
                          extra: LeaderboardArgs(
                            tournament: t,
                            type: LeaderboardType.tournament,
                            id: t.id,
                            name: t.name,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          side: const BorderSide(color: AppColors.cardBorder),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                        ),
                        icon: const Icon(
                          Icons.leaderboard_rounded,
                          size: 18,
                          color: AppColors.textPrimary,
                        ),
                        label: const Text(
                          'Leaderboard',
                          style: AppTextStyles.titleMedium,
                        ),
                      ),
                    ),
                  ],
                ),
                if (t.description != null && t.description!.trim().isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.lg),
                  _TextInfoCard(
                    title: 'About Tournament',
                    icon: Icons.info_outline_rounded,
                    content: t.description!.trim(),
                  ),
                ],
                if (t.rules != null && t.rules!.trim().isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  _TextInfoCard(
                    title: 'Rules',
                    icon: Icons.gavel_rounded,
                    content: t.rules!.trim(),
                  ),
                ],
              ],
            ),
          );
        },
      ),
      ),
    );
  }
}

class _TextInfoCard extends StatelessWidget {
  const _TextInfoCard({
    required this.title,
    required this.icon,
    required this.content,
  });

  final String title;
  final IconData icon;
  final String content;

  @override
  Widget build(BuildContext context) {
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
              Icon(icon, size: 16, color: AppColors.primary),
              const SizedBox(width: AppSpacing.sm),
              Text(title, style: AppTextStyles.titleMedium),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(content, style: AppTextStyles.bodyMedium),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm + 2),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          Icon(icon, size: 16, color: AppColors.primary),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTextStyles.titleMedium.copyWith(
              fontWeight: FontWeight.w800,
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
