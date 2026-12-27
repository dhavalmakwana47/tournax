import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/organizer_scrim_entity.dart';
import '../controller/organizer_scrim_controller.dart';
import 'scrim_ui_helpers.dart';

class _PlayerStatRow {
  _PlayerStatRow({
    required this.playerId,
    required this.playerName,
    int kills = 0,
    int assists = 0,
    int damage = 0,
    int headshots = 0,
    int revives = 0,
    int healing = 0,
    int survivalTime = 0,
    int finishes = 0,
  })  : killsCtrl = TextEditingController(text: kills == 0 ? '' : '$kills'),
        assistsCtrl = TextEditingController(text: assists == 0 ? '' : '$assists'),
        damageCtrl = TextEditingController(text: damage == 0 ? '' : '$damage'),
        headshotsCtrl =
            TextEditingController(text: headshots == 0 ? '' : '$headshots'),
        revivesCtrl = TextEditingController(text: revives == 0 ? '' : '$revives'),
        healingCtrl = TextEditingController(text: healing == 0 ? '' : '$healing'),
        survivalCtrl =
            TextEditingController(text: survivalTime == 0 ? '' : '$survivalTime'),
        finishesCtrl =
            TextEditingController(text: finishes == 0 ? '' : '$finishes');

  final int playerId;
  final String playerName;
  final TextEditingController killsCtrl;
  final TextEditingController assistsCtrl;
  final TextEditingController damageCtrl;
  final TextEditingController headshotsCtrl;
  final TextEditingController revivesCtrl;
  final TextEditingController healingCtrl;
  final TextEditingController survivalCtrl;
  final TextEditingController finishesCtrl;

  Map<String, dynamic> toJson() => {
        'player_id': playerId,
        'kills': int.tryParse(killsCtrl.text.trim()) ?? 0,
        'assists': int.tryParse(assistsCtrl.text.trim()) ?? 0,
        'damage': int.tryParse(damageCtrl.text.trim()) ?? 0,
        'headshots': int.tryParse(headshotsCtrl.text.trim()) ?? 0,
        'revives': int.tryParse(revivesCtrl.text.trim()) ?? 0,
        'healing': int.tryParse(healingCtrl.text.trim()) ?? 0,
        'survival_time': int.tryParse(survivalCtrl.text.trim()) ?? 0,
        'finishes': int.tryParse(finishesCtrl.text.trim()) ?? 0,
      };

  void dispose() {
    killsCtrl.dispose();
    assistsCtrl.dispose();
    damageCtrl.dispose();
    headshotsCtrl.dispose();
    revivesCtrl.dispose();
    healingCtrl.dispose();
    survivalCtrl.dispose();
    finishesCtrl.dispose();
  }
}

class _TeamResultRow {
  _TeamResultRow({
    required this.teamId,
    required this.teamName,
    this.teamShortName,
    this.slot,
    int rank = 1,
    int kills = 0,
    int bonusPoints = 0,
    int penaltyPoints = 0,
    int survivalTime = 0,
    this.placementPoints,
    this.killPoints,
    this.totalPoints,
    List<_PlayerStatRow>? players,
  })  : rankCtrl = TextEditingController(text: '$rank'),
        killsCtrl = TextEditingController(text: '$kills'),
        bonusCtrl = TextEditingController(
          text: bonusPoints == 0 ? '' : '$bonusPoints',
        ),
        penaltyCtrl = TextEditingController(
          text: penaltyPoints == 0 ? '' : '$penaltyPoints',
        ),
        survivalCtrl = TextEditingController(
          text: survivalTime == 0 ? '' : '$survivalTime',
        ),
        players = players ?? [];

  final int teamId;
  final String teamName;
  final String? teamShortName;
  final int? slot;
  final TextEditingController rankCtrl;
  final TextEditingController killsCtrl;
  final TextEditingController bonusCtrl;
  final TextEditingController penaltyCtrl;
  final TextEditingController survivalCtrl;
  final int? placementPoints;
  final int? killPoints;
  final int? totalPoints;
  final List<_PlayerStatRow> players;
  bool loadingPlayers = false;
  bool expanded = false;

  void dispose() {
    rankCtrl.dispose();
    killsCtrl.dispose();
    bonusCtrl.dispose();
    penaltyCtrl.dispose();
    survivalCtrl.dispose();
    for (final p in players) {
      p.dispose();
    }
  }
}

Future<ScrimActionResult?> showScrimMatchResultsSheet(
  BuildContext context, {
  required int seriesId,
  int? tournamentId,
  required OrgScrimSessionEntity session,
  required OrgScrimMatchEntity match,
}) {
  return showModalBottomSheet<ScrimActionResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.94,
      child: _MatchResultsSheetBody(
        seriesId: seriesId,
        tournamentId: tournamentId,
        session: session,
        match: match,
      ),
    ),
  );
}

class _MatchResultsSheetBody extends ConsumerStatefulWidget {
  const _MatchResultsSheetBody({
    required this.seriesId,
    this.tournamentId,
    required this.session,
    required this.match,
  });

  final int seriesId;
  final int? tournamentId;
  final OrgScrimSessionEntity session;
  final OrgScrimMatchEntity match;

  @override
  ConsumerState<_MatchResultsSheetBody> createState() =>
      _MatchResultsSheetBodyState();
}

class _MatchResultsSheetBodyState
    extends ConsumerState<_MatchResultsSheetBody> {
  final _scrollCtrl = ScrollController();
  final List<_TeamResultRow> _rows = [];
  bool _loading = true;
  bool _hasExisting = false;
  bool _submitting = false;
  String? _loadError;
  String? _generalError;
  Map<String, String> _serverErrors = const {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  int _toInt(dynamic v, [int fallback = 0]) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v.trim()) ?? fallback;
    return fallback;
  }

  int? _toIntOrNull(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v.trim());
    return null;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    for (final r in _rows) {
      r.dispose();
    }
    _rows.clear();

    List<Map<String, dynamic>> existing = const [];
    try {
      existing = await ref
          .read(organizerScrimControllerProvider.notifier)
          .fetchMatchResults(widget.match.id);
    } catch (e) {
      // Allow filling from confirmed teams even if results endpoint returns empty/404
      _loadError = null;
    }

    if (!mounted) return;

    final seenTeamIds = <int>{};
    _hasExisting = existing.isNotEmpty;

    final confirmedBookings = widget.session.bookings
        .where((b) => b.isConfirmed && b.teamId != null)
        .toList();
    final bookingByTeamId = {
      for (final b in confirmedBookings) b.teamId!: b,
    };

    for (final r in existing) {
      final tid = _toInt(r['team_id']);
      if (tid <= 0 || seenTeamIds.contains(tid)) continue;
      seenTeamIds.add(tid);
      final booking = bookingByTeamId[tid];
      final rawPlayers = r['players'];
      final savedPlayers = <_PlayerStatRow>[];
      if (rawPlayers is List) {
        for (final p in rawPlayers) {
          if (p is! Map) continue;
          final pid = _toInt(p['player_id']);
          if (pid <= 0) continue;
          savedPlayers.add(
            _PlayerStatRow(
              playerId: pid,
              playerName: (p['player_name'] as String?)?.trim().isNotEmpty == true
                  ? (p['player_name'] as String).trim()
                  : 'Player #$pid',
              kills: _toInt(p['kills']),
              assists: _toInt(p['assists']),
              damage: _toInt(p['damage']),
              headshots: _toInt(p['headshots']),
              revives: _toInt(p['revives']),
              healing: _toInt(p['healing']),
              survivalTime: _toInt(p['survival_time']),
              finishes: _toInt(p['finishes']),
            ),
          );
        }
      }

      _rows.add(
        _TeamResultRow(
          teamId: tid,
          teamName: (r['team_name'] as String?)?.trim().isNotEmpty == true
              ? (r['team_name'] as String).trim()
              : (booking?.teamName ?? 'Team #$tid'),
          teamShortName:
              (r['team_short_name'] as String?) ?? booking?.teamShortName,
          slot: booking?.slot,
          rank: _toInt(r['rank'], 1),
          kills: _toInt(r['kills']),
          bonusPoints: _toInt(r['bonus_points']),
          penaltyPoints: _toInt(r['penalty_points']),
          survivalTime: _toInt(r['survival_time']),
          placementPoints: _toIntOrNull(r['placement_points']),
          killPoints: _toIntOrNull(r['kill_points']),
          totalPoints: _toIntOrNull(r['total_points']),
          players: savedPlayers,
        ),
      );
    }

    // Add any confirmed teams not yet present in saved results
    var nextRank = _rows.length + 1;
    for (final b in confirmedBookings) {
      final tid = b.teamId!;
      if (seenTeamIds.contains(tid)) continue;
      seenTeamIds.add(tid);
      _rows.add(
        _TeamResultRow(
          teamId: tid,
          teamName: b.teamName ?? 'Team #$tid',
          teamShortName: b.teamShortName,
          slot: b.slot,
          rank: nextRank++,
        ),
      );
    }

    _rows.sort(
      (a, b) =>
          (int.tryParse(a.rankCtrl.text) ?? 999)
              .compareTo(int.tryParse(b.rankCtrl.text) ?? 999),
    );

    setState(() => _loading = false);
  }

  void _sortByRank() {
    setState(() {
      _rows.sort(
        (a, b) =>
            (int.tryParse(a.rankCtrl.text) ?? 999)
                .compareTo(int.tryParse(b.rankCtrl.text) ?? 999),
      );
    });
  }

  Future<void> _loadPlayersForRow(_TeamResultRow row) async {
    // Prefer embedded roster returned directly by /organizer/scrims/show
    final booking = widget.session.bookings
        .where((b) => b.teamId == row.teamId)
        .firstOrNull;
    if (booking != null && booking.players.isNotEmpty) {
      final existingIds = row.players.map((p) => p.playerId).toSet();
      var added = 0;
      for (final p in booking.players) {
        if (existingIds.contains(p.id)) continue;
        row.players.add(
          _PlayerStatRow(playerId: p.id, playerName: p.name),
        );
        added++;
      }
      setState(() {});
      if (added == 0) {
        showScrimSnackBar(context, 'All players are already loaded.');
      }
      return;
    }

    final tid = widget.tournamentId;
    if (tid == null) {
      showScrimSnackBar(
        context,
        'No players found in ${row.teamName}\'s roster yet. Add players from the Roster button first.',
        isError: true,
      );
      return;
    }

    setState(() => row.loadingPlayers = true);
    try {
      final roster = await ref
          .read(organizerScrimControllerProvider.notifier)
          .fetchTeamPlayers(tournamentId: tid, teamId: row.teamId);
      if (!mounted) return;
      final existingIds = row.players.map((p) => p.playerId).toSet();
      for (final p in roster) {
        final pid = _toInt(p['id']);
        if (pid <= 0 || existingIds.contains(pid)) continue;
        row.players.add(
          _PlayerStatRow(
            playerId: pid,
            playerName: (p['name'] as String?)?.trim().isNotEmpty == true
                ? (p['name'] as String).trim()
                : 'Player #$pid',
          ),
        );
      }
      setState(() => row.loadingPlayers = false);
      if (roster.isEmpty) {
        showScrimSnackBar(
          context,
          'No players found in ${row.teamName}\'s roster yet.',
          isError: true,
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => row.loadingPlayers = false);
      showScrimSnackBar(context, 'Failed to load team roster.', isError: true);
    }
  }

  void _sumPlayerKills(_TeamResultRow row) {
    final sum = row.players.fold<int>(
      0,
      (acc, p) => acc + (int.tryParse(p.killsCtrl.text.trim()) ?? 0),
    );
    setState(() => row.killsCtrl.text = '$sum');
  }

  Set<int> _duplicateRanks() {
    final counts = <int, int>{};
    for (final r in _rows) {
      final rank = int.tryParse(r.rankCtrl.text.trim());
      if (rank != null && rank > 0) {
        counts[rank] = (counts[rank] ?? 0) + 1;
      }
    }
    return counts.entries.where((e) => e.value > 1).map((e) => e.key).toSet();
  }

  int _totalKills() => _rows.fold(
        0,
        (sum, r) => sum + (int.tryParse(r.killsCtrl.text.trim()) ?? 0),
      );

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _generalError = null;
      _serverErrors = const {};
    });

    if (_rows.isEmpty) {
      setState(
        () => _generalError = 'No confirmed teams available to submit results.',
      );
      return;
    }

    for (var i = 0; i < _rows.length; i++) {
      final r = _rows[i];
      final rank = int.tryParse(r.rankCtrl.text.trim());
      final kills = int.tryParse(r.killsCtrl.text.trim()) ?? 0;
      final bonus = r.bonusCtrl.text.trim().isEmpty
          ? 0
          : int.tryParse(r.bonusCtrl.text.trim());
      final penalty = r.penaltyCtrl.text.trim().isEmpty
          ? 0
          : int.tryParse(r.penaltyCtrl.text.trim());
      final survival = r.survivalCtrl.text.trim().isEmpty
          ? 0
          : int.tryParse(r.survivalCtrl.text.trim());

      if (rank == null || rank < 1 || rank > 128) {
        setState(
          () => _generalError =
              '${r.teamName}: Rank must be a number between 1 and 128.',
        );
        return;
      }
      if (kills < 0 || kills > 200) {
        setState(
          () => _generalError = '${r.teamName}: Kills must be 0–200.',
        );
        return;
      }
      if (bonus == null || penalty == null || survival == null) {
        setState(
          () => _generalError =
              '${r.teamName}: Bonus, penalty, and survival time must be valid numbers.',
        );
        return;
      }
    }

    final payload = _rows
        .map(
          (r) => <String, dynamic>{
            'match_id': widget.match.id,
            'team_id': r.teamId,
            'rank': int.parse(r.rankCtrl.text.trim()),
            'kills': int.tryParse(r.killsCtrl.text.trim()) ?? 0,
            'bonus_points': int.tryParse(r.bonusCtrl.text.trim()) ?? 0,
            'penalty_points': int.tryParse(r.penaltyCtrl.text.trim()) ?? 0,
            'survival_time': int.tryParse(r.survivalCtrl.text.trim()) ?? 0,
            'players': r.players.map((p) => p.toJson()).toList(),
          },
        )
        .toList();

    setState(() => _submitting = true);
    final res = await ref
        .read(organizerScrimControllerProvider.notifier)
        .submitMatchResults(
          widget.seriesId,
          matchId: widget.match.id,
          results: payload,
        );
    if (!mounted) return;
    if (res.ok) {
      Navigator.of(context).pop(res);
    } else {
      setState(() {
        _submitting = false;
        _generalError = res.message;
        _serverErrors = res.fieldErrors;
      });
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          0,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    }
  }

  Future<void> _deleteResults() async {
    final confirmed = await showScrimConfirmDialog(
      context,
      title: 'Clear Match Results?',
      message:
          'This removes all saved results for "${widget.match.name ?? 'Match #${widget.match.matchNumber ?? widget.match.id}'}" and updates standings.',
      confirmLabel: 'Clear Results',
    );
    if (!confirmed || !mounted) return;

    setState(() => _submitting = true);
    final res = await ref
        .read(organizerScrimControllerProvider.notifier)
        .deleteMatchResults(widget.seriesId, matchId: widget.match.id);
    if (!mounted) return;
    if (res.ok) {
      Navigator.of(context).pop(res);
    } else {
      setState(() {
        _submitting = false;
        _generalError = res.message;
      });
    }
  }

  Color _rankColor(int? rank) => switch (rank) {
        1 => const Color(0xFFFFD700),
        2 => const Color(0xFFC0C0C0),
        3 => const Color(0xFFCD7F32),
        _ => AppColors.primary,
      };

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;
    final matchTitle = widget.match.name ??
        'Match #${widget.match.matchNumber ?? widget.match.id}';
    final dupRanks = _duplicateRanks();

    return PopScope(
      canPop: !_submitting,
      child: Column(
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
                    color: AppColors.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: const Icon(
                    Icons.leaderboard_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm + 2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Match Results',
                        style:
                            AppTextStyles.headlineMedium.copyWith(fontSize: 20),
                      ),
                      Text(
                        '$matchTitle${widget.match.map != null ? ' • ${widget.match.map}' : ''}',
                        style: AppTextStyles.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (!_loading && _rows.length > 1)
                  IconButton(
                    onPressed: _submitting ? null : _sortByRank,
                    tooltip: 'Sort by rank',
                    icon: const Icon(
                      Icons.sort_rounded,
                      color: AppColors.accent,
                    ),
                  ),
                if (!_loading && _hasExisting)
                  IconButton(
                    onPressed: _submitting ? null : _deleteResults,
                    tooltip: 'Clear results',
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.error,
                    ),
                  ),
                IconButton(
                  onPressed:
                      _submitting ? null : () => Navigator.of(context).pop(),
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
                : _loadError != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          child: ScrimErrorBanner(message: _loadError!),
                        ),
                      )
                    : _rows.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(AppSpacing.xl),
                              child: Container(
                                padding: const EdgeInsets.all(AppSpacing.xl),
                                decoration: BoxDecoration(
                                  color: AppColors.cardBackground,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.lg),
                                  border:
                                      Border.all(color: AppColors.cardBorder),
                                ),
                                child: const Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.groups_outlined,
                                      size: 40,
                                      color: AppColors.textSecondary,
                                    ),
                                    SizedBox(height: AppSpacing.md),
                                    Text(
                                      'No confirmed teams yet',
                                      style: AppTextStyles.titleMedium,
                                    ),
                                    SizedBox(height: AppSpacing.xs),
                                    Text(
                                      'Confirm or add teams in this slot before submitting match results.',
                                      style: AppTextStyles.bodyMedium,
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                        : ListView(
                            controller: _scrollCtrl,
                            padding: const EdgeInsets.all(AppSpacing.md),
                            children: [
                              if (_generalError != null) ...[
                                ScrimErrorBanner(
                                  message: _generalError!,
                                  details: _serverErrors.values.toList(),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                              ],
                              if (dupRanks.isNotEmpty) ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.warning
                                        .withValues(alpha: 0.14),
                                    borderRadius:
                                        BorderRadius.circular(AppRadius.sm),
                                    border: Border.all(
                                      color: AppColors.warning
                                          .withValues(alpha: 0.45),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.warning_amber_rounded,
                                        size: 16,
                                        color: AppColors.warning,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Duplicate rank(s) detected: ${dupRanks.map((r) => '#$r').join(', ')}',
                                          style:
                                              AppTextStyles.bodySmall.copyWith(
                                            color: AppColors.warning,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                              ],
                              ...List.generate(_rows.length, (i) {
                                final r = _rows[i];
                                final rankVal =
                                    int.tryParse(r.rankCtrl.text.trim());
                                final isDup =
                                    rankVal != null && dupRanks.contains(rankVal);
                                final rc = _rankColor(rankVal);

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  padding: const EdgeInsets.all(AppSpacing.md),
                                  decoration: BoxDecoration(
                                    color: AppColors.cardBackground,
                                    borderRadius:
                                        BorderRadius.circular(AppRadius.md),
                                    border: Border.all(
                                      color: isDup
                                          ? AppColors.warning
                                          : AppColors.cardBorder,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            width: 34,
                                            height: 34,
                                            alignment: Alignment.center,
                                            decoration: BoxDecoration(
                                              color: rc.withValues(alpha: 0.14),
                                              borderRadius:
                                                  BorderRadius.circular(
                                                AppRadius.sm,
                                              ),
                                              border: Border.all(
                                                color:
                                                    rc.withValues(alpha: 0.4),
                                              ),
                                            ),
                                            child: Text(
                                              rankVal != null
                                                  ? '#$rankVal'
                                                  : '—',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w800,
                                                color: rc,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Flexible(
                                                      child: Text(
                                                        r.teamName,
                                                        style: AppTextStyles
                                                            .titleMedium
                                                            .copyWith(
                                                          fontSize: 15,
                                                        ),
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                      ),
                                                    ),
                                                    if (r.teamShortName !=
                                                        null) ...[
                                                      const SizedBox(width: 6),
                                                      Text(
                                                        '[${r.teamShortName!.toUpperCase()}]',
                                                        style: AppTextStyles
                                                            .bodySmall
                                                            .copyWith(
                                                          color:
                                                              AppColors.accent,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          fontSize: 10,
                                                        ),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                                if (r.totalPoints != null)
                                                  Text(
                                                    'Saved: ${r.placementPoints ?? 0} pos + ${r.killPoints ?? 0} kills = ${r.totalPoints} pts',
                                                    style: AppTextStyles
                                                        .bodySmall
                                                        .copyWith(
                                                      fontSize: 11,
                                                      color: AppColors.success,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  )
                                                else if (r.slot != null)
                                                  Text(
                                                    'Lobby Slot #${r.slot}',
                                                    style: AppTextStyles
                                                        .bodySmall
                                                        .copyWith(fontSize: 11),
                                                  ),
                                              ],
                                            ),
                                          ),
                                          TextButton(
                                            onPressed: () => setState(
                                              () => r.expanded = !r.expanded,
                                            ),
                                            style: TextButton.styleFrom(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 4,
                                              ),
                                              minimumSize: Size.zero,
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  r.expanded ? 'Less' : 'More',
                                                  style: AppTextStyles.bodySmall
                                                      .copyWith(
                                                    color: AppColors.accent,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                                Icon(
                                                  r.expanded
                                                      ? Icons
                                                          .expand_less_rounded
                                                      : Icons
                                                          .expand_more_rounded,
                                                  size: 16,
                                                  color: AppColors.accent,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: AppSpacing.sm + 2),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: TextField(
                                              controller: r.rankCtrl,
                                              enabled: !_submitting,
                                              keyboardType:
                                                  TextInputType.number,
                                              inputFormatters: [
                                                FilteringTextInputFormatter
                                                    .digitsOnly,
                                              ],
                                              onChanged: (_) =>
                                                  setState(() {}),
                                              style: AppTextStyles.titleMedium,
                                              decoration: const InputDecoration(
                                                labelText: 'Rank (#)',
                                                isDense: true,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: AppSpacing.sm),
                                          Expanded(
                                            child: TextField(
                                              controller: r.killsCtrl,
                                              enabled: !_submitting,
                                              keyboardType:
                                                  TextInputType.number,
                                              inputFormatters: [
                                                FilteringTextInputFormatter
                                                    .digitsOnly,
                                              ],
                                              onChanged: (_) =>
                                                  setState(() {}),
                                              style: AppTextStyles.titleMedium,
                                              decoration: const InputDecoration(
                                                labelText: 'Kills',
                                                isDense: true,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (r.expanded) ...[
                                        const SizedBox(height: AppSpacing.sm),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: TextField(
                                                controller: r.bonusCtrl,
                                                enabled: !_submitting,
                                                keyboardType:
                                                    TextInputType.number,
                                                inputFormatters: [
                                                  FilteringTextInputFormatter
                                                      .digitsOnly,
                                                ],
                                                style:
                                                    AppTextStyles.bodyMedium
                                                        .copyWith(
                                                  color: AppColors.textPrimary,
                                                ),
                                                decoration:
                                                    const InputDecoration(
                                                  labelText: 'Bonus',
                                                  hintText: '0',
                                                  isDense: true,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(
                                              width: AppSpacing.sm,
                                            ),
                                            Expanded(
                                              child: TextField(
                                                controller: r.penaltyCtrl,
                                                enabled: !_submitting,
                                                keyboardType:
                                                    TextInputType.number,
                                                inputFormatters: [
                                                  FilteringTextInputFormatter
                                                      .digitsOnly,
                                                ],
                                                style:
                                                    AppTextStyles.bodyMedium
                                                        .copyWith(
                                                  color: AppColors.textPrimary,
                                                ),
                                                decoration:
                                                    const InputDecoration(
                                                  labelText: 'Penalty',
                                                  hintText: '0',
                                                  isDense: true,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(
                                              width: AppSpacing.sm,
                                            ),
                                            Expanded(
                                              child: TextField(
                                                controller: r.survivalCtrl,
                                                enabled: !_submitting,
                                                keyboardType:
                                                    TextInputType.number,
                                                inputFormatters: [
                                                  FilteringTextInputFormatter
                                                      .digitsOnly,
                                                ],
                                                style:
                                                    AppTextStyles.bodyMedium
                                                        .copyWith(
                                                  color: AppColors.textPrimary,
                                                ),
                                                decoration:
                                                    const InputDecoration(
                                                  labelText: 'Survival (s)',
                                                  hintText: '0',
                                                  isDense: true,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(
                                          height: AppSpacing.sm + 2,
                                        ),
                                        const Divider(
                                          color: AppColors.divider,
                                          height: 1,
                                        ),
                                        const SizedBox(height: AppSpacing.sm),
                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.person_search_rounded,
                                              size: 14,
                                              color: AppColors.accent,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              'Player Stats (${r.players.length})',
                                              style: AppTextStyles.bodySmall
                                                  .copyWith(
                                                color: AppColors.textPrimary,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const Spacer(),
                                            if (r.players.isNotEmpty)
                                              TextButton(
                                                onPressed: _submitting
                                                    ? null
                                                    : () => _sumPlayerKills(r),
                                                style: TextButton.styleFrom(
                                                  padding: const EdgeInsets
                                                      .symmetric(horizontal: 6),
                                                  minimumSize: Size.zero,
                                                ),
                                                child: Text(
                                                  'Sum Kills',
                                                  style: AppTextStyles.bodySmall
                                                      .copyWith(
                                                    color: AppColors.success,
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 11,
                                                  ),
                                                ),
                                              ),
                                            TextButton.icon(
                                              onPressed: (_submitting ||
                                                      r.loadingPlayers)
                                                  ? null
                                                  : () =>
                                                      _loadPlayersForRow(r),
                                              style: TextButton.styleFrom(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 6,
                                                ),
                                                minimumSize: Size.zero,
                                              ),
                                              icon: r.loadingPlayers
                                                  ? const SizedBox(
                                                      width: 12,
                                                      height: 12,
                                                      child:
                                                          CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                        color:
                                                            AppColors.primary,
                                                      ),
                                                    )
                                                  : const Icon(
                                                      Icons.download_rounded,
                                                      size: 14,
                                                      color: AppColors.primary,
                                                    ),
                                              label: Text(
                                                r.players.isEmpty
                                                    ? 'Load Players'
                                                    : 'Refresh',
                                                style: AppTextStyles.bodySmall
                                                    .copyWith(
                                                  color: AppColors.primary,
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 11,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (r.players.isNotEmpty) ...[
                                          const SizedBox(height: 6),
                                          ...r.players.map(
                                            (p) => Container(
                                              margin: const EdgeInsets.only(
                                                bottom: 6,
                                              ),
                                              padding: const EdgeInsets.all(8),
                                              decoration: BoxDecoration(
                                                color: AppColors.surface,
                                                borderRadius:
                                                    BorderRadius.circular(
                                                  AppRadius.sm,
                                                ),
                                                border: Border.all(
                                                  color: AppColors.divider,
                                                ),
                                              ),
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    p.playerName,
                                                    style: AppTextStyles
                                                        .bodySmall
                                                        .copyWith(
                                                      color:
                                                          AppColors.textPrimary,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 6),
                                                  Row(
                                                    children: [
                                                      Expanded(
                                                        child: _MiniStatInput(
                                                          controller:
                                                              p.killsCtrl,
                                                          label: 'Kills',
                                                          enabled: !_submitting,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 6),
                                                      Expanded(
                                                        child: _MiniStatInput(
                                                          controller:
                                                              p.assistsCtrl,
                                                          label: 'Ast',
                                                          enabled: !_submitting,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 6),
                                                      Expanded(
                                                        child: _MiniStatInput(
                                                          controller:
                                                              p.damageCtrl,
                                                          label: 'Dmg',
                                                          enabled: !_submitting,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 6),
                                                      Expanded(
                                                        child: _MiniStatInput(
                                                          controller:
                                                              p.finishesCtrl,
                                                          label: 'Fin',
                                                          enabled: !_submitting,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 6),
                                                  Row(
                                                    children: [
                                                      Expanded(
                                                        child: _MiniStatInput(
                                                          controller:
                                                              p.headshotsCtrl,
                                                          label: 'HS',
                                                          enabled: !_submitting,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 6),
                                                      Expanded(
                                                        child: _MiniStatInput(
                                                          controller:
                                                              p.revivesCtrl,
                                                          label: 'Rev',
                                                          enabled: !_submitting,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 6),
                                                      Expanded(
                                                        child: _MiniStatInput(
                                                          controller:
                                                              p.healingCtrl,
                                                          label: 'Heal',
                                                          enabled: !_submitting,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 6),
                                                      Expanded(
                                                        child: _MiniStatInput(
                                                          controller:
                                                              p.survivalCtrl,
                                                          label: 'Surv(s)',
                                                          enabled: !_submitting,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ],
                                  ),
                                );
                              }),
                            ],
                          ),
          ),
          // ── Sticky Bottom Bar ──
          Container(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm + 4,
              AppSpacing.md,
              (bottomInset > bottomSafe ? bottomInset : bottomSafe) +
                  AppSpacing.md,
            ),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.divider)),
            ),
            child: Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${_rows.length} Team(s)',
                      style: AppTextStyles.titleMedium.copyWith(fontSize: 14),
                    ),
                    Text(
                      '${_totalKills()} Total Kills',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: SizedBox(
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: (_submitting || _loading || _rows.isEmpty)
                          ? null
                          : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.textPrimary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.full),
                        ),
                      ),
                      icon: _submitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.textPrimary,
                              ),
                            )
                          : const Icon(Icons.save_rounded, size: 18),
                      label: const Text(
                        'Save Results',
                        style: AppTextStyles.labelLarge,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStatInput extends StatelessWidget {
  const _MiniStatInput({
    required this.controller,
    required this.label,
    required this.enabled,
  });

  final TextEditingController controller;
  final String label;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      enabled: enabled,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      textAlign: TextAlign.center,
      style: AppTextStyles.bodySmall.copyWith(
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w700,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: '0',
        isDense: true,
        labelStyle: AppTextStyles.bodySmall.copyWith(fontSize: 10),
        contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      ),
    );
  }
}
