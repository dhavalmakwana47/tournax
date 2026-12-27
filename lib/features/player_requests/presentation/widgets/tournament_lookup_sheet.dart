import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../tournament/domain/entities/tournament_entity.dart';
import '../controller/participation_request_controller.dart';

/// Shared lookup bottom sheet. When [tournamentId] is omitted, searches across
/// all public tournaments by reference code.
void showTournamentLookupSheet(
  BuildContext context,
  WidgetRef ref, {
  int? tournamentId,
  String? tournamentName,
}) {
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
            final state = sheetRef.watch(participationRequestControllerProvider);
            final lookup = state.lookupResult;
            final req = lookup?.request;

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  tournamentName != null
                      ? 'Track Application • $tournamentName'
                      : 'Track Registration by Code',
                  style: AppTextStyles.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  tournamentId != null
                      ? 'Enter the reference code received after applying.'
                      : 'Enter any TX-XXXXXX code to check status across all tournaments.',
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
                    child: lookup.found && req != null
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (req.tournamentName != null) ...[
                                Text(
                                  req.tournamentName!,
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                              ],
                              Text(
                                req.shortName != null
                                    ? '${req.teamName} (${req.shortName})'
                                    : req.teamName,
                                style: AppTextStyles.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Code: ${req.referenceCode} • ${(req.statusLabel ?? req.status).toUpperCase()}',
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: _lookupStatusColor(req.status),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (req.rejectionReason != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  'Reason: ${req.rejectionReason}',
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.error,
                                  ),
                                ),
                              ],
                              if (tournamentId == null &&
                                  req.tournamentId != null &&
                                  req.tournamentSlug != null) ...[
                                const SizedBox(height: AppSpacing.sm),
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    onPressed: () {
                                      Navigator.of(ctx).pop();
                                      context.pushNamed(
                                        AppRoutes.playerTournamentDetail,
                                        extra: TournamentEntity(
                                          id: req.tournamentId!,
                                          name: req.tournamentName ??
                                              'Tournament',
                                          slug: req.tournamentSlug!,
                                          mode: req.tournamentMode ?? 'squad',
                                          tournamentType: 'battle_royale',
                                          status: req.tournamentStatus ??
                                              'published',
                                          maxTeams: 0,
                                          maxPlayersPerTeam: 4,
                                          gameName: req.tournamentGame,
                                        ),
                                      );
                                    },
                                    style: OutlinedButton.styleFrom(
                                      side: const BorderSide(
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.open_in_new_rounded,
                                      size: 16,
                                      color: AppColors.primary,
                                    ),
                                    label: const Text(
                                      'View Tournament',
                                      style: AppTextStyles.link,
                                    ),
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

Color _lookupStatusColor(String status) {
  switch (status.toLowerCase()) {
    case 'approved':
      return AppColors.success;
    case 'rejected':
      return AppColors.error;
    default:
      return AppColors.warning;
  }
}
