import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/organizer_scrim_entity.dart';
import '../controller/organizer_scrim_controller.dart';

class OrganizerScrimDetailPage extends ConsumerStatefulWidget {
  const OrganizerScrimDetailPage({super.key, required this.seriesId});
  final int seriesId;

  @override
  ConsumerState<OrganizerScrimDetailPage> createState() =>
      _OrganizerScrimDetailPageState();
}

class _OrganizerScrimDetailPageState
    extends ConsumerState<OrganizerScrimDetailPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref
          .read(organizerScrimControllerProvider.notifier)
          .fetchSeriesDetail(
            widget.seriesId,
            date: OrganizerScrimController.todayIso(),
          ),
    );
  }

  void _snack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textPrimary),
        ),
        backgroundColor: isError ? AppColors.error : AppColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String _fmtDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _pickDate(String? current) async {
    final now = DateTime.now();
    final initial = current != null ? (DateTime.tryParse(current) ?? now) : now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now.subtract(const Duration(days: 30)),
      lastDate: now.add(const Duration(days: 90)),
    );
    if (picked == null || !mounted) return;
    ref
        .read(organizerScrimControllerProvider.notifier)
        .fetchSeriesDetail(widget.seriesId, date: _fmtDate(picked));
  }

  Future<void> _showPublishRoomSheet(
    OrgScrimSessionEntity session,
    OrgScrimMatchEntity match,
  ) async {
    final idCtrl = TextEditingController(text: match.roomId ?? '');
    final passCtrl = TextEditingController(text: match.roomPassword ?? '');
    bool publishNow = true;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Room • ${match.name ?? 'Match #${match.matchNumber ?? match.id}'}',
                  style: AppTextStyles.titleMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: idCtrl,
                  style: AppTextStyles.titleMedium,
                  decoration: const InputDecoration(labelText: 'Room ID'),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: passCtrl,
                  style: AppTextStyles.titleMedium,
                  decoration: const InputDecoration(labelText: 'Password'),
                ),
                SwitchListTile(
                  value: publishNow,
                  onChanged: (v) => setSheet(() => publishNow = v),
                  activeColor: AppColors.primary,
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Publish to confirmed teams',
                    style: AppTextStyles.bodyMedium,
                  ),
                ),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.of(ctx).pop();
                    final (ok, msg) = await ref
                        .read(organizerScrimControllerProvider.notifier)
                        .publishRoom(
                          widget.seriesId,
                          session.id,
                          matchId: match.id,
                          roomId: idCtrl.text,
                          roomPassword: passCtrl.text,
                          publish: publishNow,
                        );
                    if (!mounted) return;
                    _snack(msg, isError: !ok);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                  ),
                  child: const Text('Save Room', style: AppTextStyles.labelLarge),
                ),
              ],
            ),
          );
        },
      ),
    );
    idCtrl.dispose();
    passCtrl.dispose();
  }

  Future<void> _showAddTeamSheet(OrgScrimSessionEntity session) async {
    final nameCtrl = TextEditingController();
    final tagCtrl = TextEditingController();
    final countryCtrl = TextEditingController();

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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Add Team Manually', style: AppTextStyles.titleMedium),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: nameCtrl,
                maxLength: 40,
                style: AppTextStyles.titleMedium,
                decoration: const InputDecoration(labelText: 'Team Name *'),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: tagCtrl,
                      maxLength: 6,
                      style: AppTextStyles.titleMedium,
                      decoration: const InputDecoration(labelText: 'Tag'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: TextField(
                      controller: countryCtrl,
                      maxLength: 3,
                      style: AppTextStyles.titleMedium,
                      decoration: const InputDecoration(labelText: 'Country'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              ElevatedButton(
                onPressed: () async {
                  if (nameCtrl.text.trim().isEmpty) return;
                  Navigator.of(ctx).pop();
                  final (ok, msg) = await ref
                      .read(organizerScrimControllerProvider.notifier)
                      .registerTeam(
                        widget.seriesId,
                        session.id,
                        name: nameCtrl.text,
                        shortName: tagCtrl.text,
                        country: countryCtrl.text,
                      );
                  if (!mounted) return;
                  _snack(msg, isError: !ok);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                ),
                child: const Text('Register & Confirm',
                    style: AppTextStyles.labelLarge),
              ),
            ],
          ),
        );
      },
    );
    nameCtrl.dispose();
    tagCtrl.dispose();
    countryCtrl.dispose();
  }

  Future<void> _showAddMatchSheet(OrgScrimSessionEntity session) async {
    final nameCtrl = TextEditingController();
    final mapCtrl = TextEditingController();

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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Add Match', style: AppTextStyles.titleMedium),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: nameCtrl,
                style: AppTextStyles.titleMedium,
                decoration: const InputDecoration(
                  labelText: 'Match Name (optional)',
                  hintText: 'e.g. Match 1',
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: mapCtrl,
                style: AppTextStyles.titleMedium,
                decoration: const InputDecoration(
                  labelText: 'Map (optional)',
                  hintText: 'e.g. Erangel',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              ElevatedButton(
                onPressed: () async {
                  Navigator.of(ctx).pop();
                  final (ok, msg) = await ref
                      .read(organizerScrimControllerProvider.notifier)
                      .createMatch(
                        widget.seriesId,
                        session.id,
                        name: nameCtrl.text,
                        map: mapCtrl.text,
                      );
                  if (!mounted) return;
                  _snack(msg, isError: !ok);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                ),
                child: const Text('Add Match', style: AppTextStyles.labelLarge),
              ),
            ],
          ),
        );
      },
    );
    nameCtrl.dispose();
    mapCtrl.dispose();
  }

  Future<void> _rejectBookingDialog(int bookingId, String teamName) async {
    final ctrl = TextEditingController();
    final reason = await showDialog<String?>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: const BorderSide(color: AppColors.cardBorder),
        ),
        title: Text('Reject $teamName?', style: AppTextStyles.titleMedium),
        content: TextField(
          controller: ctrl,
          maxLines: 2,
          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textPrimary),
          decoration: const InputDecoration(labelText: 'Reason (optional)'),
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
    ctrl.dispose();
    if (reason == null || !mounted) return;

    final (ok, msg) = await ref
        .read(organizerScrimControllerProvider.notifier)
        .rejectBooking(widget.seriesId, bookingId, reason: reason);
    if (!mounted) return;
    _snack(msg, isError: !ok);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(organizerScrimControllerProvider);
    final notifier = ref.read(organizerScrimControllerProvider.notifier);
    final series = state.selectedSeries;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Text(
          series?.name ?? 'Scrim Series',
          style: AppTextStyles.titleMedium,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            onPressed: () => _pickDate(state.selectedDate),
            icon: const Icon(Icons.calendar_month_rounded,
                color: AppColors.primary),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: state.isDetailLoading && series == null
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : RefreshIndicator(
                onRefresh: () => notifier.fetchSeriesDetail(widget.seriesId),
                color: AppColors.primary,
                backgroundColor: AppColors.cardBackground,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  children: [
                    if (series != null) _buildSeriesControls(series, state),
                    const SizedBox(height: AppSpacing.md),
                    _buildDateChips(state, notifier),
                    const SizedBox(height: AppSpacing.md),
                    if (state.isDetailLoading)
                      const Padding(
                        padding: EdgeInsets.all(AppSpacing.lg),
                        child: Center(
                          child: CircularProgressIndicator(
                              color: AppColors.primary),
                        ),
                      )
                    else if (state.sessions.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        decoration: BoxDecoration(
                          color: AppColors.cardBackground,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: const Text(
                          'No sessions scheduled for this date. Tap "Generate 14d" to create upcoming sessions.',
                          style: AppTextStyles.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                      )
                    else
                      ...state.sessions
                          .map((s) => _buildSessionCard(s, state.isMutating)),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildSeriesControls(
    OrgScrimSeriesEntity series,
    OrganizerScrimState state,
  ) {
    final notifier = ref.read(organizerScrimControllerProvider.notifier);
    final isActive = series.status == 'active';
    final isClosed = series.status == 'closed';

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
              Expanded(
                child: Text(
                  [
                    if (series.gameName != null) series.gameName!,
                    series.mode.toUpperCase(),
                    '${series.maxTeamsPerSlot} teams/slot',
                  ].join(' • '),
                  style: AppTextStyles.bodySmall,
                ),
              ),
              _Tag(
                label: series.status.toUpperCase(),
                color: isActive ? AppColors.success : AppColors.warning,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm + 2),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (!isActive && !isClosed)
                ElevatedButton(
                  onPressed: state.isMutating
                      ? null
                      : () async {
                          final (ok, msg) = await notifier.changeStatus(
                            series.id,
                            ApiConstants.organizerScrimsActivate,
                            'activated',
                          );
                          if (!mounted) return;
                          _snack(msg, isError: !ok);
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                  ),
                  child: Text(
                    'Activate',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              if (isActive)
                OutlinedButton(
                  onPressed: state.isMutating
                      ? null
                      : () async {
                          final (ok, msg) = await notifier.changeStatus(
                            series.id,
                            ApiConstants.organizerScrimsPause,
                            'paused',
                          );
                          if (!mounted) return;
                          _snack(msg, isError: !ok);
                        },
                  child: const Text('Pause', style: AppTextStyles.bodySmall),
                ),
              if (!isClosed)
                OutlinedButton.icon(
                  onPressed: state.isMutating
                      ? null
                      : () async {
                          final (ok, msg) =
                              await notifier.generateSessions(series.id);
                          if (!mounted) return;
                          _snack(msg, isError: !ok);
                        },
                  icon: const Icon(Icons.auto_awesome_rounded,
                      size: 14, color: AppColors.primary),
                  label: const Text('Generate 14d',
                      style: AppTextStyles.bodySmall),
                ),
              if (!isClosed)
                TextButton(
                  onPressed: state.isMutating
                      ? null
                      : () async {
                          final (ok, msg) = await notifier.changeStatus(
                            series.id,
                            ApiConstants.organizerScrimsClose,
                            'closed',
                          );
                          if (!mounted) return;
                          _snack(msg, isError: !ok);
                        },
                  child: Text(
                    'Close Series',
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
  }

  Widget _buildDateChips(
    OrganizerScrimState state,
    OrganizerScrimController notifier,
  ) {
    final now = DateTime.now();
    final defaults = List.generate(
      4,
      (i) => _fmtDate(DateTime(now.year, now.month, now.day).add(Duration(days: i))),
    );
    final allDates = <String>{...defaults, ...state.sessionDates}.toList()..sort();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: allDates.map((d) {
          final selected = state.selectedDate == d;
          return Padding(
            padding: const EdgeInsets.only(right: AppSpacing.xs + 2),
            child: GestureDetector(
              onTap: () => notifier.fetchSeriesDetail(widget.seriesId, date: d),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primary.withValues(alpha: 0.18)
                      : AppColors.cardBackground,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  border: Border.all(
                    color: selected ? AppColors.primary : AppColors.cardBorder,
                  ),
                ),
                child: Text(
                  d == defaults.first
                      ? 'Today'
                      : (d == defaults[1] ? 'Tomorrow' : d),
                  style: AppTextStyles.bodySmall.copyWith(
                    color:
                        selected ? AppColors.primary : AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSessionCard(OrgScrimSessionEntity s, bool isMutating) {
    final notifier = ref.read(organizerScrimControllerProvider.notifier);
    final isLocked = s.status == 'locked';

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
                  s.slotLabel ?? 'Session #${s.id}',
                  style: AppTextStyles.titleMedium,
                ),
              ),
              _Tag(
                label: s.status.toUpperCase(),
                color: isLocked ? AppColors.warning : AppColors.success,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${s.confirmedCount} confirmed • ${s.pendingCount} pending • Cap ${s.capacity}',
            style: AppTextStyles.bodySmall,
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (s.status == 'open')
                OutlinedButton.icon(
                  onPressed: isMutating
                      ? null
                      : () async {
                          final (ok, msg) = await notifier.lockSession(
                              widget.seriesId, s.id);
                          if (!mounted) return;
                          _snack(msg, isError: !ok);
                        },
                  icon: const Icon(Icons.lock_outline_rounded, size: 14),
                  label: const Text('Lock & Prep',
                      style: AppTextStyles.bodySmall),
                )
              else if (isLocked)
                OutlinedButton.icon(
                  onPressed: isMutating
                      ? null
                      : () async {
                          final (ok, msg) = await notifier.unlockSession(
                              widget.seriesId, s.id);
                          if (!mounted) return;
                          _snack(msg, isError: !ok);
                        },
                  icon: const Icon(Icons.lock_open_rounded, size: 14),
                  label: const Text('Unlock', style: AppTextStyles.bodySmall),
                ),
              OutlinedButton.icon(
                onPressed: isMutating ? null : () => _showAddTeamSheet(s),
                icon: const Icon(Icons.group_add_outlined, size: 14),
                label: const Text('Add Team', style: AppTextStyles.bodySmall),
              ),
              OutlinedButton.icon(
                onPressed: isMutating ? null : () => _showAddMatchSheet(s),
                icon: const Icon(Icons.add_rounded, size: 14),
                label: const Text('Add Match', style: AppTextStyles.bodySmall),
              ),
            ],
          ),
          if (s.matches.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            const Text('Matches & Room', style: AppTextStyles.bodySmall),
            const SizedBox(height: 6),
            ...s.matches.map(
              (m) => Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.all(AppSpacing.sm + 2),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.name ?? 'Match #${m.matchNumber ?? m.id}',
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (m.roomId != null)
                            GestureDetector(
                              onTap: () {
                                Clipboard.setData(
                                  ClipboardData(
                                    text:
                                        'ID: ${m.roomId} | Pass: ${m.roomPassword ?? ''}',
                                  ),
                                );
                                _snack('Room copied');
                              },
                              child: Text(
                                'ID: ${m.roomId} • Pass: ${m.roomPassword ?? '-'}',
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: m.roomPublished
                                      ? AppColors.success
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _showPublishRoomSheet(s, m),
                      icon: const Icon(Icons.vpn_key_rounded,
                          size: 14, color: AppColors.primary),
                      label: Text(
                        m.roomPublished ? 'Edit' : 'Room',
                        style: AppTextStyles.link,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (s.bookings.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            const Text('Bookings', style: AppTextStyles.bodySmall),
            const SizedBox(height: 6),
            ...s.bookings.map(
              (b) => Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.all(AppSpacing.sm + 2),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            b.slot != null
                                ? '#${b.slot} • ${b.teamName ?? 'Team'}'
                                : (b.teamName ?? 'Team'),
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            [
                              if (b.referenceCode != null) b.referenceCode!,
                              b.status.toUpperCase(),
                            ].join(' • '),
                            style: AppTextStyles.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    if (b.status == 'pending' || b.status == 'waitlisted') ...[
                      IconButton(
                        onPressed: isMutating
                            ? null
                            : () => _rejectBookingDialog(
                                b.id, b.teamName ?? 'Team'),
                        icon: const Icon(Icons.close_rounded,
                            color: AppColors.error, size: 20),
                        visualDensity: VisualDensity.compact,
                      ),
                      IconButton(
                        onPressed: isMutating
                            ? null
                            : () async {
                                final (ok, msg) = await notifier.approveBooking(
                                  widget.seriesId,
                                  b.id,
                                );
                                if (!mounted) return;
                                _snack(msg, isError: !ok);
                              },
                        icon: const Icon(Icons.check_rounded,
                            color: AppColors.success, size: 20),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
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
        ),
      ),
    );
  }
}
