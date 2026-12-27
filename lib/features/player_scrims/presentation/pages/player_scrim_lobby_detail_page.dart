import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_constants.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/whatsapp_helper.dart';
import '../../../../core/widgets/portal_ui.dart';
import '../../domain/player_scrim_entity.dart';
import '../controller/player_scrim_controller.dart';
import '../widgets/player_scrim_sheets.dart';
import '../widgets/scrim_booking_sheet.dart';

class PlayerScrimLobbyDetailPage extends ConsumerStatefulWidget {
  const PlayerScrimLobbyDetailPage({
    super.key,
    required this.sessionId,
    this.initialTitle,
    this.seriesName,
  });

  final int sessionId;
  final String? initialTitle;
  final String? seriesName;

  @override
  ConsumerState<PlayerScrimLobbyDetailPage> createState() =>
      _PlayerScrimLobbyDetailPageState();
}

class _PlayerScrimLobbyDetailPageState
    extends ConsumerState<PlayerScrimLobbyDetailPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _lobby;
  Map<String, dynamic>? _myBooking;
  List<Map<String, dynamic>> _matches = const [];
  List<Map<String, dynamic>> _participants = const [];
  List<ScrimStandingRowEntity> _standings = const [];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    Future.microtask(_load);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  int _toInt(dynamic v, [int fb = 0]) =>
      v is int ? v : (v is num ? v.toInt() : (int.tryParse('$v') ?? fb));

  int? _toIntOrNull(dynamic v) =>
      v == null ? null : (v is int ? v : (v is num ? v.toInt() : int.tryParse('$v')));

  String? _str(dynamic v) {
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }

  void _snack(String msg, {bool isError = false}) {
    showPortalSnackBar(context, msg, isError: isError);
  }

  Future<void> _load() async {
    setState(() {
      _loading = _lobby == null;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).post(
        ApiConstants.playerScrimsLobby,
        data: {'session_id': widget.sessionId},
      );
      final data = res['data'] is Map
          ? Map<String, dynamic>.from(res['data'] as Map)
          : const <String, dynamic>{};

      final standingsRaw = (data['standings'] as List? ?? const [])
          .whereType<Map>()
          .map((e) {
        final r = Map<String, dynamic>.from(e);
        final team = r['team'] is Map
            ? Map<String, dynamic>.from(r['team'] as Map)
            : null;
        return ScrimStandingRowEntity(
          rank: _toInt(r['rank']),
          points: _toInt(r['points']),
          kills: _toInt(r['kills']),
          wins: _toInt(r['wins']),
          matches: _toInt(r['matches']),
          placementPoints: _toInt(r['placement_points']),
          killPoints: _toInt(r['kill_points']),
          teamName: _str(team?['name']),
          teamShortName: _str(team?['short_name']),
        );
      }).toList();

      if (!mounted) return;
      setState(() {
        _lobby = data['lobby'] is Map
            ? Map<String, dynamic>.from(data['lobby'] as Map)
            : null;
        _myBooking = data['my_booking'] is Map
            ? Map<String, dynamic>.from(data['my_booking'] as Map)
            : null;
        _matches = (data['matches'] as List? ?? const [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _participants = (data['participants'] as List? ?? const [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _standings = standingsRaw;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load lobby details.';
      });
    }
  }

  Future<void> _bookLobby() async {
    final l = _lobby;
    if (l == null) return;
    final waDigits = _str(l['whatsapp_number']);
    final adapted = ScrimSessionEntity(
      id: _toInt(l['id'], widget.sessionId),
      sessionDate: _str(l['session_date']),
      status: _str(l['status']),
      startsAt: _str(l['starts_at']),
      endsAt: _str(l['ends_at']),
      confirmedCount: _toInt(l['confirmed_count']),
      capacity: _toInt(l['capacity']),
      spotsLeft: _toInt(l['spots_left']),
      isFull: _toInt(l['capacity']) > 0 && _toInt(l['spots_left']) <= 0,
      isBookable: l['bookable'] == true,
      seriesId: _toIntOrNull(l['series_id']),
      seriesName: _str(l['series_name']) ?? widget.seriesName,
      seriesSlug: _str(l['series_slug']),
      seriesMode: _str(l['series_mode']),
      gameId: _toIntOrNull(l['game_id']),
      gameName: _str(l['game_name']),
      slotLabel: _str(l['slot_label']) ?? widget.initialTitle,
      maxPlayersPerTeam: _toInt(l['max_players_per_team'], 4),
      whatsappNumber: waDigits,
    );
    final res = await showScrimBookingSheet(context, ref: ref, session: adapted);
    if (!mounted || res == null) return;
    _snack(res.$2, isError: !res.$1);
    if (res.$1) {
      ref.read(playerScrimControllerProvider.notifier).fetchAll(refresh: true);
      if (waDigits != null && waDigits.isNotEmpty) {
        final refMatch =
            RegExp(r'SX-[A-Z0-9]+').firstMatch(res.$2.toUpperCase());
        final msg = WhatsAppHelper.buildSubmittedMessage(
          eventType: 'scrim',
          eventName: adapted.seriesName ?? 'Scrim',
          teamName: 'My Squad',
          lobbyLabel: adapted.slotLabel,
          referenceCode: refMatch?.group(0) ?? 'Submitted',
        );
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppColors.cardBackground,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              side: const BorderSide(color: AppColors.cardBorder),
            ),
            title: const Text(
              'Inform Organizer?',
              style: AppTextStyles.titleMedium,
            ),
            content: const Text(
              'Notify the organizer on WhatsApp that your squad booking is submitted.',
              style: AppTextStyles.bodySmall,
            ),
            actions: [
              TextButton(
                onPressed: () {
                  WhatsAppHelper.copyMessage(context, msg);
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
                    message: msg,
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
      await _load();
    }
  }

  Color _matchStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'live':
        return AppColors.liveStatus;
      case 'completed':
        return AppColors.success;
      case 'cancelled':
        return AppColors.error;
      default:
        return AppColors.upcomingStatus;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = _lobby;
    final title = _str(l?['slot_label']) ?? widget.initialTitle ?? 'Lobby Details';
    final seriesName = _str(l?['series_name']) ?? widget.seriesName;
    final sessionDate = _str(l?['session_date']);
    final timeRange = PlayerScrimFormatters.timeRange(
      _str(l?['starts_at']),
      _str(l?['ends_at']),
    );
    final status = (_str(l?['status']) ?? 'open').toLowerCase();
    final statusColor = status == 'live'
        ? AppColors.liveStatus
        : (status == 'completed'
            ? AppColors.success
            : (status == 'open' ? AppColors.primary : AppColors.warning));
    final confirmedCount = _toInt(l?['confirmed_count']);
    final capacity = _toInt(l?['capacity']);
    final fillRatio =
        capacity <= 0 ? 0.0 : (confirmedCount / capacity).clamp(0.0, 1.0);
    final capColor = fillRatio >= 1
        ? AppColors.error
        : (fillRatio >= 0.75 ? AppColors.warning : AppColors.success);
    final bookable = l?['bookable'] == true;
    final hasBooking = _myBooking != null;
    final myStatus = (_str(_myBooking?['status']) ?? '').toLowerCase();
    final isConfirmed = _myBooking?['is_confirmed'] == true;
    final closesLabel = _str(l?['booking_closes_label']);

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
              title,
              style: AppTextStyles.titleMedium,
              overflow: TextOverflow.ellipsis,
            ),
            if (seriesName != null || sessionDate != null)
              Text(
                [
                  if (seriesName != null) seriesName,
                  if (sessionDate != null)
                    PlayerScrimFormatters.chipDate(sessionDate),
                ].join(' • '),
                style: AppTextStyles.bodySmall.copyWith(fontSize: 11),
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _load,
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded, size: 20),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : (_error != null || l == null)
                ? PortalStateView.error(
                    message: _error ?? 'Lobby not found.',
                    onRetry: _load,
                  )
                : ResponsivePageBody(
                    maxWidth: 1040,
                    child: Column(
                    children: [
                      // ── Compact Lobby Summary Header ──
                      Container(
                        width: double.infinity,
                        color: AppColors.surface,
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          AppSpacing.xs,
                          AppSpacing.md,
                          AppSpacing.sm + 2,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                PlayerScrimPill(
                                  label: status.toUpperCase(),
                                  color: statusColor,
                                  showDot: status == 'open' || status == 'live',
                                ),
                                if (timeRange.isNotEmpty)
                                  PlayerScrimChip(
                                    icon: Icons.access_time_rounded,
                                    label: timeRange,
                                    color: AppColors.accent,
                                  ),
                                if (_str(l['game_name']) != null)
                                  PlayerScrimChip(
                                    icon: Icons.sports_esports_outlined,
                                    label: _str(l['game_name'])!,
                                  ),
                                if (closesLabel != null && bookable)
                                  PlayerScrimChip(
                                    icon: Icons.timer_off_outlined,
                                    label: 'Closes $closesLabel',
                                    color: AppColors.warning,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Text(
                                  '$confirmedCount/${capacity > 0 ? capacity : '∞'} Confirmed',
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const Spacer(),
                                if (capacity > 0)
                                  Text(
                                    '${_toInt(l['spots_left'])} spots left',
                                    style: AppTextStyles.bodySmall.copyWith(
                                      color: capColor,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            ClipRRect(
                              borderRadius:
                                  BorderRadius.circular(AppRadius.full),
                              child: LinearProgressIndicator(
                                value: capacity > 0 ? fillRatio : 0,
                                minHeight: 6,
                                backgroundColor: AppColors.background,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(capColor),
                              ),
                            ),
                            const SizedBox(height: 10),
                            if (hasBooking) ...[
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: (isConfirmed
                                          ? AppColors.success
                                          : AppColors.warning)
                                      .withValues(alpha: 0.14),
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.sm),
                                  border: Border.all(
                                    color: (isConfirmed
                                            ? AppColors.success
                                            : AppColors.warning)
                                        .withValues(alpha: 0.4),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      isConfirmed
                                          ? Icons.verified_rounded
                                          : Icons.hourglass_top_rounded,
                                      size: 16,
                                      color: isConfirmed
                                          ? AppColors.success
                                          : AppColors.warning,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        [
                                          myStatus.toUpperCase(),
                                          if (_str(_myBooking?['team_name']) !=
                                              null)
                                            _str(_myBooking?['team_name'])!,
                                          if (_myBooking?['slot'] != null)
                                            'Slot #${_myBooking?['slot']}',
                                          if (_str(_myBooking?[
                                                  'reference_code']) !=
                                              null)
                                            _str(_myBooking?['reference_code'])!,
                                        ].join(' • '),
                                        style: AppTextStyles.bodySmall.copyWith(
                                          color: AppColors.textPrimary,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 11.5,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (_str(l['whatsapp_number']) != null) ...[
                                const SizedBox(height: 8),
                                WhatsAppSupportButton(
                                  height: 40,
                                  label: 'Chat with Organizer on WhatsApp',
                                  onTap: () => WhatsAppHelper.openChat(
                                    context,
                                    whatsappDigits: _str(l['whatsapp_number'])!,
                                    message: WhatsAppHelper.buildInquiryMessage(
                                      eventType: 'scrim',
                                      eventName: seriesName ?? 'Scrim',
                                      slug: _str(l['series_slug']),
                                    ),
                                  ),
                                ),
                              ],
                            ] else
                              Row(
                                children: [
                                  Expanded(
                                    flex: 3,
                                    child: SizedBox(
                                      height: 42,
                                      child: ElevatedButton.icon(
                                        onPressed:
                                            bookable ? _bookLobby : null,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.primary,
                                          foregroundColor:
                                              AppColors.textPrimary,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                        ),
                                        icon: const Icon(
                                          Icons.flash_on_rounded,
                                          size: 16,
                                        ),
                                        label: Text(
                                          bookable
                                              ? 'Book Lobby'
                                              : (_str(l['not_bookable_reason']) ??
                                                  'Unavailable'),
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTextStyles.labelLarge,
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (_str(l['whatsapp_number']) != null) ...[
                                    const SizedBox(width: 8),
                                    Expanded(
                                      flex: 2,
                                      child: WhatsAppSupportButton(
                                        height: 42,
                                        label: 'WhatsApp',
                                        showArrow: false,
                                        onTap: () => WhatsAppHelper.openChat(
                                          context,
                                          whatsappDigits:
                                              _str(l['whatsapp_number'])!,
                                          message: WhatsAppHelper
                                              .buildInquiryMessage(
                                            eventType: 'scrim',
                                            eventName: seriesName ?? 'Scrim',
                                            slug: _str(l['series_slug']),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                          ],
                        ),
                      ),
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
                          tabs: [
                            Tab(text: 'Matches (${_matches.length})'),
                            Tab(text: 'Teams (${_participants.length})'),
                            Tab(text: 'Standings (${_standings.length})'),
                          ],
                        ),
                      ),
                      const Divider(color: AppColors.divider, height: 1),
                      Expanded(
                        child: TabBarView(
                          controller: _tabCtrl,
                          children: [
                            _buildMatchesTab(isConfirmed, seriesName),
                            _buildTeamsTab(),
                            _buildStandingsTab(),
                          ],
                        ),
                      ),
                    ],
                    ),
                  ),
      ),
    );
  }

  Widget _buildMatchesTab(bool isConfirmed, String? seriesName) {
    final myTeamId = _toIntOrNull(_myBooking?['team_id']);
    final myTeamName = _str(_myBooking?['team_name']) ?? 'Your Squad';
    final mySlot = _toIntOrNull(_myBooking?['slot']);

    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.primary,
      backgroundColor: AppColors.cardBackground,
      child: _matches.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.xl),
              children: const [
                SizedBox(height: 40),
                Icon(
                  Icons.sports_esports_outlined,
                  size: 40,
                  color: AppColors.textSecondary,
                ),
                SizedBox(height: AppSpacing.md),
                Text(
                  'No matches scheduled yet for this lobby.\nCheck back once the organizer adds the match timings.',
                  style: AppTextStyles.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              ],
            )
          : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.md),
              itemCount: _matches.length + (isConfirmed ? 0 : 1),
              itemBuilder: (_, i) {
                if (!isConfirmed && i == _matches.length) {
                  return Container(
                    margin: const EdgeInsets.only(top: 4),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 16,
                          color: AppColors.textSecondary,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Room ID & Password appear here automatically after your booking is confirmed.',
                            style: AppTextStyles.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final m = _matches[i];
                final matchId = _toInt(m['id']);
                final matchNumber = _toIntOrNull(m['match_number']);
                final matchTitle = _str(m['name']) ??
                    'Match #${matchNumber ?? matchId}';
                final mapName = _str(m['map']);
                final status = (_str(m['status']) ?? 'scheduled').toLowerCase();
                final statusColor = _matchStatusColor(status);
                final scheduledLabel = _str(m['scheduled_label']) ??
                    PlayerScrimFormatters.dateTimeShort(
                      _str(m['scheduled_at']),
                    );
                final roomPublished = m['room_published'] == true;
                final roomId = _str(m['room_id']);
                final roomPassword = _str(m['room_password']);
                final roomPublishedAt = _str(m['room_published_at']);

                final copyAll = [
                  '🎮 ${seriesName ?? 'TournaX Scrims'}',
                  'Match: $matchTitle${mapName != null ? ' ($mapName)' : ''}',
                  if (mySlot != null) 'Slot: #$mySlot',
                  if (roomId != null) 'Room ID: $roomId',
                  if (roomPassword != null) 'Password: $roomPassword',
                ].join('\n');

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.cardBackground,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: (isConfirmed && roomPublished)
                          ? AppColors.success.withValues(alpha: 0.45)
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
                              borderRadius:
                                  BorderRadius.circular(AppRadius.sm),
                            ),
                            child: Text(
                              'M${matchNumber ?? matchId}',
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
                              matchTitle,
                              style: AppTextStyles.titleMedium.copyWith(
                                fontSize: 15,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          PlayerScrimPill(
                            label: status.toUpperCase(),
                            color: statusColor,
                            showDot: status == 'live',
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          PlayerScrimChip(
                            icon: Icons.schedule_rounded,
                            label: scheduledLabel.isNotEmpty
                                ? scheduledLabel
                                : 'Time TBD',
                            color: AppColors.accent,
                          ),
                          if (mapName != null)
                            PlayerScrimChip(
                              icon: Icons.map_outlined,
                              label: mapName,
                            ),
                          if (isConfirmed)
                            PlayerScrimChip(
                              icon: roomPublished
                                  ? Icons.vpn_key_rounded
                                  : Icons.hourglass_empty_rounded,
                              label: roomPublished ? 'ROOM LIVE' : 'ROOM WAIT',
                              color: roomPublished
                                  ? AppColors.success
                                  : AppColors.textSecondary,
                            ),
                          if (isConfirmed && roomPublishedAt != null)
                            PlayerScrimChip(
                              icon: Icons.campaign_rounded,
                              label:
                                  'Sent ${PlayerScrimFormatters.dateTimeShort(roomPublishedAt)}',
                              color: AppColors.success,
                            ),
                        ],
                      ),
                      if (isConfirmed &&
                          roomPublished &&
                          (roomId != null || roomPassword != null)) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                            border: Border.all(color: AppColors.divider),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  if (roomId != null)
                                    ActionChip(
                                      avatar: const Icon(
                                        Icons.copy_rounded,
                                        size: 14,
                                        color: AppColors.primary,
                                      ),
                                      label: Text(
                                        'ID: $roomId',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      onPressed: () {
                                        Clipboard.setData(
                                          ClipboardData(text: roomId),
                                        );
                                        _snack('Room ID copied');
                                      },
                                    ),
                                  if (roomPassword != null)
                                    ActionChip(
                                      avatar: const Icon(
                                        Icons.copy_rounded,
                                        size: 14,
                                        color: AppColors.accent,
                                      ),
                                      label: Text(
                                        'Pass: $roomPassword',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      onPressed: () {
                                        Clipboard.setData(
                                          ClipboardData(text: roomPassword),
                                        );
                                        _snack('Password copied');
                                      },
                                    ),
                                ],
                              ),
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton.icon(
                                  onPressed: () {
                                    Clipboard.setData(
                                      ClipboardData(text: copyAll),
                                    );
                                    _snack('Room message copied for squad!');
                                  },
                                  icon: const Icon(
                                    Icons.copy_all_rounded,
                                    size: 16,
                                    color: AppColors.primary,
                                  ),
                                  label: const Text('Copy All'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (isConfirmed && myTeamId != null) ...[
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: () => showPlayerScrimProofSheet(
                            context,
                            match: ScrimRoomMatchEntity(
                              id: matchId,
                              matchNumber: matchNumber,
                              name: matchTitle,
                              map: mapName,
                              scheduledAt: _str(m['scheduled_at']),
                              status: status,
                              roomPublished: roomPublished,
                              roomId: roomId,
                              roomPassword: roomPassword,
                              roomPublishedAt: roomPublishedAt,
                            ),
                            teamId: myTeamId,
                            teamName: myTeamName,
                          ),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              color: AppColors.accent.withValues(alpha: 0.55),
                            ),
                          ),
                          icon: const Icon(
                            Icons.upload_file_rounded,
                            size: 16,
                            color: AppColors.accent,
                          ),
                          label: Text(
                            'Submit Proof / Dispute',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.accent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
    );
  }

  Widget _buildTeamsTab() {
    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.primary,
      backgroundColor: AppColors.cardBackground,
      child: _participants.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.xl),
              children: const [
                SizedBox(height: 40),
                Icon(
                  Icons.groups_outlined,
                  size: 40,
                  color: AppColors.textSecondary,
                ),
                SizedBox(height: AppSpacing.md),
                Text(
                  'No confirmed teams yet.',
                  style: AppTextStyles.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              ],
            )
          : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.md),
              itemCount: _participants.length,
              itemBuilder: (_, i) {
                final team = _participants[i];
                final slotNum = _toIntOrNull(team['slot_number']);
                final name = _str(team['name']) ?? 'Team';
                final tag = _str(team['short_name']);
                final players = (team['players'] as List? ?? const [])
                    .whereType<Map>()
                    .map((e) => Map<String, dynamic>.from(e))
                    .toList();

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: AppColors.cardBackground,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: ExpansionTile(
                    shape: const Border(),
                    collapsedShape: const Border(),
                    tilePadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 2,
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    leading: Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Text(
                        slotNum != null ? '#$slotNum' : '—',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    title: Text(
                      tag != null ? '$name [${tag.toUpperCase()}]' : name,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      '${players.length} player(s)',
                      style: AppTextStyles.bodySmall.copyWith(fontSize: 11),
                    ),
                    children: players.isEmpty
                        ? [
                            const Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Roster details not added yet.',
                                style: AppTextStyles.bodySmall,
                              ),
                            ),
                          ]
                        : players
                            .map(
                              (p) => Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.person_outline_rounded,
                                      size: 15,
                                      color: AppColors.textSecondary,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _str(p['name']) ?? 'Player',
                                        style: AppTextStyles.bodySmall.copyWith(
                                          color: AppColors.textPrimary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      (_str(p['role']) ?? 'player')
                                          .toUpperCase(),
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.accent,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                            .toList(),
                  ),
                );
              },
            ),
    );
  }

  Widget _buildStandingsTab() {
    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.primary,
      backgroundColor: AppColors.cardBackground,
      child: _standings.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.xl),
              children: const [
                SizedBox(height: 40),
                Icon(
                  Icons.leaderboard_outlined,
                  size: 40,
                  color: AppColors.textSecondary,
                ),
                SizedBox(height: AppSpacing.md),
                Text(
                  'No standings published for this lobby yet.',
                  style: AppTextStyles.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              ],
            )
          : ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [PlayerScrimStandingsTable(rows: _standings)],
            ),
    );
  }
}
