import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/portal_ui.dart';
import '../../../tournament/domain/entities/group_entity.dart';
import '../../../tournament/domain/entities/leaderboard_item_entity.dart';
import '../../../tournament/domain/entities/match_entity.dart';
import '../../../tournament/domain/entities/tournament_entity.dart';
import '../../domain/organizer_scrim_entity.dart';
import '../controller/organizer_scrim_controller.dart';
import '../widgets/scrim_detail_sheets.dart';
import '../widgets/scrim_management_sheets.dart';
import '../widgets/scrim_match_results_sheet.dart';
import '../widgets/scrim_p1_sheets.dart';
import '../widgets/scrim_point_system_sheet.dart';
import '../widgets/scrim_ui_helpers.dart';

class OrganizerScrimSlotPage extends ConsumerStatefulWidget {
  const OrganizerScrimSlotPage({
    super.key,
    required this.seriesId,
    required this.sessionId,
    this.initialTab = 0,
  });

  final int seriesId;
  final int sessionId;
  final int initialTab;

  @override
  ConsumerState<OrganizerScrimSlotPage> createState() =>
      _OrganizerScrimSlotPageState();
}

class _OrganizerScrimSlotPageState extends ConsumerState<OrganizerScrimSlotPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  String _bookingFilter = 'all';
  final _bookingSearchCtrl = TextEditingController();
  String _bookingQuery = '';
  List<OrgScrimStandingEntity>? _liveStandings;
  bool _loadingStandings = false;
  String? _standingsError;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 2),
    );
    _tabCtrl.addListener(_handleTabChanged);
  }

  void _handleTabChanged() {
    if (_tabCtrl.index == 2 && _liveStandings == null) {
      final session = _findSession(ref.read(organizerScrimControllerProvider));
      if (session != null && session.standings.isEmpty && !_loadingStandings) {
        _refreshStandings();
      }
    }
  }

  @override
  void dispose() {
    _tabCtrl.removeListener(_handleTabChanged);
    _tabCtrl.dispose();
    _bookingSearchCtrl.dispose();
    super.dispose();
  }

  OrgScrimSessionEntity? _findSession(OrganizerScrimState state) {
    for (final s in state.sessions) {
      if (s.id == widget.sessionId) return s;
    }
    return null;
  }

  Future<void> _reloadSeries() => ref
      .read(organizerScrimControllerProvider.notifier)
      .fetchSeriesDetail(widget.seriesId);

  Future<void> _refreshStandings() async {
    setState(() {
      _loadingStandings = true;
      _standingsError = null;
    });
    try {
      final rows = await ref
          .read(organizerScrimControllerProvider.notifier)
          .fetchSessionStandings(widget.sessionId);
      if (!mounted) return;
      setState(() {
        _liveStandings = rows;
        _loadingStandings = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingStandings = false;
        _standingsError = 'Could not refresh standings. Please try again.';
      });
    }
  }

  TournamentEntity _adapterTournament(
    OrgScrimSeriesEntity? sr,
    OrgScrimSessionEntity session,
  ) {
    final seriesName = sr?.name ?? 'TournaX Scrims';
    return TournamentEntity(
      id: session.tournamentId ?? sr?.tournamentId ?? widget.seriesId,
      name: seriesName,
      slug: sr?.slug ?? 'scrim-${widget.seriesId}',
      mode: sr?.mode ?? 'squad',
      tournamentType: 'scrims',
      status: sr?.status ?? 'active',
      maxTeams: sr?.maxTeamsPerSlot ?? session.capacity,
      maxPlayersPerTeam: sr?.maxPlayersPerTeam ?? 4,
      description: sr?.description,
      startDate: sr?.startDate ?? session.sessionDate,
      endDate: sr?.endDate,
    );
  }

  GroupEntity _adapterGroup(OrgScrimSessionEntity session) => GroupEntity(
        id: session.groupId ?? session.id,
        roundId: 0,
        name: session.slotLabel ?? 'Lobby #${session.id}',
        displayOrder: 1,
        status: session.status,
      );

  void _openSlotListPoster(
    OrgScrimSeriesEntity? sr,
    OrgScrimSessionEntity session, {
    OrgScrimMatchEntity? match,
  }) {
    final confirmed = session.bookings.where((b) => b.isConfirmed).toList()
      ..sort((a, b) => (a.slot ?? 999).compareTo(b.slot ?? 999));

    if (confirmed.isEmpty) {
      showScrimSnackBar(
        context,
        'No confirmed teams to generate a slot list poster.',
        isError: true,
      );
      return;
    }

    final teams = confirmed
        .asMap()
        .entries
        .map(
          (entry) => MatchTeamMemberEntity(
            id: entry.value.teamId ?? entry.value.id,
            name: entry.value.teamName ?? 'Team',
            shortName: entry.value.teamShortName,
            slot: entry.value.slot ?? (entry.key + 1),
            status: 'confirmed',
          ),
        )
        .toList();

    final adaptedMatch = MatchEntity(
      id: match?.id ?? session.id,
      groupId: session.groupId ?? session.id,
      matchNumber: match?.matchNumber ?? 1,
      name: match?.name ?? session.slotLabel ?? 'Slot List',
      map: match?.map,
      scheduledAt: match?.scheduledAt,
      status: match?.status ?? session.status,
      teams: teams,
    );

    context.pushNamed(
      AppRoutes.slotListGenerator,
      extra: SlotListGeneratorArgs(
        tournament: _adapterTournament(sr, session),
        group: _adapterGroup(session),
        match: adaptedMatch,
      ),
    );
  }

  void _copySlotListText(
    OrgScrimSeriesEntity? sr,
    OrgScrimSessionEntity session,
  ) {
    final confirmed = session.bookings.where((b) => b.isConfirmed).toList()
      ..sort((a, b) => (a.slot ?? 999).compareTo(b.slot ?? 999));

    if (confirmed.isEmpty) {
      showScrimSnackBar(
        context,
        'No confirmed teams yet to copy.',
        isError: true,
      );
      return;
    }

    final (startTime, endTime) = session.resolveTimes(sr);
    final timeRange = ScrimFormatters.formatTimeRange(startTime, endTime);
    final lines = <String>[
      '🏆 ${sr?.name ?? 'TournaX Scrims'}',
      '🕒 ${session.slotLabel ?? 'Lobby'}${timeRange != 'Time TBD' ? ' ($timeRange)' : ''}',
      '',
      ...confirmed.asMap().entries.map((entry) {
        final b = entry.value;
        final slotNum = b.slot ?? (entry.key + 1);
        final tag = (b.teamShortName != null && b.teamShortName!.isNotEmpty)
            ? ' [${b.teamShortName!.toUpperCase()}]'
            : '';
        return '#$slotNum • ${b.teamName ?? 'Team'}$tag';
      }),
    ];

    Clipboard.setData(ClipboardData(text: lines.join('\n')));
    showScrimSnackBar(
      context,
      'Slot list (${confirmed.length} teams) copied!',
    );
  }

  void _openLeaderboardPoster(
    OrgScrimSeriesEntity? sr,
    OrgScrimSessionEntity session,
    List<LeaderboardItemEntity> items, {
    required String title,
    required int id,
    LeaderboardType type = LeaderboardType.group,
  }) {
    if (items.isEmpty) {
      showScrimSnackBar(
        context,
        'No standings yet to generate a poster.',
        isError: true,
      );
      return;
    }
    final tournament = _adapterTournament(sr, session);
    context.pushNamed(
      AppRoutes.leaderboardGenerator,
      extra: LeaderboardGeneratorArgs(
        tournament: tournament,
        args: LeaderboardArgs(
          tournament: tournament,
          type: type,
          id: id,
          name: title,
        ),
        items: items,
      ),
    );
  }

  Future<void> _onLock(OrgScrimSessionEntity s) async {
    final confirmed = await showScrimConfirmDialog(
      context,
      title: 'Lock & Prepare Lobby?',
      message:
          'Locking closes registration for "${s.slotLabel ?? 'this lobby'}" and prepares matches for confirmed teams.',
      confirmLabel: 'Lock & Prep',
      confirmColor: AppColors.warning,
      icon: Icons.lock_outline_rounded,
    );
    if (!confirmed || !mounted) return;
    final res = await ref
        .read(organizerScrimControllerProvider.notifier)
        .lockSession(widget.seriesId, s.id);
    if (!mounted) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
  }

  Future<void> _onUnlock(OrgScrimSessionEntity s) async {
    final res = await ref
        .read(organizerScrimControllerProvider.notifier)
        .unlockSession(widget.seriesId, s.id);
    if (!mounted) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
  }

  Future<void> _onAddTeam(
    OrgScrimSeriesEntity? sr,
    OrgScrimSessionEntity s,
  ) async {
    final res = await showAddScrimTeamSheet(
      context,
      seriesId: widget.seriesId,
      session: s,
      maxPlayersPerTeam: sr?.maxPlayersPerTeam ?? 4,
    );
    if (!mounted || res == null) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
  }

  Future<void> _onAddMatch(OrgScrimSessionEntity s) async {
    final res = await showAddScrimMatchSheet(
      context,
      seriesId: widget.seriesId,
      session: s,
    );
    if (!mounted || res == null) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
    _tabCtrl.animateTo(1);
  }

  Future<void> _onPointSystem(
    OrgScrimSeriesEntity? sr,
    OrgScrimSessionEntity s,
  ) async {
    final res = await showScrimPointSystemSheet(
      context,
      seriesId: widget.seriesId,
      sessionId: s.id,
      currentPointSystemId: s.pointsSystemId ?? sr?.pointSystemId,
      contextLabel: s.slotLabel != null
          ? '${s.slotLabel} scoring rules'
          : 'Lobby scoring rules',
    );
    if (!mounted || res == null) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
  }

  Future<void> _onEditSlot(
    OrgScrimSeriesEntity? sr,
    OrgScrimSessionEntity s,
  ) async {
    final res = await showEditScrimSlotSheet(
      context,
      seriesId: widget.seriesId,
      series: sr,
      session: s,
    );
    if (!mounted || res == null) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
  }

  Future<void> _onDeleteSlot(OrgScrimSessionEntity s) async {
    final confirmed = await showScrimConfirmDialog(
      context,
      title: 'Delete ${s.slotLabel ?? 'Lobby'}?',
      message:
          'This removes this lobby and its scheduled matches. Lobbies with confirmed bookings cannot be deleted.',
      confirmLabel: 'Delete Lobby',
    );
    if (!confirmed || !mounted) return;
    final res = await ref
        .read(organizerScrimControllerProvider.notifier)
        .deleteSession(widget.seriesId, s.id);
    if (!mounted) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
    if (res.ok) Navigator.of(context).pop();
  }

  Future<void> _onGenerateMatches(OrgScrimSessionEntity s) async {
    final res = await ref
        .read(organizerScrimControllerProvider.notifier)
        .generateSessionMatches(widget.seriesId, s.id);
    if (!mounted) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
    if (res.ok) _tabCtrl.animateTo(1);
  }

  Future<void> _onBroadcastRoom(OrgScrimSessionEntity s) async {
    final res = await showPublishScrimRoomSheet(
      context,
      seriesId: widget.seriesId,
      session: s,
      match: null,
    );
    if (!mounted || res == null) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
  }

  Future<void> _onMatchResults(
    OrgScrimSeriesEntity? sr,
    OrgScrimSessionEntity s,
    OrgScrimMatchEntity match,
  ) async {
    final res = await showScrimMatchResultsSheet(
      context,
      seriesId: widget.seriesId,
      tournamentId: s.tournamentId ?? sr?.tournamentId,
      session: s,
      match: match,
    );
    if (!mounted || res == null) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
    if (res.ok) {
      await _refreshStandings();
      if (!mounted) return;
      _tabCtrl.animateTo(2);
    }
  }

  Future<void> _onMatchSlots(
    OrgScrimSessionEntity s,
    OrgScrimMatchEntity match,
  ) async {
    final res = await showScrimMatchSlotsSheet(
      context,
      seriesId: widget.seriesId,
      session: s,
      match: match,
    );
    if (!mounted || res == null) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
  }

  Future<void> _onMatchLeaderboard(
    OrgScrimSeriesEntity? sr,
    OrgScrimSessionEntity s,
    OrgScrimMatchEntity match,
  ) async {
    await showScrimMatchLeaderboardSheet(
      context,
      match: match,
      onOpenPoster: (items) => _openLeaderboardPoster(
        sr,
        s,
        items,
        title: match.name ?? 'Match #${match.matchNumber ?? match.id}',
        id: match.id,
        type: LeaderboardType.match,
      ),
    );
  }

  Future<void> _onImportMatchTeams(
    OrgScrimSessionEntity s,
    OrgScrimMatchEntity match,
  ) async {
    final res = await ref
        .read(organizerScrimControllerProvider.notifier)
        .importMatchTeams(widget.seriesId, s.id, matchId: match.id);
    if (!mounted) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
  }

  Future<void> _onRoomSheet(
    OrgScrimSessionEntity s,
    OrgScrimMatchEntity match,
  ) async {
    final res = await showPublishScrimRoomSheet(
      context,
      seriesId: widget.seriesId,
      session: s,
      match: match,
    );
    if (!mounted || res == null) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
  }

  Future<void> _onEditMatch(
    OrgScrimSessionEntity s,
    OrgScrimMatchEntity match,
  ) async {
    final res = await showEditScrimMatchSheet(
      context,
      seriesId: widget.seriesId,
      session: s,
      match: match,
    );
    if (!mounted || res == null) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
  }

  Future<void> _onDeleteMatch(
    OrgScrimSessionEntity s,
    OrgScrimMatchEntity match,
  ) async {
    final matchTitle = match.name ?? 'Match #${match.matchNumber ?? match.id}';
    final confirmed = await showScrimConfirmDialog(
      context,
      title: 'Delete $matchTitle?',
      message:
          'This removes the match and its room credentials from this lobby.',
      confirmLabel: 'Delete Match',
    );
    if (!confirmed || !mounted) return;
    final res = await ref
        .read(organizerScrimControllerProvider.notifier)
        .deleteSessionMatch(widget.seriesId, s.id, matchId: match.id);
    if (!mounted) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
  }

  Future<void> _onApprove(OrgScrimBookingEntity booking) async {
    final res = await ref
        .read(organizerScrimControllerProvider.notifier)
        .approveBooking(widget.seriesId, booking.id);
    if (!mounted) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
  }

  Future<void> _onApproveAll(OrgScrimSessionEntity s) async {
    final ok = await showScrimConfirmDialog(
      context,
      title: 'Approve All Pending?',
      message:
          'Approve all pending bookings in ${s.slotLabel ?? 'this lobby'} while capacity permits.',
      confirmLabel: 'Approve All',
      confirmColor: AppColors.success,
      icon: Icons.done_all_rounded,
    );
    if (!ok || !mounted) return;
    final res = await ref
        .read(organizerScrimControllerProvider.notifier)
        .approveAllBookings(widget.seriesId, sessionId: s.id);
    if (!mounted) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
  }

  Future<void> _onReject(OrgScrimBookingEntity booking) async {
    final res = await showRejectBookingSheet(
      context,
      seriesId: widget.seriesId,
      booking: booking,
    );
    if (!mounted || res == null) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
  }

  void _onTeamRoster(OrgScrimSessionEntity s, OrgScrimBookingEntity booking) {
    if (booking.teamId == null) return;
    showScrimTeamRosterSheet(
      context,
      seriesId: widget.seriesId,
      sessionId: s.id,
      teamId: booking.teamId!,
      teamName: booking.teamName ?? 'Team',
      teamShortName: booking.teamShortName,
    );
  }

  Future<void> _openPublicUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _copyPublicUrl(String url) {
    Clipboard.setData(ClipboardData(text: url));
    showScrimSnackBar(context, 'Public lobby leaderboard link copied!');
  }

  List<OrgScrimBookingEntity> _filteredBookings(OrgScrimSessionEntity s) {
    var list = s.bookings;
    if (_bookingFilter != 'all') {
      list = list
          .where((b) => b.status.toLowerCase() == _bookingFilter)
          .toList();
    }
    final q = _bookingQuery.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list.where((b) {
        if ((b.teamName ?? '').toLowerCase().contains(q)) return true;
        if ((b.teamShortName ?? '').toLowerCase().contains(q)) return true;
        if ((b.referenceCode ?? '').toLowerCase().contains(q)) return true;
        if (b.slot != null && '#${b.slot}'.contains(q)) return true;
        return false;
      }).toList();
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(organizerScrimControllerProvider);
    final sr = state.selectedSeries;
    final s = _findSession(state);

    if (s == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          title: const Text('Lobby Management'),
        ),
        body: Center(
          child: state.isDetailLoading
              ? const CircularProgressIndicator(color: AppColors.primary)
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'This lobby is no longer available.',
                      style: AppTextStyles.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Go Back'),
                    ),
                  ],
                ),
        ),
      );
    }

    final isFinished = s.isCompleted || s.isCancelled;
    final statusColor = ScrimColors.sessionStatus(s.status);
    final ratio = s.fillRatio;
    final capColor = ScrimColors.capacityColor(ratio);
    final (startTime, endTime) = s.resolveTimes(sr);
    final timeRange = ScrimFormatters.formatTimeRange(startTime, endTime);
    final standingsRows = _liveStandings ?? s.standings;
    final sourceLabel = switch (s.pointSystemSource?.toLowerCase()) {
      'session' => 'Custom',
      'series' => 'Series',
      'global' || 'default' => 'Default',
      _ => s.pointSystemSource,
    };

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
              s.slotLabel ?? 'Lobby #${s.id}',
              style: AppTextStyles.titleMedium,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              [
                if (s.sessionDate != null)
                  ScrimFormatters.formatChipDate(s.sessionDate!),
                if (timeRange != 'Time TBD') timeRange,
              ].join(' • '),
              style: AppTextStyles.bodySmall.copyWith(
                fontSize: 11,
                color: AppColors.accent,
              ),
            ),
          ],
        ),
        actions: [
          if (s.publicLeaderboardUrl != null &&
              s.publicLeaderboardUrl!.isNotEmpty)
            IconButton(
              onPressed: () => _openPublicUrl(s.publicLeaderboardUrl!),
              tooltip: 'Open public leaderboard',
              icon: const Icon(
                Icons.open_in_new_rounded,
                size: 20,
                color: AppColors.accent,
              ),
            ),
          PopupMenuButton<String>(
            color: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
              side: const BorderSide(color: AppColors.cardBorder),
            ),
            onSelected: (v) {
              if (v == 'copy_lb' && s.publicLeaderboardUrl != null) {
                _copyPublicUrl(s.publicLeaderboardUrl!);
              }
              if (v == 'csv') {
                showScrimTeamCsvSheet(
                  context,
                  seriesId: widget.seriesId,
                  session: s,
                );
              }
              if (v == 'edit') _onEditSlot(sr, s);
              if (v == 'points') _onPointSystem(sr, s);
              if (v == 'gen_matches') _onGenerateMatches(s);
              if (v == 'delete') _onDeleteSlot(s);
            },
            itemBuilder: (_) => [
              if (s.publicLeaderboardUrl != null &&
                  s.publicLeaderboardUrl!.isNotEmpty)
                const PopupMenuItem(
                  value: 'copy_lb',
                  child: _SlotMenuRow(
                    icon: Icons.link_rounded,
                    label: 'Copy Leaderboard Link',
                    color: AppColors.primary,
                  ),
                ),
              const PopupMenuItem(
                value: 'csv',
                child: _SlotMenuRow(
                  icon: Icons.table_chart_outlined,
                  label: 'CSV / Excel Teams',
                ),
              ),
              if (!isFinished) ...[
                const PopupMenuItem(
                  value: 'edit',
                  child: _SlotMenuRow(
                    icon: Icons.edit_calendar_rounded,
                    label: 'Edit Lobby',
                  ),
                ),
                const PopupMenuItem(
                  value: 'points',
                  child: _SlotMenuRow(
                    icon: Icons.calculate_rounded,
                    label: 'Lobby Point System',
                    color: AppColors.accent,
                  ),
                ),
                const PopupMenuItem(
                  value: 'gen_matches',
                  child: _SlotMenuRow(
                    icon: Icons.auto_awesome_rounded,
                    label: 'Generate Matches',
                    color: AppColors.primary,
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: _SlotMenuRow(
                    icon: Icons.delete_outline_rounded,
                    label: 'Delete Lobby',
                    color: AppColors.error,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ResponsivePageBody(
          maxWidth: 1080,
          child: Column(
            children: [
          // ── Compact Pinned Slot Summary & Quick Actions ──
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ScrimStatusPill(
                      label: s.status.toUpperCase(),
                      color: statusColor,
                      showDot: true,
                    ),
                    const SizedBox(width: 8),
                    if (sourceLabel != null && sourceLabel.isNotEmpty)
                      ScrimMetaChip(
                        icon: Icons.calculate_rounded,
                        label: 'Points: $sourceLabel',
                        color: s.pointSystemSource?.toLowerCase() == 'session'
                            ? AppColors.success
                            : AppColors.textSecondary,
                      ),
                    const Spacer(),
                    Text(
                      '${s.confirmedCount}/${s.capacity > 0 ? s.capacity : '∞'} Teams',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: capColor,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  child: LinearProgressIndicator(
                    value: s.capacity > 0 ? ratio : 0,
                    minHeight: 5,
                    backgroundColor: AppColors.background,
                    valueColor: AlwaysStoppedAnimation<Color>(capColor),
                  ),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      if (s.isOpen) ...[
                        _CompactActionPill(
                          icon: Icons.lock_outline_rounded,
                          label: 'Lock & Prep',
                          color: AppColors.warning,
                          onTap: state.isMutating ? null : () => _onLock(s),
                        ),
                        const SizedBox(width: 8),
                      ] else if (s.isLocked) ...[
                        _CompactActionPill(
                          icon: Icons.lock_open_rounded,
                          label: 'Unlock',
                          color: AppColors.success,
                          onTap: state.isMutating ? null : () => _onUnlock(s),
                        ),
                        const SizedBox(width: 8),
                      ],
                      _CompactActionPill(
                        icon: Icons.group_add_outlined,
                        label: 'Add Team',
                        color: AppColors.textPrimary,
                        onTap: (state.isMutating || isFinished)
                            ? null
                            : () => _onAddTeam(sr, s),
                      ),
                      const SizedBox(width: 8),
                      _CompactActionPill(
                        icon: Icons.add_rounded,
                        label: 'Add Match',
                        color: AppColors.primary,
                        onTap: (state.isMutating || isFinished)
                            ? null
                            : () => _onAddMatch(s),
                      ),
                      const SizedBox(width: 8),
                      _CompactActionPill(
                        icon: Icons.calculate_rounded,
                        label: 'Points',
                        color: AppColors.accent,
                        onTap: (state.isMutating || isFinished)
                            ? null
                            : () => _onPointSystem(sr, s),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── Dedicated Full-Width Sticky TabBar ──
          Container(
            color: AppColors.surface,
            child: TabBar(
              controller: _tabCtrl,
              indicatorColor: AppColors.primary,
              indicatorWeight: 3,
              labelColor: AppColors.primary,
              unselectedLabelColor: AppColors.textSecondary,
              labelStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
              unselectedLabelStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
              tabs: [
                Tab(text: 'Bookings (${s.bookings.length})'),
                Tab(text: 'Matches (${s.matches.length})'),
                Tab(text: 'Standings (${standingsRows.length})'),
              ],
            ),
          ),
          const Divider(color: AppColors.divider, height: 1),

          // ── Dedicated Scrollable Tab Content ──
          Expanded(
            child: TabBarView(
              controller: _tabCtrl,
              children: [
                _buildBookingsTab(sr, s, state.isMutating),
                _buildMatchesTab(sr, s, state.isMutating),
                _buildStandingsTab(sr, s),
              ],
            ),
          ),
        ],
      ),
      ),
      ),
    );
  }

  Widget _buildBookingsTab(
    OrgScrimSeriesEntity? sr,
    OrgScrimSessionEntity s,
    bool isMutating,
  ) {
    final filtered = _filteredBookings(s);
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;

    return RefreshIndicator(
      onRefresh: _reloadSeries,
      color: AppColors.primary,
      backgroundColor: AppColors.cardBackground,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          bottomSafe + AppSpacing.xxl,
        ),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (s.confirmedCount > 0) ...[
                OutlinedButton.icon(
                  onPressed: () => _copySlotListText(sr, s),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.cardBorder),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                  ),
                  icon: const Icon(
                    Icons.copy_all_rounded,
                    size: 15,
                    color: AppColors.textPrimary,
                  ),
                  label: Text(
                    'Copy List',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => _openSlotListPoster(sr, s),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(
                      color: AppColors.accent.withValues(alpha: 0.55),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                  ),
                  icon: const Icon(
                    Icons.image_outlined,
                    size: 15,
                    color: AppColors.accent,
                  ),
                  label: Text(
                    'Slot Poster',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
              OutlinedButton.icon(
                onPressed: () => showScrimTeamCsvSheet(
                  context,
                  seriesId: widget.seriesId,
                  session: s,
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.cardBorder),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                ),
                icon: const Icon(
                  Icons.table_chart_outlined,
                  size: 15,
                  color: AppColors.textPrimary,
                ),
                label: Text(
                  'CSV / Excel',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (s.pendingCount > 1)
                ElevatedButton.icon(
                  onPressed: isMutating ? null : () => _onApproveAll(s),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    foregroundColor: AppColors.textPrimary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                  ),
                  icon: const Icon(Icons.done_all_rounded, size: 15),
                  label: Text(
                    'Approve All (${s.pendingCount})',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm + 2),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final f in const [
                  'all',
                  'pending',
                  'confirmed',
                  'waitlisted',
                  'rejected',
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: GestureDetector(
                      onTap: () => setState(() => _bookingFilter = f),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _bookingFilter == f
                              ? (f == 'all'
                                      ? AppColors.primary
                                      : ScrimColors.bookingStatus(f))
                                  .withValues(alpha: 0.16)
                              : AppColors.cardBackground,
                          borderRadius: BorderRadius.circular(AppRadius.full),
                          border: Border.all(
                            color: _bookingFilter == f
                                ? (f == 'all'
                                    ? AppColors.primary
                                    : ScrimColors.bookingStatus(f))
                                : AppColors.cardBorder,
                          ),
                        ),
                        child: Text(
                          f == 'all'
                              ? 'All (${s.bookings.length})'
                              : '${f[0].toUpperCase()}${f.substring(1)}',
                          style: AppTextStyles.bodySmall.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _bookingFilter == f
                                ? (f == 'all'
                                    ? AppColors.primary
                                    : ScrimColors.bookingStatus(f))
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (s.bookings.length >= 4) ...[
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _bookingSearchCtrl,
              onChanged: (v) => setState(() => _bookingQuery = v),
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textPrimary,
                fontSize: 13,
              ),
              decoration: InputDecoration(
                hintText: 'Filter team, tag, slot #, or ref code...',
                isDense: true,
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                suffixIcon: _bookingQuery.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _bookingSearchCtrl.clear();
                          setState(() => _bookingQuery = '');
                        },
                        icon: const Icon(Icons.close_rounded, size: 16),
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm + 2),
          if (s.bookings.isEmpty)
            _buildEmptyBox(
              Icons.inbox_outlined,
              'No bookings yet for this lobby. Tap "Add Team" above to register manually.',
            )
          else if (filtered.isEmpty)
            _buildEmptyBox(
              Icons.filter_list_off_rounded,
              'No bookings match the current filter.',
            )
          else
            ...filtered.map((b) {
              final bColor = ScrimColors.bookingStatus(b.status);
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
                        Container(
                          width: 38,
                          height: 38,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: (b.slot != null
                                    ? AppColors.primary
                                    : AppColors.cardBorder)
                                .withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                            border: Border.all(
                              color: (b.slot != null
                                      ? AppColors.primary
                                      : AppColors.cardBorder)
                                  .withValues(alpha: 0.4),
                            ),
                          ),
                          child: Text(
                            b.slot != null ? '#${b.slot}' : '—',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: b.slot != null
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      b.teamName ?? 'Team',
                                      style: AppTextStyles.bodyMedium.copyWith(
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (b.teamShortName != null &&
                                      b.teamShortName!.isNotEmpty) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                        vertical: 1,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.surface,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        b.teamShortName!.toUpperCase(),
                                        style: const TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.accent,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              if (b.referenceCode != null)
                                GestureDetector(
                                  onTap: () {
                                    Clipboard.setData(
                                      ClipboardData(text: b.referenceCode!),
                                    );
                                    showScrimSnackBar(
                                      context,
                                      'Reference code copied',
                                    );
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          b.referenceCode!,
                                          style: AppTextStyles.bodySmall
                                              .copyWith(fontSize: 11),
                                        ),
                                        const SizedBox(width: 4),
                                        const Icon(
                                          Icons.copy_rounded,
                                          size: 11,
                                          color: AppColors.textSecondary,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        ScrimStatusPill(
                          label: b.status.toUpperCase(),
                          color: bColor,
                        ),
                        if (b.teamId != null)
                          IconButton(
                            onPressed: () => _onTeamRoster(s, b),
                            tooltip: 'Team roster & players',
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(
                              Icons.badge_outlined,
                              size: 18,
                              color: AppColors.accent,
                            ),
                          ),
                      ],
                    ),
                    if (b.rejectionReason != null &&
                        b.rejectionReason!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        child: Text(
                          'Reason: ${b.rejectionReason}',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.error,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                    if (b.isPending) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed:
                                  isMutating ? null : () => _onReject(b),
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(
                                  color:
                                      AppColors.error.withValues(alpha: 0.55),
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
                              onPressed:
                                  isMutating ? null : () => _onApprove(b),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.success,
                                foregroundColor: AppColors.textPrimary,
                              ),
                              icon: const Icon(Icons.check_rounded, size: 15),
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
            }),
        ],
      ),
    );
  }

  Widget _buildMatchesTab(
    OrgScrimSeriesEntity? sr,
    OrgScrimSessionEntity s,
    bool isMutating,
  ) {
    final isFinished = s.isCompleted || s.isCancelled;
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;

    return RefreshIndicator(
      onRefresh: _reloadSeries,
      color: AppColors.primary,
      backgroundColor: AppColors.cardBackground,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          bottomSafe + AppSpacing.xxl,
        ),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.end,
            children: [
              OutlinedButton.icon(
                onPressed: (isMutating || isFinished)
                    ? null
                    : () => _onGenerateMatches(s),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.cardBorder),
                ),
                icon: Icon(
                  Icons.auto_awesome_rounded,
                  size: 14,
                  color: isFinished
                      ? AppColors.textSecondary.withValues(alpha: 0.5)
                      : AppColors.accent,
                ),
                label: Text(
                  'Auto-Generate',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isFinished
                        ? AppColors.textSecondary.withValues(alpha: 0.5)
                        : AppColors.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (s.matches.length > 1)
                OutlinedButton.icon(
                  onPressed: isMutating ? null : () => _onBroadcastRoom(s),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(
                      color: AppColors.primary.withValues(alpha: 0.55),
                    ),
                  ),
                  icon: const Icon(
                    Icons.campaign_rounded,
                    size: 15,
                    color: AppColors.primary,
                  ),
                  label: Text(
                    'Broadcast Room to All',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm + 2),
          if (s.matches.isEmpty)
            _buildEmptyBox(
              Icons.sports_esports_outlined,
              'No matches added yet. Tap "Add Match" or "Auto-Generate".',
            )
          else
            ...s.matches.map((m) {
              final matchTitle =
                  m.name ?? 'Match #${m.matchNumber ?? m.id}';
              final shareText = [
                '🎮 ${sr?.name ?? 'TournaX Scrims'} — ${s.slotLabel ?? ''}',
                'Match: $matchTitle${m.map != null ? ' (${m.map})' : ''}',
                if (m.roomId != null) 'Room ID: ${m.roomId}',
                if (m.roomPassword != null) 'Password: ${m.roomPassword}',
              ].join('\n');

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.cardBackground,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: m.roomPublished
                        ? AppColors.success.withValues(alpha: 0.4)
                        : AppColors.cardBorder,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                          child: Text(
                            'M${m.matchNumber ?? m.id}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                matchTitle,
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (m.map != null && m.map!.isNotEmpty)
                                Text(
                                  'Map: ${m.map}',
                                  style: AppTextStyles.bodySmall.copyWith(
                                    fontSize: 11,
                                    color: AppColors.accent,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        ScrimStatusPill(
                          label: m.roomPublished ? 'PUBLISHED' : 'DRAFT ROOM',
                          color: m.roomPublished
                              ? AppColors.success
                              : AppColors.textSecondary,
                        ),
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
                          ),
                          onSelected: (v) {
                            if (v == 'results') _onMatchResults(sr, s, m);
                            if (v == 'proofs') {
                              showMatchProofsSheet(
                                context,
                                seriesId: widget.seriesId,
                                match: m,
                              );
                            }
                            if (v == 'leaderboard') {
                              _onMatchLeaderboard(sr, s, m);
                            }
                            if (v == 'import_teams') _onImportMatchTeams(s, m);
                            if (v == 'slots') _onMatchSlots(s, m);
                            if (v == 'poster') {
                              _openSlotListPoster(sr, s, match: m);
                            }
                            if (v == 'edit') _onEditMatch(s, m);
                            if (v == 'room') _onRoomSheet(s, m);
                            if (v == 'delete') _onDeleteMatch(s, m);
                          },
                          itemBuilder: (_) => [
                            const PopupMenuItem(
                              value: 'results',
                              child: _SlotMenuRow(
                                icon: Icons.leaderboard_rounded,
                                label: 'Submit / Edit Results',
                                color: AppColors.success,
                              ),
                            ),
                            PopupMenuItem(
                              value: 'proofs',
                              child: _SlotMenuRow(
                                icon: Icons.fact_check_outlined,
                                label: m.pendingProofsCount > 0
                                    ? 'Proofs (${m.pendingProofsCount} pending)'
                                    : 'Review Proofs',
                                color: AppColors.warning,
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'leaderboard',
                              child: _SlotMenuRow(
                                icon: Icons.emoji_events_outlined,
                                label: 'Match Leaderboard',
                                color: AppColors.accent,
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'import_teams',
                              child: _SlotMenuRow(
                                icon: Icons.download_rounded,
                                label: 'Import Confirmed Teams',
                                color: AppColors.primary,
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'slots',
                              child: _SlotMenuRow(
                                icon: Icons.format_list_numbered_rounded,
                                label: 'Manage Match Slots',
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'poster',
                              child: _SlotMenuRow(
                                icon: Icons.image_outlined,
                                label: 'Slot List Poster',
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'edit',
                              child: _SlotMenuRow(
                                icon: Icons.edit_rounded,
                                label: 'Edit Match',
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'room',
                              child: _SlotMenuRow(
                                icon: Icons.vpn_key_rounded,
                                label: 'Room Credentials',
                                color: AppColors.primary,
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: _SlotMenuRow(
                                icon: Icons.delete_outline_rounded,
                                label: 'Delete Match',
                                color: AppColors.error,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    if ((m.status != null && m.status!.isNotEmpty) ||
                        (m.scheduledAt != null && m.scheduledAt!.isNotEmpty) ||
                        m.pendingProofsCount > 0) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (m.status != null && m.status!.isNotEmpty)
                            ScrimMetaChip(
                              icon: Icons.flag_outlined,
                              label: m.status!.toUpperCase(),
                              color: ScrimColors.matchStatus(m.status),
                            ),
                          if (m.scheduledAt != null &&
                              m.scheduledAt!.isNotEmpty)
                            ScrimMetaChip(
                              icon: Icons.schedule_rounded,
                              label: ScrimFormatters.formatDateTimeShort(
                                m.scheduledAt,
                              ),
                              color: AppColors.accent,
                            ),
                          if (m.pendingProofsCount > 0)
                            GestureDetector(
                              onTap: () => showMatchProofsSheet(
                                context,
                                seriesId: widget.seriesId,
                                match: m,
                              ),
                              child: ScrimMetaChip(
                                icon: Icons.fact_check_outlined,
                                label:
                                    '${m.pendingProofsCount} proof(s) pending',
                                color: AppColors.warning,
                              ),
                            ),
                        ],
                      ),
                    ],
                    if (m.hasRoom) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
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
                                  if (m.roomId != null)
                                    GestureDetector(
                                      onTap: () {
                                        Clipboard.setData(
                                          ClipboardData(text: m.roomId!),
                                        );
                                        showScrimSnackBar(
                                          context,
                                          'Room ID copied',
                                        );
                                      },
                                      child: Text(
                                        'ID: ${m.roomId}',
                                        style:
                                            AppTextStyles.bodyMedium.copyWith(
                                          color: AppColors.textPrimary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  if (m.roomPassword != null)
                                    GestureDetector(
                                      onTap: () {
                                        Clipboard.setData(
                                          ClipboardData(text: m.roomPassword!),
                                        );
                                        showScrimSnackBar(
                                          context,
                                          'Password copied',
                                        );
                                      },
                                      child: Text(
                                        'Pass: ${m.roomPassword}',
                                        style: AppTextStyles.bodySmall.copyWith(
                                          color: AppColors.accent,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () {
                                Clipboard.setData(
                                  ClipboardData(text: shareText),
                                );
                                showScrimSnackBar(
                                  context,
                                  'Room message copied for sharing!',
                                );
                              },
                              tooltip: 'Copy formatted room message',
                              icon: const Icon(
                                Icons.copy_all_rounded,
                                size: 18,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ElevatedButton.icon(
                          onPressed: isMutating
                              ? null
                              : () => _onMatchResults(sr, s, m),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.success,
                            foregroundColor: AppColors.textPrimary,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                          ),
                          icon: const Icon(Icons.leaderboard_rounded, size: 15),
                          label: Text(
                            'Results',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed:
                              isMutating ? null : () => _onMatchSlots(s, m),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.cardBorder),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                          ),
                          icon: const Icon(
                            Icons.format_list_numbered_rounded,
                            size: 14,
                            color: AppColors.textPrimary,
                          ),
                          label: Text(
                            'Slots',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed:
                              isMutating ? null : () => _onEditMatch(s, m),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.cardBorder),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                          ),
                          icon: const Icon(
                            Icons.edit_rounded,
                            size: 14,
                            color: AppColors.textPrimary,
                          ),
                          label: Text(
                            'Edit',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed:
                              isMutating ? null : () => _onRoomSheet(s, m),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              color: AppColors.primary.withValues(alpha: 0.5),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                          ),
                          icon: const Icon(
                            Icons.vpn_key_rounded,
                            size: 15,
                            color: AppColors.primary,
                          ),
                          label: Text(
                            m.hasRoom ? 'Edit Room' : 'Set Room',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildStandingsTab(
    OrgScrimSeriesEntity? sr,
    OrgScrimSessionEntity s,
  ) {
    final rows = _liveStandings ?? s.standings;
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;

    return RefreshIndicator(
      onRefresh: _refreshStandings,
      color: AppColors.primary,
      backgroundColor: AppColors.cardBackground,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          bottomSafe + AppSpacing.xxl,
        ),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Slot Standings',
                  style: AppTextStyles.titleMedium.copyWith(fontSize: 15),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (s.publicLeaderboardUrl != null &&
                  s.publicLeaderboardUrl!.isNotEmpty)
                IconButton(
                  onPressed: () => _openPublicUrl(s.publicLeaderboardUrl!),
                  tooltip: 'Open public leaderboard',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.open_in_new_rounded,
                    size: 18,
                    color: AppColors.accent,
                  ),
                ),
              if (rows.isNotEmpty)
                TextButton.icon(
                  onPressed: () {
                    final items = rows
                        .asMap()
                        .entries
                        .map(
                          (e) => LeaderboardItemEntity(
                            id: e.key + 1,
                            teamId: e.key + 1,
                            teamName: e.value.teamName ?? 'Team',
                            matches: e.value.matches,
                            wins: e.value.wins,
                            kills: e.value.kills,
                            points: e.value.points,
                            rank: e.value.rank,
                            placementPoints: e.value.placementPoints,
                            killPoints: e.value.killPoints,
                          ),
                        )
                        .toList();
                    _openLeaderboardPoster(
                      sr,
                      s,
                      items,
                      title: s.slotLabel ?? sr?.name ?? 'Slot Standings',
                      id: s.groupId ?? s.id,
                      type: LeaderboardType.group,
                    );
                  },
                  icon: const Icon(
                    Icons.image_outlined,
                    size: 15,
                    color: AppColors.accent,
                  ),
                  label: Text(
                    'Poster',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              IconButton(
                onPressed: _loadingStandings ? null : _refreshStandings,
                tooltip: 'Refresh standings',
                visualDensity: VisualDensity.compact,
                icon: _loadingStandings
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary,
                        ),
                      )
                    : const Icon(
                        Icons.refresh_rounded,
                        size: 18,
                        color: AppColors.primary,
                      ),
              ),
            ],
          ),
          if (_standingsError != null) ...[
            const SizedBox(height: 6),
            ScrimErrorBanner(message: _standingsError!),
          ],
          const SizedBox(height: 8),
          if (_loadingStandings && rows.isEmpty)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            )
          else if (rows.isEmpty)
            Container(
              padding: const EdgeInsets.all(AppSpacing.xl),
              decoration: BoxDecoration(
                color: AppColors.cardBackground,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.leaderboard_outlined,
                    size: 34,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'No standings yet. Submit results from the Matches tab to generate the leaderboard.',
                    style: AppTextStyles.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                  if (s.matches.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    ElevatedButton.icon(
                      onPressed: () => _tabCtrl.animateTo(1),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.textPrimary,
                      ),
                      icon: const Icon(Icons.sports_esports_rounded, size: 15),
                      label: const Text('Go to Matches'),
                    ),
                  ],
                ],
              ),
            )
          else ...[
            if (rows.length >= 3) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: _SlotPodiumCard(
                      row: rows[1],
                      color: const Color(0xFFC0C0C0),
                      height: 84,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _SlotPodiumCard(
                      row: rows[0],
                      color: const Color(0xFFFFD700),
                      height: 100,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _SlotPodiumCard(
                      row: rows[2],
                      color: const Color(0xFFCD7F32),
                      height: 76,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            Container(
              decoration: BoxDecoration(
                color: AppColors.cardBackground,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 30,
                          child: Text('#', style: AppTextStyles.bodySmall),
                        ),
                        Expanded(
                          child: Text('TEAM', style: AppTextStyles.bodySmall),
                        ),
                        SizedBox(
                          width: 30,
                          child: Text(
                            'M',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.bodySmall,
                          ),
                        ),
                        SizedBox(
                          width: 30,
                          child: Text(
                            'W',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.bodySmall,
                          ),
                        ),
                        SizedBox(
                          width: 34,
                          child: Text(
                            'K',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.bodySmall,
                          ),
                        ),
                        SizedBox(
                          width: 44,
                          child: Text(
                            'PTS',
                            textAlign: TextAlign.right,
                            style: AppTextStyles.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(color: AppColors.divider, height: 1),
                  ...rows.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final r = entry.value;
                    final rankColor = switch (r.rank) {
                      1 => const Color(0xFFFFD700),
                      2 => const Color(0xFFC0C0C0),
                      3 => const Color(0xFFCD7F32),
                      _ => AppColors.textSecondary,
                    };
                    return Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 30,
                                child: Text(
                                  '#${r.rank}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: rankColor,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      r.teamName ?? 'Team',
                                      style: AppTextStyles.bodyMedium.copyWith(
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    if (r.placementPoints > 0 ||
                                        r.killPoints > 0)
                                      Text(
                                        'POS ${r.placementPoints} • KP ${r.killPoints}',
                                        style: AppTextStyles.bodySmall.copyWith(
                                          fontSize: 10,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              SizedBox(
                                width: 30,
                                child: Text(
                                  '${r.matches}',
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 30,
                                child: Text(
                                  '${r.wins}',
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 34,
                                child: Text(
                                  '${r.kills}',
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 44,
                                child: Text(
                                  '${r.points}',
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (idx < rows.length - 1)
                          const Divider(color: AppColors.divider, height: 1),
                      ],
                    );
                  }),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyBox(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          Icon(icon, size: 32, color: AppColors.textSecondary),
          const SizedBox(height: 8),
          Text(
            text,
            style: AppTextStyles.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _CompactActionPill extends StatelessWidget {
  const _CompactActionPill({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null;
    final c = disabled ? AppColors.textSecondary.withValues(alpha: 0.45) : color;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.full),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: disabled ? Colors.transparent : c.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(AppRadius.full),
            border: Border.all(
              color: disabled
                  ? AppColors.divider
                  : c.withValues(alpha: 0.45),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: c),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: c,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlotMenuRow extends StatelessWidget {
  const _SlotMenuRow({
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

class _SlotPodiumCard extends StatelessWidget {
  const _SlotPodiumCard({
    required this.row,
    required this.color,
    required this.height,
  });

  final OrgScrimStandingEntity row;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '#${row.rank}',
            style: TextStyle(
              fontSize: row.rank == 1 ? 15 : 13,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            row.teamName ?? 'Team',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${row.points} pts',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
