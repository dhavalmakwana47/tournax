import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/api/api_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/organizer_scrim_entity.dart';
import '../controller/organizer_scrim_controller.dart';
import 'scrim_detail_sheets.dart';
import 'scrim_ui_helpers.dart';

// ============================================================================
// 1. GLOBAL PENDING REQUESTS INBOX (ALL DATES)
// ============================================================================

Future<void> showPendingRequestsInboxSheet(
  BuildContext context, {
  required int seriesId,
  required String seriesName,
  ValueChanged<String>? onJumpToDate,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.9,
      child: _PendingRequestsInboxBody(
        seriesId: seriesId,
        seriesName: seriesName,
        onJumpToDate: onJumpToDate,
      ),
    ),
  );
}

class _PendingRequestsInboxBody extends ConsumerStatefulWidget {
  const _PendingRequestsInboxBody({
    required this.seriesId,
    required this.seriesName,
    this.onJumpToDate,
  });

  final int seriesId;
  final String seriesName;
  final ValueChanged<String>? onJumpToDate;

  @override
  ConsumerState<_PendingRequestsInboxBody> createState() =>
      _PendingRequestsInboxBodyState();
}

class _PendingRequestsInboxBodyState
    extends ConsumerState<_PendingRequestsInboxBody> {
  String _filter = 'pending';
  String _query = '';
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _approveOne(OrgScrimPendingRequestEntity req) async {
    final res = await ref
        .read(organizerScrimControllerProvider.notifier)
        .approveBooking(widget.seriesId, req.id);
    if (!mounted) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
  }

  Future<void> _rejectOne(OrgScrimPendingRequestEntity req) async {
    final booking = OrgScrimBookingEntity(
      id: req.id,
      referenceCode: req.referenceCode,
      status: req.status,
      teamId: req.teamId,
      teamName: req.teamName,
      teamShortName: req.teamShortName,
    );
    final res = await showRejectBookingSheet(
      context,
      seriesId: widget.seriesId,
      booking: booking,
    );
    if (!mounted || res == null) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
  }

  Future<void> _approveAll() async {
    final ok = await showScrimConfirmDialog(
      context,
      title: 'Approve All Pending?',
      message:
          'This approves all pending bookings across all dates while slot capacity permits.',
      confirmLabel: 'Approve All',
      confirmColor: AppColors.success,
      icon: Icons.done_all_rounded,
    );
    if (!ok || !mounted) return;
    final res = await ref
        .read(organizerScrimControllerProvider.notifier)
        .approveAllBookings(widget.seriesId);
    if (!mounted) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(organizerScrimControllerProvider);
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;
    final all = state.pendingRequests;
    final pendingTotal =
        all.where((r) => r.status.toLowerCase() == 'pending').length;

    final filtered = all.where((r) {
      if (_filter != 'all' && r.status.toLowerCase() != _filter) return false;
      final q = _query.trim().toLowerCase();
      if (q.isEmpty) return true;
      return (r.teamName ?? '').toLowerCase().contains(q) ||
          (r.teamShortName ?? '').toLowerCase().contains(q) ||
          (r.referenceCode ?? '').toLowerCase().contains(q) ||
          (r.slotLabel ?? '').toLowerCase().contains(q) ||
          (r.sessionDate ?? '').toLowerCase().contains(q) ||
          (r.bookerName ?? '').toLowerCase().contains(q);
    }).toList();

    return Column(
      children: [
        const ScrimSheetHandle(),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm + 4,
            AppSpacing.sm,
            AppSpacing.sm + 2,
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: const Icon(
                  Icons.inbox_rounded,
                  color: AppColors.warning,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.sm + 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Booking Requests ($pendingTotal Pending)',
                      style: AppTextStyles.titleMedium,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'Across all dates in ${widget.seriesName}',
                      style: AppTextStyles.bodySmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (pendingTotal > 0)
                TextButton.icon(
                  onPressed: state.isMutating ? null : _approveAll,
                  icon: const Icon(
                    Icons.done_all_rounded,
                    size: 16,
                    color: AppColors.success,
                  ),
                  label: Text(
                    'Approve All',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.success,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
        ),
        const Divider(color: AppColors.divider, height: 1),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm + 2,
            AppSpacing.md,
            AppSpacing.xs,
          ),
          child: Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final f in const [
                      ('pending', 'Pending'),
                      ('waitlisted', 'Waitlisted'),
                      ('rejected', 'Rejected'),
                      ('all', 'All'),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: GestureDetector(
                          onTap: () => setState(() => _filter = f.$1),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: _filter == f.$1
                                  ? AppColors.primary.withValues(alpha: 0.18)
                                  : AppColors.cardBackground,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.full),
                              border: Border.all(
                                color: _filter == f.$1
                                    ? AppColors.primary
                                    : AppColors.cardBorder,
                              ),
                            ),
                            child: Text(
                              f.$2,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: _filter == f.$1
                                    ? AppColors.primary
                                    : AppColors.textSecondary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v),
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                ),
                decoration: InputDecoration(
                  hintText: 'Search ref code, team, slot, or date...',
                  isDense: true,
                  prefixIcon: const Icon(Icons.search_rounded, size: 17),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(Icons.close_rounded, size: 16),
                        )
                      : null,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(AppSpacing.xl),
                    child: Text(
                      'No booking requests match this filter.',
                      style: AppTextStyles.bodyMedium,
                    ),
                  ),
                )
              : ListView.builder(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    bottomSafe + AppSpacing.lg,
                  ),
                  itemCount: filtered.length,
                  itemBuilder: (_, i) {
                    final r = filtered[i];
                    final sColor = ScrimColors.bookingStatus(r.status);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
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
                                  [
                                    r.teamName ?? 'Team',
                                    if (r.teamShortName != null &&
                                        r.teamShortName!.isNotEmpty)
                                      '[${r.teamShortName!.toUpperCase()}]',
                                  ].join(' '),
                                  style: AppTextStyles.bodyMedium.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              ScrimStatusPill(
                                label: r.status.toUpperCase(),
                                color: sColor,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              if (r.slotLabel != null)
                                ScrimMetaChip(
                                  icon: Icons.schedule_rounded,
                                  label: r.slotLabel!,
                                  color: AppColors.accent,
                                ),
                              if (r.sessionDate != null)
                                GestureDetector(
                                  onTap: widget.onJumpToDate == null
                                      ? null
                                      : () {
                                          Navigator.of(context).pop();
                                          widget.onJumpToDate!(r.sessionDate!);
                                        },
                                  child: ScrimMetaChip(
                                    icon: Icons.calendar_today_rounded,
                                    label: ScrimFormatters.formatChipDate(
                                      r.sessionDate!,
                                    ),
                                    color: AppColors.primary,
                                  ),
                                ),
                              if (r.referenceCode != null)
                                GestureDetector(
                                  onTap: () {
                                    Clipboard.setData(
                                      ClipboardData(text: r.referenceCode!),
                                    );
                                    showScrimSnackBar(
                                      context,
                                      'Reference code copied',
                                    );
                                  },
                                  child: ScrimMetaChip(
                                    icon: Icons.tag_rounded,
                                    label: r.referenceCode!,
                                  ),
                                ),
                            ],
                          ),
                          if (r.bookerName != null ||
                              r.bookerEmail != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              'By ${r.bookerName ?? 'Player'}${r.bookerEmail != null ? ' • ${r.bookerEmail}' : ''}',
                              style: AppTextStyles.bodySmall
                                  .copyWith(fontSize: 11),
                            ),
                          ],
                          if (r.players.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Roster: ${r.players.map((p) => p.name).join(', ')}',
                              style: AppTextStyles.bodySmall.copyWith(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                          if (r.rejectionReason != null &&
                              r.rejectionReason!.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Rejected: ${r.rejectionReason}',
                              style: AppTextStyles.bodySmall.copyWith(
                                fontSize: 11,
                                color: AppColors.error,
                              ),
                            ),
                          ],
                          if (r.isPending) ...[
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: state.isMutating
                                        ? null
                                        : () => _rejectOne(r),
                                    style: OutlinedButton.styleFrom(
                                      side: BorderSide(
                                        color: AppColors.error
                                            .withValues(alpha: 0.55),
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 15,
                                      color: AppColors.error,
                                    ),
                                    label: Text(
                                      'Reject',
                                      style: AppTextStyles.bodySmall.copyWith(
                                        color: AppColors.error,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: state.isMutating
                                        ? null
                                        : () => _approveOne(r),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.success,
                                      foregroundColor: AppColors.textPrimary,
                                    ),
                                    icon: const Icon(
                                      Icons.check_rounded,
                                      size: 15,
                                    ),
                                    label: Text(
                                      'Approve',
                                      style: AppTextStyles.bodySmall.copyWith(
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

// ============================================================================
// 2. MATCH PROOF SUBMISSIONS REVIEW & OCR SHEET
// ============================================================================

Future<void> showMatchProofsSheet(
  BuildContext context, {
  required int seriesId,
  required OrgScrimMatchEntity match,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.9,
      child: _MatchProofsSheetBody(seriesId: seriesId, match: match),
    ),
  );
}

class _MatchProofsSheetBody extends ConsumerStatefulWidget {
  const _MatchProofsSheetBody({required this.seriesId, required this.match});

  final int seriesId;
  final OrgScrimMatchEntity match;

  @override
  ConsumerState<_MatchProofsSheetBody> createState() =>
      _MatchProofsSheetBodyState();
}

class _MatchProofsSheetBodyState extends ConsumerState<_MatchProofsSheetBody> {
  List<Map<String, dynamic>> _proofs = const [];
  bool _loading = true;
  bool _busy = false;
  String? _error;
  final Map<int, String> _ocrSummaryById = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await ref
          .read(organizerScrimControllerProvider.notifier)
          .fetchMatchProofs(widget.match.id);
      if (!mounted) return;
      setState(() {
        _proofs = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load proof submissions.';
      });
    }
  }

  Future<void> _review(int submissionId, String status) async {
    final noteCtrl = TextEditingController();
    final note = await showDialog<String?>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        title: Text(
          status == 'approved' ? 'Approve Proof' : 'Reject Proof',
          style: AppTextStyles.titleMedium,
        ),
        content: TextField(
          controller: noteCtrl,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Organizer note (optional)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(noteCtrl.text.trim()),
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  status == 'approved' ? AppColors.success : AppColors.error,
              foregroundColor: AppColors.textPrimary,
            ),
            child: Text(status == 'approved' ? 'Approve' : 'Reject'),
          ),
        ],
      ),
    );
    if (note == null || !mounted) return;

    setState(() => _busy = true);
    final res = await ref
        .read(organizerScrimControllerProvider.notifier)
        .reviewMatchProof(
          widget.seriesId,
          submissionId: submissionId,
          status: status,
          organizerNote: note.isEmpty ? null : note,
        );
    if (!mounted) return;
    setState(() => _busy = false);
    showScrimSnackBar(context, res.message, isError: !res.ok);
    if (res.ok) _load();
  }

  Future<void> _runOcr(int submissionId) async {
    setState(() => _busy = true);
    try {
      final result = await ref
          .read(organizerScrimControllerProvider.notifier)
          .ocrParseMatchProof(submissionId: submissionId);
      if (!mounted) return;
      final rows = result?['matched_teams'] ?? result?['rows'];
      final unmatched = result?['unmatched_lines'];
      final warnings = result?['warnings'];
      if (rows is List && rows.isNotEmpty) {
        final lines = <String>[
          ...rows.whereType<Map>().take(10).map(
                (r) =>
                    '#${r['rank'] ?? '?'} ${r['team_name'] ?? 'Team'} • ${r['kills'] ?? 0}K',
              ),
          if (unmatched is List && unmatched.isNotEmpty)
            '⚠ ${unmatched.length} unmatched line(s)',
          if (warnings is List && warnings.isNotEmpty)
            'ℹ ${warnings.first}',
        ];
        setState(() => _ocrSummaryById[submissionId] = lines.join('\n'));
        showScrimSnackBar(context, 'OCR matched ${rows.length} team(s).');
      } else {
        final msg = (unmatched is List && unmatched.isNotEmpty)
            ? 'OCR found ${unmatched.length} line(s), none matched roster IGNs.'
            : 'OCR finished, no teams matched.';
        showScrimSnackBar(context, msg, isError: true);
      }
    } catch (_) {
      if (!mounted) return;
      showScrimSnackBar(context, 'OCR scan failed.', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openImageViewer(String url) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(12),
        child: Stack(
          children: [
            InteractiveViewer(
              child: Image.network(
                url,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Failed to load image',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                onPressed: () => Navigator.of(ctx).pop(),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;
    final matchTitle =
        widget.match.name ?? 'Match #${widget.match.matchNumber ?? widget.match.id}';

    return Column(
      children: [
        const ScrimSheetHandle(),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm + 4,
            AppSpacing.sm,
            AppSpacing.sm + 2,
          ),
          child: Row(
            children: [
              const Icon(Icons.fact_check_outlined, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$matchTitle Proofs',
                      style: AppTextStyles.titleMedium,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Text(
                      'Review submitted screenshots & run OCR',
                      style: AppTextStyles.bodySmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
        ),
        const Divider(color: AppColors.divider, height: 1),
        Expanded(
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                )
              : _error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        child: ScrimErrorBanner(message: _error!),
                      ),
                    )
                  : _proofs.isEmpty
                      ? const Center(
                          child: Text(
                            'No proof submissions for this match yet.',
                            style: AppTextStyles.bodyMedium,
                          ),
                        )
                      : ListView.builder(
                          padding: EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            AppSpacing.md,
                            AppSpacing.md,
                            bottomSafe + AppSpacing.lg,
                          ),
                          itemCount: _proofs.length,
                          itemBuilder: (_, i) {
                            final p = _proofs[i];
                            final id = (p['id'] as num?)?.toInt() ?? 0;
                            final status =
                                (p['status'] ?? 'pending').toString();
                            final team = p['team'] is Map
                                ? Map<String, dynamic>.from(p['team'] as Map)
                                : const <String, dynamic>{};
                            final images = p['images'] is List
                                ? (p['images'] as List)
                                    .whereType<Map>()
                                    .map((e) => (e['url'] ?? '').toString())
                                    .where((u) => u.isNotEmpty)
                                    .toList()
                                : <String>[];
                            final sColor = switch (status.toLowerCase()) {
                              'approved' => AppColors.success,
                              'rejected' => AppColors.error,
                              _ => AppColors.warning,
                            };

                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.cardBackground,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.md),
                                border: Border.all(color: AppColors.cardBorder),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          (team['name'] ?? 'Team').toString(),
                                          style:
                                              AppTextStyles.bodyMedium.copyWith(
                                            color: AppColors.textPrimary,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      ScrimStatusPill(
                                        label: status.toUpperCase(),
                                        color: sColor,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      if (p['claimed_rank'] != null)
                                        ScrimMetaChip(
                                          icon: Icons.emoji_events_outlined,
                                          label: 'Rank #${p['claimed_rank']}',
                                          color: AppColors.accent,
                                        ),
                                      if (p['claimed_kills'] != null)
                                        ScrimMetaChip(
                                          icon: Icons.gps_fixed_rounded,
                                          label: '${p['claimed_kills']} Kills',
                                          color: AppColors.primary,
                                        ),
                                    ],
                                  ),
                                  if (p['reason'] != null &&
                                      p['reason'].toString().isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      p['reason'].toString(),
                                      style: AppTextStyles.bodySmall,
                                    ),
                                  ],
                                  if (images.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    SizedBox(
                                      height: 86,
                                      child: ListView.separated(
                                        scrollDirection: Axis.horizontal,
                                        itemCount: images.length,
                                        separatorBuilder: (_, __) =>
                                            const SizedBox(width: 8),
                                        itemBuilder: (_, imgIdx) =>
                                            GestureDetector(
                                          onTap: () =>
                                              _openImageViewer(images[imgIdx]),
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              AppRadius.sm,
                                            ),
                                            child: Image.network(
                                              images[imgIdx],
                                              width: 112,
                                              height: 86,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, __, ___) =>
                                                  Container(
                                                width: 112,
                                                color: AppColors.surface,
                                                alignment: Alignment.center,
                                                child: const Icon(
                                                  Icons.broken_image_outlined,
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                  if (_ocrSummaryById.containsKey(id)) ...[
                                    const SizedBox(height: 8),
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: AppColors.surface,
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.sm,
                                        ),
                                        border: Border.all(
                                          color: AppColors.accent
                                              .withValues(alpha: 0.4),
                                        ),
                                      ),
                                      child: Text(
                                        'OCR Preview:\n${_ocrSummaryById[id]}',
                                        style: AppTextStyles.bodySmall.copyWith(
                                          color: AppColors.accent,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      if (images.isNotEmpty)
                                        OutlinedButton.icon(
                                          onPressed:
                                              _busy ? null : () => _runOcr(id),
                                          icon: const Icon(
                                            Icons.document_scanner_outlined,
                                            size: 15,
                                            color: AppColors.accent,
                                          ),
                                          label: Text(
                                            'Scan OCR',
                                            style: AppTextStyles.bodySmall
                                                .copyWith(
                                              color: AppColors.accent,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      OutlinedButton.icon(
                                        onPressed: _busy
                                            ? null
                                            : () => _review(id, 'rejected'),
                                        icon: const Icon(
                                          Icons.close_rounded,
                                          size: 15,
                                          color: AppColors.error,
                                        ),
                                        label: Text(
                                          'Reject',
                                          style:
                                              AppTextStyles.bodySmall.copyWith(
                                            color: AppColors.error,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      ElevatedButton.icon(
                                        onPressed: _busy
                                            ? null
                                            : () => _review(id, 'approved'),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.success,
                                          foregroundColor:
                                              AppColors.textPrimary,
                                        ),
                                        icon: const Icon(
                                          Icons.check_rounded,
                                          size: 15,
                                        ),
                                        label: const Text('Approve'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
        ),
      ],
    );
  }
}

// ============================================================================
// 3. SCRIM POLLS SHEET
// ============================================================================

Future<void> showScrimPollsSheet(
  BuildContext context, {
  required int seriesId,
  required String seriesName,
  List<OrgScrimSessionEntity> sessions = const [],
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.9,
      child: _ScrimPollsSheetBody(
        seriesId: seriesId,
        seriesName: seriesName,
        sessions: sessions,
      ),
    ),
  );
}

class _ScrimPollsSheetBody extends ConsumerStatefulWidget {
  const _ScrimPollsSheetBody({
    required this.seriesId,
    required this.seriesName,
    this.sessions = const [],
  });

  final int seriesId;
  final String seriesName;
  final List<OrgScrimSessionEntity> sessions;

  @override
  ConsumerState<_ScrimPollsSheetBody> createState() =>
      _ScrimPollsSheetBodyState();
}

class _ScrimPollsSheetBodyState extends ConsumerState<_ScrimPollsSheetBody> {
  Future<void> _openCreatePoll() async {
    final res = await showDialog<ScrimActionResult>(
      context: context,
      builder: (_) => _CreatePollDialog(
        seriesId: widget.seriesId,
        sessions: widget.sessions,
      ),
    );
    if (!mounted || res == null) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
  }

  Future<void> _toggleStatus(OrgScrimPollEntity poll) async {
    final next = poll.isActive ? 'closed' : 'active';
    final res = await ref
        .read(organizerScrimControllerProvider.notifier)
        .togglePollStatus(widget.seriesId, pollId: poll.id, status: next);
    if (!mounted) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
  }

  Future<void> _deletePoll(OrgScrimPollEntity poll) async {
    final ok = await showScrimConfirmDialog(
      context,
      title: 'Delete Poll?',
      message: 'Remove "${poll.title}" and all its votes permanently?',
      confirmLabel: 'Delete',
    );
    if (!ok || !mounted) return;
    final res = await ref
        .read(organizerScrimControllerProvider.notifier)
        .deletePoll(widget.seriesId, pollId: poll.id);
    if (!mounted) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(organizerScrimControllerProvider);
    final polls = state.polls;
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;

    return Column(
      children: [
        const ScrimSheetHandle(),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm + 4,
            AppSpacing.sm,
            AppSpacing.sm + 2,
          ),
          child: Row(
            children: [
              const Icon(Icons.poll_rounded, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Polls (${polls.length})',
                      style: AppTextStyles.titleMedium,
                    ),
                    Text(
                      widget.seriesName,
                      style: AppTextStyles.bodySmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: state.isMutating ? null : _openCreatePoll,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.textPrimary,
                ),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('New Poll'),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
        ),
        const Divider(color: AppColors.divider, height: 1),
        Expanded(
          child: polls.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.poll_outlined,
                          size: 40,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'No polls yet. Create one for map votes, timings, or MVP picks.',
                          style: AppTextStyles.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.md,
                    bottomSafe + AppSpacing.lg,
                  ),
                  itemCount: polls.length,
                  itemBuilder: (_, i) {
                    final poll = polls[i];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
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
                                  poll.title,
                                  style: AppTextStyles.titleMedium
                                      .copyWith(fontSize: 15),
                                ),
                              ),
                              ScrimStatusPill(
                                label: poll.status.toUpperCase(),
                                color: poll.isActive
                                    ? AppColors.success
                                    : AppColors.textSecondary,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              if (poll.scopeLabel != null)
                                ScrimMetaChip(
                                  icon: Icons.layers_outlined,
                                  label: poll.scopeLabel!,
                                ),
                              ScrimMetaChip(
                                icon: Icons.how_to_vote_outlined,
                                label: '${poll.totalVotes} votes',
                                color: AppColors.accent,
                              ),
                              ScrimMetaChip(
                                icon: Icons.public_rounded,
                                label: poll.voterScope,
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ...poll.options.map(
                            (opt) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          opt.label,
                                          style:
                                              AppTextStyles.bodySmall.copyWith(
                                            color: AppColors.textPrimary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '${opt.votesCount} (${opt.percentage.toStringAsFixed(0)}%)',
                                        style: AppTextStyles.bodySmall.copyWith(
                                          color: AppColors.accent,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  ClipRRect(
                                    borderRadius:
                                        BorderRadius.circular(AppRadius.full),
                                    child: LinearProgressIndicator(
                                      value: (opt.percentage / 100)
                                          .clamp(0.0, 1.0),
                                      minHeight: 6,
                                      backgroundColor: AppColors.surface,
                                      valueColor:
                                          const AlwaysStoppedAnimation<Color>(
                                        AppColors.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Divider(color: AppColors.divider, height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton.icon(
                                onPressed: state.isMutating
                                    ? null
                                    : () => _toggleStatus(poll),
                                icon: Icon(
                                  poll.isActive
                                      ? Icons.lock_outline_rounded
                                      : Icons.lock_open_rounded,
                                  size: 15,
                                  color: poll.isActive
                                      ? AppColors.warning
                                      : AppColors.success,
                                ),
                                label: Text(
                                  poll.isActive ? 'Close Poll' : 'Reopen',
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: poll.isActive
                                        ? AppColors.warning
                                        : AppColors.success,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              TextButton.icon(
                                onPressed: state.isMutating
                                    ? null
                                    : () => _deletePoll(poll),
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 15,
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
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _CreatePollDialog extends ConsumerStatefulWidget {
  const _CreatePollDialog({required this.seriesId, required this.sessions});

  final int seriesId;
  final List<OrgScrimSessionEntity> sessions;

  @override
  ConsumerState<_CreatePollDialog> createState() => _CreatePollDialogState();
}

class _CreatePollDialogState extends ConsumerState<_CreatePollDialog> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final List<TextEditingController> _optionCtrls = [
    TextEditingController(),
    TextEditingController(),
  ];
  String _scope = 'scrim_series';
  int? _sessionId;
  String _voterScope = 'public';
  bool _allowMultiple = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    for (final c in _optionCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final title = _titleCtrl.text.trim();
    final options =
        _optionCtrls.map((c) => c.text.trim()).where((s) => s.isNotEmpty).toList();
    if (title.length < 3) {
      setState(() => _error = 'Enter a poll question (min 3 characters).');
      return;
    }
    if (options.length < 2) {
      setState(() => _error = 'Add at least 2 options.');
      return;
    }
    if (_scope == 'scrim_session' && _sessionId == null) {
      setState(() => _error = 'Select a slot for this poll.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    final res = await ref
        .read(organizerScrimControllerProvider.notifier)
        .createPoll(
          widget.seriesId,
          title: title,
          description: _descCtrl.text.trim(),
          scope: _scope,
          voterScope: _voterScope,
          allowMultiple: _allowMultiple,
          scrimSessionId: _sessionId,
          options: options,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    if (res.ok) {
      Navigator.of(context).pop(res);
    } else {
      setState(() => _error = res.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.cardBackground,
      title: const Text('Create Poll', style: AppTextStyles.titleMedium),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error != null) ...[
                ScrimErrorBanner(message: _error!),
                const SizedBox(height: 10),
              ],
              TextField(
                controller: _titleCtrl,
                maxLength: 160,
                decoration: const InputDecoration(
                  labelText: 'Question / Title *',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _descCtrl,
                maxLength: 500,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                ),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _scope,
                decoration: const InputDecoration(labelText: 'Scope'),
                items: const [
                  DropdownMenuItem(
                    value: 'scrim_series',
                    child: Text('Overall Series'),
                  ),
                  DropdownMenuItem(
                    value: 'scrim_session',
                    child: Text('Specific Slot'),
                  ),
                ],
                onChanged: (v) => setState(() => _scope = v ?? 'scrim_series'),
              ),
              if (_scope == 'scrim_session' && widget.sessions.isNotEmpty) ...[
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  initialValue: _sessionId,
                  decoration: const InputDecoration(labelText: 'Select Slot'),
                  items: widget.sessions
                      .map(
                        (s) => DropdownMenuItem(
                          value: s.id,
                          child: Text(s.slotLabel ?? 'Slot #${s.id}'),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _sessionId = v),
                ),
              ],
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _voterScope,
                decoration: const InputDecoration(labelText: 'Who can vote?'),
                items: const [
                  DropdownMenuItem(value: 'public', child: Text('Public')),
                  DropdownMenuItem(
                    value: 'participants',
                    child: Text('Participants Only'),
                  ),
                ],
                onChanged: (v) => setState(() => _voterScope = v ?? 'public'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _allowMultiple,
                activeThumbColor: AppColors.primary,
                onChanged: (v) => setState(() => _allowMultiple = v),
                title: const Text(
                  'Allow multiple selections',
                  style: AppTextStyles.bodySmall,
                ),
              ),
              const SizedBox(height: 6),
              const Text('Options', style: AppTextStyles.labelLarge),
              const SizedBox(height: 6),
              ..._optionCtrls.asMap().entries.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: entry.value,
                          decoration: InputDecoration(
                            labelText: 'Option ${entry.key + 1}',
                            isDense: true,
                          ),
                        ),
                      ),
                      if (_optionCtrls.length > 2)
                        IconButton(
                          onPressed: () => setState(() {
                            _optionCtrls.removeAt(entry.key).dispose();
                          }),
                          icon: const Icon(
                            Icons.remove_circle_outline,
                            color: AppColors.error,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () =>
                    setState(() => _optionCtrls.add(TextEditingController())),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Add Option'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _saving ? null : _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.textPrimary,
          ),
          child: Text(_saving ? 'Creating...' : 'Create Poll'),
        ),
      ],
    );
  }
}

// ============================================================================
// 4. CSV / EXCEL TEAM EXPORT, TEMPLATE & BULK PASTE IMPORT
// ============================================================================

Future<void> showScrimTeamCsvSheet(
  BuildContext context, {
  required int seriesId,
  required OrgScrimSessionEntity session,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.85,
      child: _ScrimTeamCsvSheetBody(seriesId: seriesId, session: session),
    ),
  );
}

class _ScrimTeamCsvSheetBody extends ConsumerStatefulWidget {
  const _ScrimTeamCsvSheetBody({
    required this.seriesId,
    required this.session,
  });

  final int seriesId;
  final OrgScrimSessionEntity session;

  @override
  ConsumerState<_ScrimTeamCsvSheetBody> createState() =>
      _ScrimTeamCsvSheetBodyState();
}

class _ScrimTeamCsvSheetBodyState
    extends ConsumerState<_ScrimTeamCsvSheetBody> {
  final _csvCtrl = TextEditingController();
  bool _busy = false;
  String? _statusMsg;
  bool _isError = false;

  @override
  void dispose() {
    _csvCtrl.dispose();
    super.dispose();
  }

  Future<void> _downloadAndShare(String endpoint, String fileName) async {
    setState(() {
      _busy = true;
      _statusMsg = null;
    });
    try {
      final bytes = await ref
          .read(organizerScrimControllerProvider.notifier)
          .downloadExcelBytes(endpoint);
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$fileName');
      await file.writeAsBytes(bytes, flush: true);
      await Share.shareXFiles([XFile(file.path)], text: fileName);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _isError = false;
        _statusMsg = 'Exported $fileName successfully.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _isError = true;
        _statusMsg = 'Could not export file. Please try again.';
      });
    }
  }

  Future<void> _importPastedCsv() async {
    final lines = _csvCtrl.text
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    if (lines.isEmpty) {
      setState(() {
        _isError = true;
        _statusMsg = 'Paste at least one team row first.';
      });
      return;
    }

    setState(() {
      _busy = true;
      _statusMsg = null;
    });

    int okCount = 0;
    int failCount = 0;
    final notifier = ref.read(organizerScrimControllerProvider.notifier);

    for (final line in lines) {
      final parts = line.split(',').map((e) => e.trim()).toList();
      final name = parts.isNotEmpty ? parts[0] : '';
      if (name.isEmpty) continue;
      final tag = parts.length > 1 && parts[1].isNotEmpty ? parts[1] : null;
      final res = await notifier.registerTeam(
        widget.seriesId,
        widget.session.id,
        name: name,
        shortName: tag,
      );
      if (res.ok) {
        okCount++;
      } else {
        failCount++;
      }
    }

    if (!mounted) return;
    setState(() {
      _busy = false;
      _isError = okCount == 0;
      _statusMsg =
          'Imported $okCount team(s)${failCount > 0 ? ', $failCount failed' : ''}.';
    });
    if (okCount > 0) _csvCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        bottomSafe + AppSpacing.xl,
      ),
      children: [
        const ScrimSheetHandle(),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            const Icon(Icons.table_chart_outlined, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Import / Export Teams',
                    style: AppTextStyles.titleMedium,
                  ),
                  Text(
                    widget.session.slotLabel ?? 'Slot #${widget.session.id}',
                    style: AppTextStyles.bodySmall,
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
        const Divider(color: AppColors.divider, height: 24),
        if (_statusMsg != null) ...[
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: (_isError ? AppColors.error : AppColors.success)
                  .withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(AppRadius.sm),
              border: Border.all(
                color: (_isError ? AppColors.error : AppColors.success)
                    .withValues(alpha: 0.45),
              ),
            ),
            child: Text(
              _statusMsg!,
              style: AppTextStyles.bodySmall.copyWith(
                color: _isError ? AppColors.error : AppColors.success,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _busy
                    ? null
                    : () => _downloadAndShare(
                          ApiConstants.organizerScrimsTeamImportTemplate(
                            widget.seriesId,
                          ),
                          'scrim-template-${widget.seriesId}.xlsx',
                        ),
                icon: const Icon(Icons.download_rounded, size: 16),
                label: const Text('Template .xlsx'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _busy
                    ? null
                    : () => _downloadAndShare(
                          ApiConstants.organizerScrimsSessionTeamsExport(
                            widget.session.id,
                          ),
                          'slot-${widget.session.id}-teams.xlsx',
                        ),
                icon: const Icon(Icons.file_upload_outlined, size: 16),
                label: const Text('Export .xlsx'),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        const Text('Quick Bulk Paste (CSV)', style: AppTextStyles.labelLarge),
        const SizedBox(height: 4),
        const Text(
          'One team per line: Team Name, TAG (tag optional)',
          style: AppTextStyles.bodySmall,
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _csvCtrl,
          maxLines: 6,
          decoration: const InputDecoration(
            hintText: 'Team Soul, SOUL\nGodLike Esports, GODL\nTeam XSpark, TX',
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ElevatedButton.icon(
          onPressed: _busy ? null : _importPastedCsv,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.textPrimary,
            padding: const EdgeInsets.symmetric(vertical: 12),
          ),
          icon: _busy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.upload_rounded, size: 18),
          label: Text(_busy ? 'Working...' : 'Import Pasted Teams'),
        ),
      ],
    );
  }
}
