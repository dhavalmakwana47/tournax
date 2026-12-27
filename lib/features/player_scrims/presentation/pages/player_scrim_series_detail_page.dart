import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/whatsapp_helper.dart';
import '../../../../core/widgets/portal_ui.dart';
import '../../domain/player_scrim_entity.dart';
import '../controller/player_scrim_controller.dart';
import '../widgets/player_scrim_sheets.dart';
import '../widgets/scrim_booking_sheet.dart';
import 'player_scrim_lobby_detail_page.dart';

class PlayerScrimSeriesDetailPage extends ConsumerStatefulWidget {
  const PlayerScrimSeriesDetailPage({
    super.key,
    required this.seriesId,
    this.initialName,
  });

  final int seriesId;
  final String? initialName;

  @override
  ConsumerState<PlayerScrimSeriesDetailPage> createState() =>
      _PlayerScrimSeriesDetailPageState();
}

class _PlayerScrimSeriesDetailPageState
    extends ConsumerState<PlayerScrimSeriesDetailPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  ScrimSeriesDetailPayload? _detail;
  bool _loading = true;
  String? _error;
  bool _descExpanded = false;

  String _selectedDate = PlayerScrimController.todayIso();
  String _period = 'all';
  String? _customFrom;
  String? _customTo;
  bool _loadingStandings = false;
  List<ScrimStandingRowEntity> _standings = const [];
  final Set<int> _expandedSlots = {};
  final Map<int, Set<int>> _pollSelections = {};
  final Set<int> _votingPolls = {};

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 4, vsync: this);
    _loadDetail();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  void _snack(String msg, {bool isError = false}) {
    showPortalSnackBar(context, msg, isError: isError);
  }

  Future<void> _loadDetail({String? date}) async {
    final targetDate = date ?? _selectedDate;
    setState(() {
      _selectedDate = targetDate;
      _loading = _detail == null;
      _error = null;
    });
    try {
      final isToday = _period == 'today';
      final isCustom = _period == 'custom';
      final today = PlayerScrimController.todayIso();
      final payload = await ref
          .read(playerScrimControllerProvider.notifier)
          .fetchSeriesDetail(
            widget.seriesId,
            date: targetDate,
            period: (isToday || isCustom) ? 'custom' : _period,
            from: isToday ? today : (isCustom ? _customFrom : null),
            to: isToday ? today : (isCustom ? _customTo : null),
          );
      if (!mounted) return;
      setState(() {
        _detail = payload;
        _standings = payload.standings;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load scrim series details.';
      });
    }
  }

  Future<void> _loadStandings(String period, {String? from, String? to}) async {
    setState(() {
      _period = period;
      _customFrom = from;
      _customTo = to;
      _loadingStandings = true;
    });
    try {
      final isToday = period == 'today';
      final isCustom = period == 'custom';
      final today = PlayerScrimController.todayIso();
      final rows = await ref
          .read(playerScrimControllerProvider.notifier)
          .fetchSeriesStandings(
            widget.seriesId,
            period: (isToday || isCustom) ? 'custom' : period,
            from: isToday ? today : (isCustom ? from : null),
            to: isToday ? today : (isCustom ? to : null),
          );
      if (!mounted) return;
      setState(() {
        _standings = rows;
        _loadingStandings = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingStandings = false);
      _snack('Could not load standings.', isError: true);
    }
  }

  Future<void> _pickCustomRange() async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 30)),
    );
    if (range == null || !mounted) return;
    _loadStandings(
      'custom',
      from: PlayerScrimFormatters.isoDate(range.start),
      to: PlayerScrimFormatters.isoDate(range.end),
    );
  }

  Future<void> _pickSlotDate() async {
    final now = DateTime.now();
    final initial = DateTime.tryParse(_selectedDate) ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now.subtract(const Duration(days: 30)),
      lastDate: now.add(const Duration(days: 90)),
    );
    if (picked == null || !mounted) return;
    _loadDetail(date: PlayerScrimFormatters.isoDate(picked));
  }

  Future<void> _bookSlot(ScrimSeriesEntity series, ScrimDetailSlotEntity slot) async {
    final adapted = ScrimSessionEntity(
      id: slot.id,
      sessionDate: slot.sessionDate,
      status: slot.status,
      startsAt: slot.startsAt,
      endsAt: slot.endsAt,
      confirmedCount: slot.confirmedCount,
      capacity: slot.capacity,
      spotsLeft: slot.spotsLeft,
      isFull: slot.spotsLeft <= 0,
      isBookable: slot.bookable,
      seriesId: series.id,
      seriesName: series.name,
      seriesSlug: series.slug,
      seriesMode: series.mode,
      gameId: series.gameId,
      gameName: series.gameName,
      slotLabel: slot.slotLabel,
      maxPlayersPerTeam: series.maxPlayersPerTeam,
      whatsappNumber: series.whatsappNumber,
    );
    final res = await showScrimBookingSheet(context, ref: ref, session: adapted);
    if (!mounted || res == null) return;
    _snack(res.$2, isError: !res.$1);
    if (res.$1) {
      if (series.whatsappNumber != null && series.whatsappNumber!.isNotEmpty) {
        final msg = WhatsAppHelper.buildSubmittedMessage(
          eventType: 'scrim',
          eventName: series.name,
          teamName: 'My Squad',
          lobbyLabel: slot.slotLabel,
          referenceCode: _extractRef(res.$2),
        );
        await _showWaDialog(series.whatsappNumber!, msg);
      }
      _loadDetail();
    }
  }

  String _extractRef(String text) {
    final m = RegExp(r'SX-[A-Z0-9]+').firstMatch(text.toUpperCase());
    return m?.group(0) ?? 'Submitted';
  }

  Future<void> _showWaDialog(String waDigits, String message) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: const BorderSide(color: AppColors.cardBorder),
        ),
        title: const Text('Inform Organizer?', style: AppTextStyles.titleMedium),
        content: const Text(
          'Let the scrim organizer know your squad booking is submitted via WhatsApp.',
          style: AppTextStyles.bodySmall,
        ),
        actions: [
          TextButton(
            onPressed: () {
              WhatsAppHelper.copyMessage(context, message);
              Navigator.of(ctx).pop();
            },
            child: const Text('Copy Msg', style: AppTextStyles.link),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(ctx).pop();
              WhatsAppHelper.openChat(
                context,
                whatsappDigits: waDigits,
                message: message,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF16A34A),
              foregroundColor: Colors.white,
            ),
            icon: const WhatsAppIcon(size: 16),
            label: const Text('WhatsApp'),
          ),
        ],
      ),
    );
  }

  Future<void> _submitVote(ScrimPollEntity poll) async {
    final selected = _pollSelections[poll.id]?.toList() ?? const [];
    if (selected.isEmpty) {
      _snack('Select at least one option first.', isError: true);
      return;
    }
    setState(() => _votingPolls.add(poll.id));
    final (ok, msg, updated) = await ref
        .read(playerScrimControllerProvider.notifier)
        .votePoll(
          seriesId: widget.seriesId,
          pollId: poll.id,
          optionIds: selected,
        );
    if (!mounted) return;
    setState(() {
      _votingPolls.remove(poll.id);
      if (ok && updated != null && _detail != null) {
        final nextPolls = _detail!.polls
            .map((p) => p.id == updated.id ? updated : p)
            .toList();
        _detail = ScrimSeriesDetailPayload(
          series: _detail!.series,
          organizer: _detail!.organizer,
          pointSystem: _detail!.pointSystem,
          publicUrl: _detail!.publicUrl,
          date: _detail!.date,
          sessionDates: _detail!.sessionDates,
          slots: _detail!.slots,
          standings: _detail!.standings,
          polls: nextPolls,
        );
      }
    });
    _snack(msg, isError: !ok);
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final d = _detail;
    final series = d?.series;
    final publicUrl = d?.publicUrl ??
        ((series?.slug != null && series!.slug!.isNotEmpty)
            ? 'https://tournax.in/scrims/${series.slug}'
            : null);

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
              series?.name ?? widget.initialName ?? 'Scrim Series',
              style: AppTextStyles.titleMedium,
              overflow: TextOverflow.ellipsis,
            ),
            if (series != null)
              Text(
                [
                  if (series.gameName != null) series.gameName!,
                  if (series.mode != null) series.mode!.toUpperCase(),
                  PlayerScrimFormatters.daysSummary(series.daysOfWeek),
                ].join(' • '),
                style: AppTextStyles.bodySmall.copyWith(fontSize: 11),
              ),
          ],
        ),
        actions: [
          if (publicUrl != null) ...[
            IconButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: publicUrl));
                _snack('Public scrim link copied!');
              },
              tooltip: 'Copy link',
              icon: const Icon(Icons.link_rounded, size: 20),
            ),
            IconButton(
              onPressed: () => _openUrl(publicUrl),
              tooltip: 'Open web page',
              icon: const Icon(
                Icons.open_in_new_rounded,
                size: 19,
                color: AppColors.accent,
              ),
            ),
          ],
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : _error != null || d == null
              ? PortalStateView.error(
                  message: _error ?? 'Series not found.',
                  onRetry: _loadDetail,
                )
              : ResponsivePageBody(
                  maxWidth: 1040,
                  child: Column(
                  children: [
                    // ── Compact Series Hero ──
                    Container(
                      width: double.infinity,
                      color: AppColors.surface,
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              PlayerScrimPill(
                                label: d.series.autoConfirm
                                    ? 'AUTO-CONFIRM'
                                    : 'MANUAL APPROVAL',
                                color: d.series.autoConfirm
                                    ? AppColors.success
                                    : AppColors.warning,
                              ),
                              PlayerScrimChip(
                                icon: Icons.sports_esports_outlined,
                                label:
                                    '${d.series.matchesPerSession} matches/lobby',
                              ),
                              PlayerScrimChip(
                                icon: Icons.groups_outlined,
                                label:
                                    '${d.series.maxTeamsPerSlot} teams • ${d.series.maxPlayersPerTeam}p',
                              ),
                            ],
                          ),
                          if (d.series.description != null &&
                              d.series.description!.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            GestureDetector(
                              onTap: () => setState(
                                () => _descExpanded = !_descExpanded,
                              ),
                              child: Text(
                                d.series.description!,
                                maxLines: _descExpanded ? null : 2,
                                overflow: _descExpanded
                                    ? TextOverflow.visible
                                    : TextOverflow.ellipsis,
                                style: AppTextStyles.bodySmall
                                    .copyWith(height: 1.4),
                              ),
                            ),
                          ],
                          if (d.series.whatsappNumber != null &&
                              d.series.whatsappNumber!.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            WhatsAppSupportButton(
                              height: 40,
                              label: 'Chat with Organizer on WhatsApp',
                              onTap: () => WhatsAppHelper.openChat(
                                context,
                                whatsappDigits: d.series.whatsappNumber!,
                                message: WhatsAppHelper.buildInquiryMessage(
                                  eventType: 'scrim',
                                  eventName: d.series.name,
                                  slug: d.series.slug,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    // ── Sticky 4-Tab Bar ──
                    Container(
                      color: AppColors.surface,
                      child: TabBar(
                        controller: _tabCtrl,
                        isScrollable: true,
                        tabAlignment: TabAlignment.start,
                        indicatorColor: AppColors.primary,
                        indicatorWeight: 3,
                        labelColor: AppColors.primary,
                        unselectedLabelColor: AppColors.textSecondary,
                        labelStyle: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                        tabs: [
                          Tab(text: 'Lobbies (${d.slots.length})'),
                          const Tab(text: 'Standings'),
                          const Tab(text: 'Rules & Info'),
                          Tab(text: 'Polls (${d.polls.length})'),
                        ],
                      ),
                    ),
                    const Divider(color: AppColors.divider, height: 1),
                    Expanded(
                      child: TabBarView(
                        controller: _tabCtrl,
                        children: [
                          _buildSlotsTab(d),
                          _buildStandingsTab(),
                          _buildRulesInfoTab(d),
                          _buildPollsTab(d),
                        ],
                      ),
                    ),
                  ],
                  ),
                ),
    );
  }

  Widget _buildSlotsTab(ScrimSeriesDetailPayload d) {
    final now = DateTime.now();
    final defaults = List.generate(
      4,
      (i) => PlayerScrimFormatters.isoDate(
        DateTime(now.year, now.month, now.day).add(Duration(days: i)),
      ),
    );
    final allDates = <String>{
      ...defaults,
      _selectedDate,
      ...d.sessionDates,
    }.toList()
      ..sort();
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;

    return RefreshIndicator(
      onRefresh: () => _loadDetail(),
      color: AppColors.primary,
      backgroundColor: AppColors.cardBackground,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          bottomSafe + AppSpacing.xl,
        ),
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ...allDates.map((iso) {
                  final selected = iso == _selectedDate;
                  final hasSlot = d.sessionDates.contains(iso);
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () => _loadDetail(date: iso),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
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
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (hasSlot) ...[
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
                              PlayerScrimFormatters.chipDate(iso),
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
                IconButton(
                  onPressed: _pickSlotDate,
                  icon: const Icon(
                    Icons.calendar_month_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (d.slots.isEmpty)
            Container(
              padding: const EdgeInsets.all(AppSpacing.xl),
              decoration: BoxDecoration(
                color: AppColors.cardBackground,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: const Text(
                'No lobbies scheduled for this date. Try another date with a green dot.',
                style: AppTextStyles.bodyMedium,
                textAlign: TextAlign.center,
              ),
            )
          else
            ...d.slots.map((slot) {
              final expanded = _expandedSlots.contains(slot.id);
              final timeStr = PlayerScrimFormatters.timeRange(
                slot.startsAt,
                slot.endsAt,
              );
              final capColor = slot.fillRatio >= 1
                  ? AppColors.error
                  : (slot.fillRatio >= 0.75
                      ? AppColors.warning
                      : AppColors.success);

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
                            slot.slotLabel,
                            style: AppTextStyles.titleMedium,
                          ),
                        ),
                        PlayerScrimPill(
                          label: slot.bookable
                              ? '${slot.spotsLeft} LEFT'
                              : slot.status.toUpperCase(),
                          color: slot.bookable
                              ? AppColors.success
                              : AppColors.textSecondary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (timeStr.isNotEmpty)
                          PlayerScrimChip(
                            icon: Icons.access_time_rounded,
                            label: timeStr,
                            color: AppColors.accent,
                          ),
                        if (slot.bookingClosesLabel != null &&
                            slot.bookable)
                          PlayerScrimChip(
                            icon: Icons.timer_off_outlined,
                            label: 'Closes ${slot.bookingClosesLabel}',
                            color: AppColors.warning,
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Text(
                          '${slot.confirmedCount}/${slot.capacity} Confirmed',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        if (slot.capacity > 0)
                          Text(
                            '${(slot.fillRatio * 100).round()}% full',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: capColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.full),
                      child: LinearProgressIndicator(
                        value: slot.fillRatio,
                        minHeight: 6,
                        backgroundColor: AppColors.surface,
                        valueColor: AlwaysStoppedAnimation<Color>(capColor),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ElevatedButton.icon(
                          onPressed: slot.bookable
                              ? () => _bookSlot(d.series, slot)
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.textPrimary,
                          ),
                          icon: const Icon(Icons.flash_on_rounded, size: 15),
                          label: Text(
                            slot.bookable
                                ? 'Book Lobby'
                                : (slot.notBookableReason ?? 'Unavailable'),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => PlayerScrimLobbyDetailPage(
                                sessionId: slot.id,
                                initialTitle: slot.slotLabel,
                                seriesName: d.series.name,
                              ),
                            ),
                          ),
                          icon: const Icon(
                            Icons.schedule_rounded,
                            size: 15,
                            color: AppColors.primary,
                          ),
                          label: const Text('Matches & Details'),
                        ),
                        if (slot.participants.isNotEmpty)
                          OutlinedButton.icon(
                            onPressed: () => setState(() {
                              if (expanded) {
                                _expandedSlots.remove(slot.id);
                              } else {
                                _expandedSlots.add(slot.id);
                              }
                            }),
                            icon: Icon(
                              expanded
                                  ? Icons.expand_less_rounded
                                  : Icons.groups_rounded,
                              size: 16,
                            ),
                            label: Text(
                              'Teams (${slot.participants.length})',
                            ),
                          ),
                        if (slot.hasStandings)
                          OutlinedButton.icon(
                            onPressed: () => showPlayerScrimStandingsSheet(
                              context,
                              ref: ref,
                              sessionId: slot.id,
                              title: '${slot.slotLabel} Standings',
                            ),
                            icon: const Icon(
                              Icons.leaderboard_rounded,
                              size: 15,
                              color: AppColors.accent,
                            ),
                            label: const Text('Standings'),
                          ),
                      ],
                    ),
                    if (expanded && slot.participants.isNotEmpty) ...[
                      const Divider(color: AppColors.divider, height: 20),
                      ...slot.participants.map(
                        (team) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            children: [
                              Container(
                                width: 32,
                                alignment: Alignment.center,
                                padding: const EdgeInsets.symmetric(vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.sm),
                                ),
                                child: Text(
                                  team.slotNumber != null
                                      ? '#${team.slotNumber}'
                                      : '—',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  [
                                    team.name,
                                    if (team.shortName != null)
                                      '[${team.shortName!.toUpperCase()}]',
                                  ].join(' '),
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Text(
                                '${team.playersCount}p',
                                style: AppTextStyles.bodySmall
                                    .copyWith(fontSize: 10),
                              ),
                            ],
                          ),
                        ),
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

  Widget _buildStandingsTab() {
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;
    const periods = [
      ('all', 'All Time'),
      ('today', 'Today'),
      ('7d', 'Last 7 Days'),
      ('30d', 'Last 30 Days'),
      ('custom', 'Custom'),
    ];

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        bottomSafe + AppSpacing.xl,
      ),
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: periods.map((p) {
              final selected = _period == p.$1;
              final label = p.$1 == 'custom' &&
                      selected &&
                      _customFrom != null &&
                      _customTo != null
                  ? '${PlayerScrimFormatters.shortDate(_customFrom)} – ${PlayerScrimFormatters.shortDate(_customTo)}'
                  : p.$2;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: _loadingStandings
                      ? null
                      : () {
                          if (p.$1 == 'custom') {
                            _pickCustomRange();
                          } else {
                            _loadStandings(p.$1);
                          }
                        },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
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
                      ),
                    ),
                    child: Text(
                      label,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: selected
                            ? AppColors.primary
                            : AppColors.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (_loadingStandings)
          const Padding(
            padding: EdgeInsets.all(AppSpacing.xl),
            child: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          )
        else if (_standings.isEmpty)
          Container(
            padding: const EdgeInsets.all(AppSpacing.xl),
            decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: const Text(
              'No cumulative standings found for this period yet.',
              style: AppTextStyles.bodyMedium,
              textAlign: TextAlign.center,
            ),
          )
        else
          PlayerScrimStandingsTable(rows: _standings),
      ],
    );
  }

  Widget _buildRulesInfoTab(ScrimSeriesDetailPayload d) {
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;
    final org = d.organizer;
    final ps = d.pointSystem;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        bottomSafe + AppSpacing.xl,
      ),
      children: [
        if (org != null) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Organizer', style: AppTextStyles.titleMedium),
                const SizedBox(height: 6),
                Text(
                  org.displayName,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (org.contactEmail != null) ...[
                  const SizedBox(height: 2),
                  Text(org.contactEmail!, style: AppTextStyles.bodySmall),
                ],
                if (org.description != null) ...[
                  const SizedBox(height: 6),
                  Text(org.description!, style: AppTextStyles.bodySmall),
                ],
                if (org.links.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: org.links
                        .map(
                          (link) => ActionChip(
                            avatar: const Icon(Icons.link_rounded, size: 14),
                            label: Text(link.title),
                            onPressed: () => _openUrl(link.url),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (ps != null) ...[
          Container(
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
                    const Icon(
                      Icons.calculate_rounded,
                      size: 18,
                      color: AppColors.accent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(ps.name, style: AppTextStyles.titleMedium),
                    ),
                    PlayerScrimPill(
                      label: '${ps.killPoint} pt / kill',
                      color: AppColors.accent,
                    ),
                  ],
                ),
                if (ps.rules.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ps.rules
                        .map(
                          (r) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                              border: Border.all(color: AppColors.divider),
                            ),
                            child: Text(
                              '#${r.placement}: ${r.placementPoints} pts',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (d.series.slots.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Daily Lobby Schedule', style: AppTextStyles.titleMedium),
                const SizedBox(height: 8),
                ...d.series.slots.map(
                  (sl) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            sl.label,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          PlayerScrimFormatters.timeRange(
                            sl.startTime,
                            sl.endTime,
                          ),
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${sl.capacity} teams',
                          style: AppTextStyles.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildPollsTab(ScrimSeriesDetailPayload d) {
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;
    if (d.polls.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: Text(
            'No polls posted for this scrim series yet.',
            style: AppTextStyles.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return ListView.builder(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        bottomSafe + AppSpacing.xl,
      ),
      itemCount: d.polls.length,
      itemBuilder: (_, i) {
        final poll = d.polls[i];
        final selected =
            _pollSelections[poll.id] ?? poll.userVotedOptionIds.toSet();
        final voting = _votingPolls.contains(poll.id);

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
                      style: AppTextStyles.titleMedium.copyWith(fontSize: 15),
                    ),
                  ),
                  PlayerScrimPill(
                    label: poll.isOpen ? 'OPEN' : 'CLOSED',
                    color: poll.isOpen
                        ? AppColors.success
                        : AppColors.textSecondary,
                  ),
                ],
              ),
              if (poll.description != null && poll.description!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(poll.description!, style: AppTextStyles.bodySmall),
              ],
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (poll.scopeLabel != null)
                    PlayerScrimChip(
                      icon: Icons.layers_outlined,
                      label: poll.scopeLabel!,
                    ),
                  PlayerScrimChip(
                    icon: Icons.how_to_vote_outlined,
                    label: '${poll.totalVotes} votes',
                    color: AppColors.accent,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ...poll.options.map((opt) {
                final isPicked = selected.contains(opt.id);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: GestureDetector(
                    onTap: (!poll.canVote || !poll.isOpen || voting)
                        ? null
                        : () {
                            setState(() {
                              final next = Set<int>.from(
                                _pollSelections[poll.id] ??
                                    poll.userVotedOptionIds,
                              );
                              if (poll.allowMultiple) {
                                if (next.contains(opt.id)) {
                                  next.remove(opt.id);
                                } else {
                                  next.add(opt.id);
                                }
                              } else {
                                next
                                  ..clear()
                                  ..add(opt.id);
                              }
                              _pollSelections[poll.id] = next;
                            });
                          },
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isPicked
                            ? AppColors.primary.withValues(alpha: 0.14)
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        border: Border.all(
                          color: isPicked
                              ? AppColors.primary
                              : AppColors.divider,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  opt.label,
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: isPicked
                                        ? FontWeight.w800
                                        : FontWeight.w600,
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
                          const SizedBox(height: 5),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadius.full),
                            child: LinearProgressIndicator(
                              value: (opt.percentage / 100).clamp(0.0, 1.0),
                              minHeight: 5,
                              backgroundColor: AppColors.background,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              if (poll.canVote && poll.isOpen)
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton.icon(
                    onPressed: voting ? null : () => _submitVote(poll),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.textPrimary,
                    ),
                    icon: const Icon(Icons.how_to_vote_rounded, size: 15),
                    label: Text(
                      voting
                          ? 'Voting...'
                          : (poll.hasVoted ? 'Update Vote' : 'Submit Vote'),
                    ),
                  ),
                )
              else if (poll.cannotVoteReason != null)
                Text(
                  poll.cannotVoteReason!,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.warning,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
