import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/api/api_constants.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../template_renderer/data/saved_poster_store.dart';
import '../../../tournament/domain/entities/tournament_entity.dart';
import '../../domain/organizer_scrim_entity.dart';
import '../controller/organizer_scrim_controller.dart';
import '../widgets/create_scrim_series_sheet.dart';
import '../widgets/scrim_detail_sheets.dart';
import '../widgets/scrim_management_sheets.dart';
import '../widgets/scrim_p1_sheets.dart';
import '../widgets/scrim_point_system_sheet.dart';
import '../widgets/scrim_ui_helpers.dart';
import 'organizer_scrim_slot_page.dart';

class OrganizerScrimDetailPage extends ConsumerStatefulWidget {
  const OrganizerScrimDetailPage({super.key, required this.seriesId});
  final int seriesId;

  @override
  ConsumerState<OrganizerScrimDetailPage> createState() =>
      _OrganizerScrimDetailPageState();
}

class _OrganizerScrimDetailPageState
    extends ConsumerState<OrganizerScrimDetailPage> {
  bool _descExpanded = false;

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

  Future<void> _pickDate(String? current) async {
    final now = DateTime.now();
    final initial = current != null ? (DateTime.tryParse(current) ?? now) : now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now.subtract(const Duration(days: 60)),
      lastDate: now.add(const Duration(days: 120)),
    );
    if (picked == null || !mounted) return;
    ref.read(organizerScrimControllerProvider.notifier).fetchSeriesDetail(
          widget.seriesId,
          date: ScrimFormatters.formatIsoDate(picked),
        );
  }

  Future<void> _editSeries(OrgScrimSeriesEntity series) async {
    final res =
        await showEditScrimSeriesSheet(context, ref: ref, series: series);
    if (!mounted || res == null) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
  }

  Future<void> _changeStatus(
    OrgScrimSeriesEntity series,
    String endpoint,
    String label,
  ) async {
    final res = await ref
        .read(organizerScrimControllerProvider.notifier)
        .changeStatus(series.id, endpoint, label);
    if (!mounted) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
  }

  Future<void> _generateSessions(OrgScrimSeriesEntity series) async {
    final res = await showGenerateSessionsSheet(
      context,
      series: series,
      initialDate: ref.read(organizerScrimControllerProvider).selectedDate,
      onEditSlots: series.isClosed ? null : () => _editSeries(series),
    );
    if (!mounted || res == null) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
  }

  Future<void> _copyPublicLink(OrgScrimSeriesEntity series) async {
    if (series.slug == null || series.slug!.isEmpty) return;
    await Clipboard.setData(
      ClipboardData(text: 'https://tournax.in/scrims/${series.slug}'),
    );
    if (!mounted) return;
    showScrimSnackBar(context, 'Public scrim link copied!');
  }

  Future<void> _openPointSystem({
    int? sessionId,
    int? currentPointSystemId,
    String? label,
  }) async {
    final res = await showScrimPointSystemSheet(
      context,
      seriesId: widget.seriesId,
      sessionId: sessionId,
      currentPointSystemId: currentPointSystemId,
      contextLabel: label,
    );
    if (!mounted || res == null) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
  }

  Future<void> _openSavedPosters() => showSavedPostersSheet(
        context,
        title: 'Saved Posters',
      );

  Future<void> _openPendingInbox(OrgScrimSeriesEntity series) =>
      showPendingRequestsInboxSheet(
        context,
        seriesId: series.id,
        seriesName: series.name,
        onJumpToDate: (date) {
          ref
              .read(organizerScrimControllerProvider.notifier)
              .fetchSeriesDetail(series.id, date: date);
        },
      );

  Future<void> _openPolls(
    OrgScrimSeriesEntity series,
    OrganizerScrimState state,
  ) =>
      showScrimPollsSheet(
        context,
        seriesId: series.id,
        seriesName: series.name,
        sessions: state.sessions,
      );

  Future<void> _openSeriesStandings(OrgScrimSeriesEntity series) async {
    await showSeriesStandingsSheet(
      context,
      seriesId: series.id,
      seriesName: series.name,
      onOpenPoster: (items) {
        final tournament = TournamentEntity(
          id: series.tournamentId ?? series.id,
          name: series.name,
          slug: series.slug ?? 'scrim-${series.id}',
          mode: series.mode,
          tournamentType: 'scrims',
          status: series.status,
          maxTeams: series.maxTeamsPerSlot,
          maxPlayersPerTeam: series.maxPlayersPerTeam,
          description: series.description,
          startDate: series.startDate,
          endDate: series.endDate,
        );
        context.pushNamed(
          AppRoutes.leaderboardGenerator,
          extra: LeaderboardGeneratorArgs(
            tournament: tournament,
            args: LeaderboardArgs(
              tournament: tournament,
              type: LeaderboardType.tournament,
              id: series.tournamentId ?? series.id,
              name: '${series.name} Overall',
            ),
            items: items,
          ),
        );
      },
    );
  }

  void _openSlotWorkspace(OrgScrimSessionEntity session, {int initialTab = 0}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OrganizerScrimSlotPage(
          seriesId: widget.seriesId,
          sessionId: session.id,
          initialTab: initialTab,
        ),
      ),
    );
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
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              series?.name ?? 'Scrim Series',
              style: AppTextStyles.titleMedium,
              overflow: TextOverflow.ellipsis,
            ),
            if (series != null)
              Text(
                [
                  if (series.gameName != null) series.gameName!,
                  series.mode.toUpperCase(),
                  if (state.selectedDate != null)
                    ScrimFormatters.formatChipDate(state.selectedDate!),
                ].join(' • '),
                style: AppTextStyles.bodySmall.copyWith(fontSize: 11),
              ),
          ],
        ),
        actions: [
          if (series != null && !series.isClosed)
            IconButton(
              onPressed: state.isMutating ? null : () => _editSeries(series),
              tooltip: 'Edit series',
              icon: const Icon(Icons.edit_rounded, size: 20),
            ),
          IconButton(
            onPressed: () => _pickDate(state.selectedDate),
            tooltip: 'Pick date',
            icon: const Icon(
              Icons.calendar_month_rounded,
              color: AppColors.primary,
            ),
          ),
          if (series != null)
            PopupMenuButton<String>(
              color: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                side: const BorderSide(color: AppColors.cardBorder),
              ),
              onSelected: (val) {
                switch (val) {
                  case 'requests':
                    _openPendingInbox(series);
                  case 'polls':
                    _openPolls(series, state);
                  case 'saved_posters':
                    _openSavedPosters();
                  case 'standings':
                    _openSeriesStandings(series);
                  case 'points':
                    _openPointSystem(
                      currentPointSystemId: series.pointSystemId,
                      label: '${series.name} default scoring rules',
                    );
                  case 'copy_link':
                    _copyPublicLink(series);
                  case 'generate':
                    _generateSessions(series);
                  case 'activate':
                    _changeStatus(
                      series,
                      ApiConstants.organizerScrimsActivate,
                      'activated',
                    );
                  case 'pause':
                    _changeStatus(
                      series,
                      ApiConstants.organizerScrimsPause,
                      'paused',
                    );
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'requests',
                  child: _DetailMenuRow(
                    icon: Icons.inbox_rounded,
                    label: state.pendingRequestsCount > 0
                        ? 'Booking Requests (${state.pendingRequestsCount})'
                        : 'Booking Requests',
                    color: AppColors.warning,
                  ),
                ),
                PopupMenuItem(
                  value: 'polls',
                  child: _DetailMenuRow(
                    icon: Icons.poll_rounded,
                    label: state.polls.isNotEmpty
                        ? 'Polls (${state.polls.length})'
                        : 'Polls',
                    color: AppColors.accent,
                  ),
                ),
                const PopupMenuItem(
                  value: 'saved_posters',
                  child: _DetailMenuRow(
                    icon: Icons.collections_bookmark_outlined,
                    label: 'Saved Posters',
                  ),
                ),
                const PopupMenuItem(
                  value: 'standings',
                  child: _DetailMenuRow(
                    icon: Icons.emoji_events_rounded,
                    label: 'Overall Standings',
                    color: AppColors.primary,
                  ),
                ),
                const PopupMenuItem(
                  value: 'points',
                  child: _DetailMenuRow(
                    icon: Icons.calculate_rounded,
                    label: 'Point System',
                    color: AppColors.accent,
                  ),
                ),
                if (series.slug != null && series.slug!.isNotEmpty)
                  const PopupMenuItem(
                    value: 'copy_link',
                    child: _DetailMenuRow(
                      icon: Icons.link_rounded,
                      label: 'Copy Public Link',
                    ),
                  ),
                if (!series.isClosed)
                  const PopupMenuItem(
                    value: 'generate',
                    child: _DetailMenuRow(
                      icon: Icons.auto_awesome_rounded,
                      label: 'Generate 14d Lobbies',
                      color: AppColors.primary,
                    ),
                  ),
                if (!series.isActive && !series.isClosed)
                  const PopupMenuItem(
                    value: 'activate',
                    child: _DetailMenuRow(
                      icon: Icons.play_arrow_rounded,
                      label: 'Activate Series',
                      color: AppColors.success,
                    ),
                  ),
                if (series.isActive)
                  const PopupMenuItem(
                    value: 'pause',
                    child: _DetailMenuRow(
                      icon: Icons.pause_rounded,
                      label: 'Pause Series',
                      color: AppColors.warning,
                    ),
                  ),
              ],
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: state.isDetailLoading && series == null
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : state.detailErrorMessage != null && series == null
                ? _buildFullError(state.detailErrorMessage!, notifier)
                : RefreshIndicator(
                    onRefresh: () =>
                        notifier.fetchSeriesDetail(widget.seriesId),
                    color: AppColors.primary,
                    backgroundColor: AppColors.cardBackground,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.md,
                        AppSpacing.md,
                        AppSpacing.xxl,
                      ),
                      children: [
                        if (series != null) _buildHeroCard(series, state),
                        const SizedBox(height: AppSpacing.md),
                        _buildDateStrip(state, notifier),
                        const SizedBox(height: AppSpacing.md),
                        if (state.detailErrorMessage != null) ...[
                          ScrimErrorBanner(message: state.detailErrorMessage!),
                          const SizedBox(height: AppSpacing.sm),
                        ],
                        if (state.isDetailLoading)
                          const Padding(
                            padding: EdgeInsets.all(AppSpacing.xl),
                            child: Center(
                              child: CircularProgressIndicator(
                                color: AppColors.primary,
                              ),
                            ),
                          )
                        else if (state.sessions.isEmpty)
                          _buildEmptySessions(series, state.isMutating)
                        else
                          ...state.sessions.map(
                            (session) => _SlotSummaryCard(
                              key: ValueKey(session.id),
                              seriesId: widget.seriesId,
                              series: series,
                              session: session,
                              isMutating: state.isMutating,
                              onOpenTab: (tab) =>
                                  _openSlotWorkspace(session, initialTab: tab),
                            ),
                          ),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _buildFullError(String msg, OrganizerScrimController notifier) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.xl),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: AppColors.error.withValues(alpha: 0.35)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                color: AppColors.error,
                size: 46,
              ),
              const SizedBox(height: AppSpacing.md),
              const Text(
                'Failed to load series',
                style: AppTextStyles.titleMedium,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                msg,
                style: AppTextStyles.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.lg),
              ElevatedButton.icon(
                onPressed: () => notifier.fetchSeriesDetail(widget.seriesId),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.textPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Retry', style: AppTextStyles.labelLarge),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroCard(
    OrgScrimSeriesEntity series,
    OrganizerScrimState state,
  ) {
    final statusColor = ScrimColors.seriesStatus(series.status);
    final busy = state.isMutating;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              ScrimStatusPill(
                label: series.status.toUpperCase(),
                color: statusColor,
                showDot: true,
              ),
              ScrimMetaChip(
                icon: series.autoConfirm
                    ? Icons.bolt_rounded
                    : Icons.how_to_reg_rounded,
                label: series.autoConfirm ? 'Auto-confirm' : 'Manual approval',
                color:
                    series.autoConfirm ? AppColors.success : AppColors.warning,
              ),
              ScrimMetaChip(
                icon: Icons.calendar_today_rounded,
                label: ScrimFormatters.formatDaysSummary(series.daysOfWeek),
              ),
              if (series.startDate != null || series.endDate != null)
                ScrimMetaChip(
                  icon: Icons.date_range_rounded,
                  label:
                      '${series.startDate != null ? ScrimFormatters.formatShortDate(series.startDate) : 'Open'} → ${series.endDate != null ? ScrimFormatters.formatShortDate(series.endDate) : 'Ongoing'}',
                ),
            ],
          ),
          if (series.description != null && series.description!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm + 2),
            GestureDetector(
              onTap: () => setState(() => _descExpanded = !_descExpanded),
              child: Text(
                series.description!,
                maxLines: _descExpanded ? null : 2,
                overflow: _descExpanded
                    ? TextOverflow.visible
                    : TextOverflow.ellipsis,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _MiniStat(
                  label: 'Matches',
                  value: '${series.matchesPerSession}',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MiniStat(
                  label: 'Teams/Lobby',
                  value: '${series.maxTeamsPerSlot}',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MiniStat(
                  label: 'Squad',
                  value: '${series.maxPlayersPerTeam}',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MiniStat(
                  label: 'Active Lobbies',
                  value: '${series.activeSlotsCount}/${series.slots.length}',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const Divider(color: AppColors.divider, height: 1),
          const SizedBox(height: AppSpacing.sm + 2),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (!series.isActive && !series.isClosed)
                ElevatedButton.icon(
                  onPressed: busy
                      ? null
                      : () => _changeStatus(
                            series,
                            ApiConstants.organizerScrimsActivate,
                            'activated',
                          ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    foregroundColor: AppColors.textPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded, size: 16),
                  label: Text(
                    'Activate',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              if (series.isActive)
                OutlinedButton.icon(
                  onPressed: busy
                      ? null
                      : () => _changeStatus(
                            series,
                            ApiConstants.organizerScrimsPause,
                            'paused',
                          ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(
                      color: AppColors.warning.withValues(alpha: 0.6),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                  ),
                  icon: const Icon(
                    Icons.pause_rounded,
                    size: 16,
                    color: AppColors.warning,
                  ),
                  label: Text(
                    'Pause',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.warning,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              OutlinedButton.icon(
                onPressed: busy ? null : () => _openPendingInbox(series),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                    color: state.pendingRequestsCount > 0
                        ? AppColors.warning
                        : AppColors.cardBorder,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                ),
                icon: Icon(
                  Icons.inbox_rounded,
                  size: 14,
                  color: state.pendingRequestsCount > 0
                      ? AppColors.warning
                      : AppColors.textPrimary,
                ),
                label: Text(
                  state.pendingRequestsCount > 0
                      ? 'Requests (${state.pendingRequestsCount})'
                      : 'Requests',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: state.pendingRequestsCount > 0
                        ? AppColors.warning
                        : AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: busy ? null : () => _openSeriesStandings(series),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                    color: AppColors.primary.withValues(alpha: 0.6),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                ),
                icon: const Icon(
                  Icons.emoji_events_rounded,
                  size: 14,
                  color: AppColors.primary,
                ),
                label: Text(
                  'Overall Standings',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: busy ? null : () => _openPolls(series, state),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.cardBorder),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                ),
                icon: const Icon(
                  Icons.poll_rounded,
                  size: 14,
                  color: AppColors.textPrimary,
                ),
                label: Text(
                  state.polls.isNotEmpty
                      ? 'Polls (${state.polls.length})'
                      : 'Polls',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: busy
                    ? null
                    : () => _openPointSystem(
                          currentPointSystemId: series.pointSystemId,
                          label: '${series.name} default scoring rules',
                        ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                    color: AppColors.accent.withValues(alpha: 0.6),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                ),
                icon: const Icon(
                  Icons.calculate_rounded,
                  size: 14,
                  color: AppColors.accent,
                ),
                label: Text(
                  'Points',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: busy ? null : _openSavedPosters,
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.cardBorder),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                ),
                icon: const Icon(
                  Icons.collections_bookmark_outlined,
                  size: 14,
                  color: AppColors.textPrimary,
                ),
                label: Text(
                  'Saved Posters',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textPrimary,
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

  Widget _buildDateStrip(
    OrganizerScrimState state,
    OrganizerScrimController notifier,
  ) {
    final now = DateTime.now();
    final defaults = List.generate(
      4,
      (i) => ScrimFormatters.formatIsoDate(
        DateTime(now.year, now.month, now.day).add(Duration(days: i)),
      ),
    );
    final allDates = <String>{
      ...defaults,
      if (state.selectedDate != null) state.selectedDate!,
      ...state.sessionDates,
    }.toList()
      ..sort();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Lobbies by Date',
                    style: AppTextStyles.titleMedium.copyWith(fontSize: 15),
                  ),
                  Text(
                    'Tap any lobby to manage Bookings, Matches & Standings',
                    style: AppTextStyles.bodySmall.copyWith(fontSize: 11),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (state.selectedSeries != null && !state.selectedSeries!.isClosed)
              TextButton.icon(
                onPressed: state.isMutating
                    ? null
                    : () => _generateSessions(state.selectedSeries!),
                style: TextButton.styleFrom(
                  backgroundColor: AppColors.primary.withValues(alpha: 0.14),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.full),
                    side: BorderSide(
                      color: AppColors.primary.withValues(alpha: 0.45),
                    ),
                  ),
                ),
                icon: const Icon(
                  Icons.add_rounded,
                  size: 16,
                  color: AppColors.primary,
                ),
                label: Text(
                  'Add Lobby',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ...allDates.map((d) {
                final selected = state.selectedDate == d;
                final hasScheduled = state.sessionDates.contains(d);
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () =>
                        notifier.fetchSeriesDetail(widget.seriesId, date: d),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.primary.withValues(alpha: 0.18)
                            : AppColors.cardBackground,
                        borderRadius: BorderRadius.circular(AppRadius.full),
                        border: Border.all(
                          color: selected
                              ? AppColors.primary
                              : AppColors.cardBorder,
                          width: selected ? 1.4 : 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (hasScheduled) ...[
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppColors.primary
                                    : AppColors.success,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                          Text(
                            ScrimFormatters.formatChipDate(d),
                            style: AppTextStyles.bodySmall.copyWith(
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEmptySessions(OrgScrimSeriesEntity? series, bool isMutating) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.event_busy_rounded,
              color: AppColors.primary,
              size: 32,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const Text(
            'No lobbies on this date',
            style: AppTextStyles.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          const Text(
            'Pick another date with a green dot, or generate upcoming lobbies for the next 14 days.',
            style: AppTextStyles.bodyMedium,
            textAlign: TextAlign.center,
          ),
          if (series != null && !series.isClosed) ...[
            const SizedBox(height: AppSpacing.lg),
            ElevatedButton.icon(
              onPressed: isMutating ? null : () => _generateSessions(series),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.textPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
              ),
              icon: const Icon(Icons.auto_awesome_rounded, size: 16),
              label: const Text(
                'Generate Next 14 Days',
                style: AppTextStyles.labelLarge,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SlotSummaryCard extends ConsumerWidget {
  const _SlotSummaryCard({
    super.key,
    required this.seriesId,
    this.series,
    required this.session,
    required this.isMutating,
    required this.onOpenTab,
  });

  final int seriesId;
  final OrgScrimSeriesEntity? series;
  final OrgScrimSessionEntity session;
  final bool isMutating;
  final ValueChanged<int> onOpenTab;

  Future<void> _onLock(BuildContext context, WidgetRef ref) async {
    final confirmed = await showScrimConfirmDialog(
      context,
      title: 'Lock & Prepare Lobby?',
      message:
          'Locking closes registration for "${session.slotLabel ?? 'this lobby'}" and prepares matches for confirmed teams.',
      confirmLabel: 'Lock & Prep',
      confirmColor: AppColors.warning,
      icon: Icons.lock_outline_rounded,
    );
    if (!confirmed || !context.mounted) return;
    final res = await ref
        .read(organizerScrimControllerProvider.notifier)
        .lockSession(seriesId, session.id);
    if (!context.mounted) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
  }

  Future<void> _onUnlock(BuildContext context, WidgetRef ref) async {
    final res = await ref
        .read(organizerScrimControllerProvider.notifier)
        .unlockSession(seriesId, session.id);
    if (!context.mounted) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
  }

  Future<void> _onEditSlot(BuildContext context) async {
    final res = await showEditScrimSlotSheet(
      context,
      seriesId: seriesId,
      series: series,
      session: session,
    );
    if (!context.mounted || res == null) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
  }

  Future<void> _onPointSystem(BuildContext context) async {
    final res = await showScrimPointSystemSheet(
      context,
      seriesId: seriesId,
      sessionId: session.id,
      currentPointSystemId: session.pointsSystemId ?? series?.pointSystemId,
      contextLabel: session.slotLabel != null
          ? '${session.slotLabel} scoring rules'
          : 'Lobby scoring rules',
    );
    if (!context.mounted || res == null) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
  }

  Future<void> _onGenerateMatches(BuildContext context, WidgetRef ref) async {
    final res = await ref
        .read(organizerScrimControllerProvider.notifier)
        .generateSessionMatches(seriesId, session.id);
    if (!context.mounted) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
    if (res.ok) onOpenTab(1);
  }

  Future<void> _onDeleteSlot(BuildContext context, WidgetRef ref) async {
    final confirmed = await showScrimConfirmDialog(
      context,
      title: 'Delete ${session.slotLabel ?? 'Lobby'}?',
      message:
          'This removes this lobby and its scheduled matches. Lobbies with confirmed bookings cannot be deleted.',
      confirmLabel: 'Delete Lobby',
    );
    if (!confirmed || !context.mounted) return;
    final res = await ref
        .read(organizerScrimControllerProvider.notifier)
        .deleteSession(seriesId, session.id);
    if (!context.mounted) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = session;
    final isFinished = s.isCompleted || s.isCancelled;
    final statusColor = ScrimColors.sessionStatus(s.status);
    final ratio = s.fillRatio;
    final capColor = ScrimColors.capacityColor(ratio);
    final (startTime, endTime) = s.resolveTimes(series);
    final timeRange = ScrimFormatters.formatTimeRange(startTime, endTime);
    final sourceLabel = switch (s.pointSystemSource?.toLowerCase()) {
      'session' => 'Custom',
      'series' => 'Series',
      'global' || 'default' => 'Default',
      _ => s.pointSystemSource,
    };
    final pendingProofsTotal = s.matches.fold<int>(
      0,
      (sum, m) => sum + m.pendingProofsCount,
    );

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          onTap: () => onOpenTab(0),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Header Row ──
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Icon(
                        s.isLocked
                            ? Icons.lock_rounded
                            : Icons.schedule_rounded,
                        size: 18,
                        color: statusColor,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm + 2),
                    Expanded(
                      child: Text(
                        s.slotLabel ?? 'Lobby #${s.id}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.titleMedium.copyWith(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    ScrimStatusPill(
                      label: s.status.toUpperCase(),
                      color: statusColor,
                      showDot: true,
                    ),
                    if (!isFinished)
                      PopupMenuButton<String>(
                        color: AppColors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          side: const BorderSide(color: AppColors.cardBorder),
                        ),
                        padding: EdgeInsets.zero,
                        iconSize: 18,
                        icon: const Icon(
                          Icons.more_vert_rounded,
                          color: AppColors.textSecondary,
                          size: 20,
                        ),
                        onSelected: (v) {
                          if (v == 'edit') _onEditSlot(context);
                          if (v == 'points') _onPointSystem(context);
                          if (v == 'gen_matches') {
                            _onGenerateMatches(context, ref);
                          }
                          if (v == 'delete') _onDeleteSlot(context, ref);
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: 'edit',
                            child: _DetailMenuRow(
                              icon: Icons.edit_calendar_rounded,
                              label: 'Edit Lobby',
                            ),
                          ),
                          PopupMenuItem(
                            value: 'points',
                            child: _DetailMenuRow(
                              icon: Icons.calculate_rounded,
                              label: 'Lobby Point System',
                              color: AppColors.accent,
                            ),
                          ),
                          PopupMenuItem(
                            value: 'gen_matches',
                            child: _DetailMenuRow(
                              icon: Icons.auto_awesome_rounded,
                              label: 'Generate Matches',
                              color: AppColors.primary,
                            ),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: _DetailMenuRow(
                              icon: Icons.delete_outline_rounded,
                              label: 'Delete Lobby',
                              color: AppColors.error,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 8),

                // ── Timing & Metadata Chips ──
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        border: Border.all(
                          color: AppColors.accent.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.access_time_rounded,
                            size: 13,
                            color: AppColors.accent,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              timeRange,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.accent,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (sourceLabel != null && sourceLabel.isNotEmpty)
                      ScrimMetaChip(
                        icon: Icons.calculate_rounded,
                        label: 'Points: $sourceLabel',
                        color: s.pointSystemSource?.toLowerCase() == 'session'
                            ? AppColors.success
                            : AppColors.textSecondary,
                      ),
                    if (s.bookingClosesAt != null &&
                        s.bookingClosesAt!.isNotEmpty &&
                        s.isOpen)
                      ScrimMetaChip(
                        icon: Icons.timer_off_outlined,
                        label:
                            'Closes ${ScrimFormatters.formatDateTimeShort(s.bookingClosesAt)}',
                        color: AppColors.warning,
                      ),
                    if (s.publicLeaderboardUrl != null &&
                        s.publicLeaderboardUrl!.isNotEmpty)
                      GestureDetector(
                        onTap: () {
                          Clipboard.setData(
                            ClipboardData(text: s.publicLeaderboardUrl!),
                          );
                          showScrimSnackBar(
                            context,
                            'Public lobby leaderboard link copied!',
                          );
                        },
                        onLongPress: () async {
                          final uri = Uri.tryParse(s.publicLeaderboardUrl!);
                          if (uri != null) {
                            await launchUrl(
                              uri,
                              mode: LaunchMode.externalApplication,
                            );
                          }
                        },
                        child: const ScrimMetaChip(
                          icon: Icons.public_rounded,
                          label: 'Leaderboard Link',
                          color: AppColors.primary,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),

                // ── Capacity Bar ──
                Row(
                  children: [
                    Text(
                      '${s.confirmedCount} / ${s.capacity > 0 ? s.capacity : '∞'} Confirmed',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    if (s.capacity > 0)
                      Text(
                        '${(ratio * 100).round()}% full',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: capColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  child: LinearProgressIndicator(
                    value: s.capacity > 0 ? ratio : 0,
                    minHeight: 7,
                    backgroundColor: AppColors.surface,
                    valueColor: AlwaysStoppedAnimation<Color>(capColor),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // ── 3 Tappable Section Tiles (Navigate to Dedicated Slot Page) ──
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _SlotNavTile(
                          icon: Icons.groups_rounded,
                          label: 'Bookings',
                          count: '${s.bookings.length}',
                          badgeText: s.pendingCount > 0
                              ? '${s.pendingCount} pending'
                              : null,
                          badgeColor: AppColors.warning,
                          onTap: () => onOpenTab(0),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _SlotNavTile(
                          icon: Icons.sports_esports_rounded,
                          label: 'Matches',
                          count: '${s.matches.length}',
                          badgeText: pendingProofsTotal > 0
                              ? '$pendingProofsTotal proof'
                              : null,
                          badgeColor: AppColors.warning,
                          onTap: () => onOpenTab(1),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _SlotNavTile(
                          icon: Icons.leaderboard_rounded,
                          label: 'Standings',
                          count: '${s.standings.length}',
                          badgeColor: AppColors.success,
                          onTap: () => onOpenTab(2),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm + 4),

                // ── Primary Footer CTA Row ──
                Row(
                  children: [
                    if (s.isOpen) ...[
                      OutlinedButton.icon(
                        onPressed:
                            isMutating ? null : () => _onLock(context, ref),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                            color: AppColors.warning.withValues(alpha: 0.55),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                        ),
                        icon: const Icon(
                          Icons.lock_outline_rounded,
                          size: 15,
                          color: AppColors.warning,
                        ),
                        label: Text(
                          'Lock',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.warning,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ] else if (s.isLocked) ...[
                      OutlinedButton.icon(
                        onPressed:
                            isMutating ? null : () => _onUnlock(context, ref),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                            color: AppColors.success.withValues(alpha: 0.55),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                        ),
                        icon: const Icon(
                          Icons.lock_open_rounded,
                          size: 15,
                          color: AppColors.success,
                        ),
                        label: Text(
                          'Unlock',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.success,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => onOpenTab(0),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.textPrimary,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                        ),
                        icon: const Icon(Icons.open_in_new_rounded, size: 16),
                        label: const Text(
                          'Manage Lobby',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SlotNavTile extends StatelessWidget {
  const _SlotNavTile({
    required this.icon,
    required this.label,
    required this.count,
    this.badgeText,
    required this.badgeColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String count;
  final String? badgeText;
  final Color badgeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: badgeText != null
                  ? badgeColor.withValues(alpha: 0.45)
                  : AppColors.divider,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 14, color: AppColors.accent),
                  const SizedBox(width: 4),
                  Text(
                    count,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: AppTextStyles.bodySmall.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              if (badgeText != null) ...[
                const SizedBox(height: 3),
                Text(
                  badgeText!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: badgeColor,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(fontSize: 10),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _DetailMenuRow extends StatelessWidget {
  const _DetailMenuRow({
    required this.icon,
    required this.label,
    this.color,
  });

  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.textPrimary;
    return Row(
      children: [
        Icon(icon, size: 18, color: c),
        const SizedBox(width: 10),
        Text(
          label,
          style: AppTextStyles.bodyMedium.copyWith(
            color: c,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
