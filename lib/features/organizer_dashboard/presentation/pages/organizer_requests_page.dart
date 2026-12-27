import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/whatsapp_helper.dart';
import '../../../../core/widgets/portal_ui.dart';
import '../../domain/organizer_dashboard_entity.dart';
import '../controller/organizer_dashboard_controller.dart';

class OrganizerRequestsPage extends ConsumerStatefulWidget {
  const OrganizerRequestsPage({super.key});

  @override
  ConsumerState<OrganizerRequestsPage> createState() =>
      _OrganizerRequestsPageState();
}

class _OrganizerRequestsPageState extends ConsumerState<OrganizerRequestsPage> {
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(organizerRequestsControllerProvider.notifier).fetch(),
    );
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<OrganizerParticipationRequestEntity> _filter(
    List<OrganizerParticipationRequestEntity> items,
  ) {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return items;
    return items.where((r) {
      return r.teamName.toLowerCase().contains(q) ||
          (r.referenceCode ?? '').toLowerCase().contains(q) ||
          (r.captainName ?? '').toLowerCase().contains(q) ||
          (r.tournamentName ?? '').toLowerCase().contains(q) ||
          r.players.any((p) =>
              p.name.toLowerCase().contains(q) ||
              (p.gameUid ?? '').contains(q));
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(organizerRequestsControllerProvider);
    final notifier = ref.read(organizerRequestsControllerProvider.notifier);
    final c = state.counts;
    final hPad = PortalBreakpoints.horizontalPadding(context);
    final filtered = _filter(state.requests);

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
              padding: EdgeInsets.all(hPad),
              child: Column(
                children: [
                  TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _searchQuery = v),
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search team, code, captain, or UID...',
                      isDense: true,
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _searchQuery = '');
                              },
                              icon: const Icon(Icons.close_rounded, size: 16),
                            )
                          : null,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _StatusChip(
                          label: 'Pending (${c.pending})',
                          selected: state.selectedStatus == 'pending',
                          color: AppColors.warning,
                          onTap: () => notifier.fetch(status: 'pending'),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        _StatusChip(
                          label: 'Approved (${c.approved})',
                          selected: state.selectedStatus == 'approved',
                          color: AppColors.success,
                          onTap: () => notifier.fetch(status: 'approved'),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        _StatusChip(
                          label: 'Rejected (${c.rejected})',
                          selected: state.selectedStatus == 'rejected',
                          color: AppColors.error,
                          onTap: () => notifier.fetch(status: 'rejected'),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        _StatusChip(
                          label: 'All (${c.all})',
                          selected: state.selectedStatus == 'all',
                          color: AppColors.primary,
                          onTap: () => notifier.fetch(status: 'all'),
                        ),
                      ],
                    ),
                  ),
                  if (state.tournaments.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm + 2),
                    DropdownButtonFormField<int?>(
                      key: ValueKey(state.selectedTournamentId),
                      initialValue: state.selectedTournamentId,
                      dropdownColor: AppColors.cardBackground,
                      decoration: const InputDecoration(
                        labelText: 'Filter by Tournament',
                        isDense: true,
                      ),
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text(
                            'All Tournaments',
                            style: AppTextStyles.bodyMedium,
                          ),
                        ),
                        ...state.tournaments.map(
                          (t) => DropdownMenuItem<int?>(
                            value: t.id,
                            child: Text(
                              t.name,
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: AppColors.textPrimary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                      onChanged: (val) => val == null
                          ? notifier.fetch(clearTournament: true)
                          : notifier.fetch(tournamentId: val),
                    ),
                  ],
                ],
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
              child: _buildBody(state, notifier, filtered),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBody(
    OrganizerRequestsState state,
    OrganizerRequestsController notifier,
    List<OrganizerParticipationRequestEntity> filtered,
  ) {
    if (state.isLoading && state.requests.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (state.errorMessage != null && state.requests.isEmpty) {
      return PortalStateView.error(
        message: state.errorMessage!,
        onRetry: () => notifier.fetch(refresh: true),
      );
    }

    if (filtered.isEmpty) {
      final searching = _searchQuery.trim().isNotEmpty;
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 40),
          PortalStateView(
            icon: searching ? Icons.search_off_rounded : Icons.inbox_outlined,
            title: searching
                ? 'No matching applications'
                : (state.selectedStatus == 'all'
                    ? 'No applications yet'
                    : 'No ${state.selectedStatus} applications'),
            message: searching
                ? 'Try clearing your search query.'
                : 'Team registration requests from players will show up here for review.',
            actionLabel: searching ? 'Clear Search' : null,
            onAction: searching
                ? () {
                    _searchCtrl.clear();
                    setState(() => _searchQuery = '');
                  }
                : null,
          ),
        ],
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.all(PortalBreakpoints.horizontalPadding(context)),
      itemCount: filtered.length,
      itemBuilder: (_, i) => OrganizerRequestCard(
        request: filtered[i],
        isMutating: state.isMutating,
      ),
    );
  }
}

class OrganizerRequestCard extends ConsumerWidget {
  const OrganizerRequestCard({
    super.key,
    required this.request,
    this.isMutating = false,
  });

  final OrganizerParticipationRequestEntity request;
  final bool isMutating;

  void _snack(BuildContext context, String msg, {bool isError = false}) {
    showPortalSnackBar(context, msg, isError: isError);
  }

  Future<void> _confirmReject(BuildContext context, WidgetRef ref) async {
    final ctrl = TextEditingController();
    final reason = await showDialog<String?>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: const BorderSide(color: AppColors.cardBorder),
        ),
        title: Text(
          'Reject ${request.teamName}?',
          style: AppTextStyles.titleMedium,
        ),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.textPrimary,
          ),
          decoration: const InputDecoration(
            labelText: 'Reason (optional)',
            hintText: 'e.g. Invalid UID or roster incomplete',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel', style: AppTextStyles.bodyMedium),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Reject', style: AppTextStyles.labelLarge),
          ),
        ],
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => ctrl.dispose());
    if (reason == null || !context.mounted) return;

    final (ok, msg) = await ref
        .read(organizerRequestsControllerProvider.notifier)
        .reject(request.id, reason: reason);
    if (!context.mounted) return;
    _snack(context, msg, isError: !ok);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPending = request.status.toLowerCase() == 'pending';
    final statusColor = switch (request.status.toLowerCase()) {
      'approved' => AppColors.success,
      'rejected' => AppColors.error,
      _ => AppColors.warning,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: isPending
              ? AppColors.warning.withValues(alpha: 0.35)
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
                  request.shortName != null
                      ? '${request.teamName} (${request.shortName})'
                      : request.teamName,
                  style: AppTextStyles.titleMedium,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  border: Border.all(color: statusColor.withValues(alpha: 0.35)),
                ),
                child: Text(
                  request.status.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          if (request.tournamentName != null) ...[
            const SizedBox(height: 2),
            Text(request.tournamentName!, style: AppTextStyles.bodySmall),
          ],
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (request.referenceCode != null)
                GestureDetector(
                  onTap: () {
                    Clipboard.setData(
                      ClipboardData(text: request.referenceCode!),
                    );
                    _snack(context, 'Reference code copied');
                  },
                  child: Text(
                    'Ref: ${request.referenceCode!}',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              if (request.captainName != null)
                Text(
                  '• Capt: ${request.captainName!}',
                  style: AppTextStyles.bodySmall,
                ),
              if (request.country != null)
                Text(
                  '• ${request.country!}',
                  style: AppTextStyles.bodySmall,
                ),
              if (request.captainEmail != null)
                GestureDetector(
                  onTap: () {
                    Clipboard.setData(
                      ClipboardData(text: request.captainEmail!),
                    );
                    _snack(context, 'Captain email copied');
                  },
                  child: Text(
                    '• ${request.captainEmail!}',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              if (request.reviewedByName != null && !isPending)
                Text(
                  '• By ${request.reviewedByName!}',
                  style: AppTextStyles.bodySmall,
                ),
              if (request.captainPhone != null &&
                  request.captainPhone!.isNotEmpty)
                InkWell(
                  onTap: () => WhatsAppHelper.openChat(
                    context,
                    whatsappDigits: request.captainPhone!,
                    message:
                        'Hi ${request.captainName ?? 'Captain'}, regarding your squad "${request.teamName}" (${request.referenceCode ?? ''}) for ${request.tournamentName ?? 'our tournament'} on TournaX:',
                  ),
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF16A34A).withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(AppRadius.full),
                      border: Border.all(
                        color: const Color(0xFF4ADE80).withValues(alpha: 0.4),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        WhatsAppIcon(size: 12, color: Color(0xFF4ADE80)),
                        SizedBox(width: 4),
                        Text(
                          'WhatsApp',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF4ADE80),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          if (request.players.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: request.players
                  .map(
                    (p) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.inputFill,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Text(
                        [
                          p.name,
                          if (p.gameUid != null) p.gameUid!,
                          if (p.role != null) p.role!.toUpperCase(),
                        ].join(' • '),
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textPrimary,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          if (request.rejectionReason != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Reason: ${request.rejectionReason}',
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.error),
            ),
          ],
          if (isPending) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed:
                        isMutating ? null : () => _confirmReject(context, ref),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.error),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.full),
                      ),
                    ),
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: AppColors.error,
                    ),
                    label: Text(
                      'Reject',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.error,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: isMutating
                        ? null
                        : () async {
                            final (ok, msg) = await ref
                                .read(
                                  organizerRequestsControllerProvider.notifier,
                                )
                                .approve(request.id);
                            if (!context.mounted) return;
                            _snack(context, msg, isError: !ok);
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.full),
                      ),
                    ),
                    icon: const Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: AppColors.textPrimary,
                    ),
                    label: const Text(
                      'Approve',
                      style: AppTextStyles.labelLarge,
                    ),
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

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: 0.18)
              : AppColors.cardBackground,
          borderRadius: BorderRadius.circular(AppRadius.full),
          border: Border.all(
            color: selected ? color : AppColors.cardBorder,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(
            color: selected ? color : AppColors.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
