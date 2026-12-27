import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../tournament/domain/entities/leaderboard_item_entity.dart';
import '../../domain/organizer_scrim_entity.dart';
import '../controller/organizer_scrim_controller.dart';
import 'scrim_ui_helpers.dart';

// ============================================================================
// 1. MATCH SLOT MANAGEMENT SHEET (`show`, `add-team`, `remove-team`, `update-slots`)
// ============================================================================

class _MatchSlotEntry {
  _MatchSlotEntry({
    required this.teamId,
    required this.teamName,
    this.shortName,
    required int slot,
  }) : slotCtrl = TextEditingController(text: '$slot');

  final int teamId;
  final String teamName;
  final String? shortName;
  final TextEditingController slotCtrl;

  int get slotNumber => int.tryParse(slotCtrl.text.trim()) ?? 0;

  void dispose() => slotCtrl.dispose();
}

Future<ScrimActionResult?> showScrimMatchSlotsSheet(
  BuildContext context, {
  required int seriesId,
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
      heightFactor: 0.92,
      child: _MatchSlotsSheetBody(
        seriesId: seriesId,
        session: session,
        match: match,
      ),
    ),
  );
}

class _MatchSlotsSheetBody extends ConsumerStatefulWidget {
  const _MatchSlotsSheetBody({
    required this.seriesId,
    required this.session,
    required this.match,
  });

  final int seriesId;
  final OrgScrimSessionEntity session;
  final OrgScrimMatchEntity match;

  @override
  ConsumerState<_MatchSlotsSheetBody> createState() =>
      _MatchSlotsSheetBodyState();
}

class _MatchSlotsSheetBodyState extends ConsumerState<_MatchSlotsSheetBody> {
  final List<_MatchSlotEntry> _entries = [];
  bool _loading = true;
  bool _saving = false;
  bool _syncToSlotLineup = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final e in _entries) {
      e.dispose();
    }
    super.dispose();
  }

  int _toInt(dynamic v, [int fallback = 0]) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v.trim()) ?? fallback;
    return fallback;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    for (final e in _entries) {
      e.dispose();
    }
    _entries.clear();

    try {
      final data = await ref
          .read(organizerScrimControllerProvider.notifier)
          .showMatchDetail(widget.match.id);
      if (!mounted) return;

      final rawTeams = data?['teams'];
      if (rawTeams is List && rawTeams.isNotEmpty) {
        for (var i = 0; i < rawTeams.length; i++) {
          final raw = rawTeams[i];
          if (raw is! Map) continue;
          final t = Map<String, dynamic>.from(raw);
          final pivot = t['pivot'] is Map
              ? Map<String, dynamic>.from(t['pivot'] as Map)
              : null;
          final id = _toInt(t['id']);
          if (id <= 0) continue;
          final slot = _toInt(
            t['slot'] ?? pivot?['slot'],
            i + 1,
          );
          _entries.add(
            _MatchSlotEntry(
              teamId: id,
              teamName: (t['name'] as String?) ?? 'Team #$id',
              shortName: t['short_name'] as String?,
              slot: slot > 0 ? slot : i + 1,
            ),
          );
        }
        _entries.sort((a, b) => a.slotNumber.compareTo(b.slotNumber));
      } else {
        // Fallback preview from confirmed bookings if match hasn't attached teams yet
        final confirmed = widget.session.bookings
            .where((b) => b.isConfirmed && b.teamId != null)
            .toList();
        for (var i = 0; i < confirmed.length; i++) {
          final b = confirmed[i];
          _entries.add(
            _MatchSlotEntry(
              teamId: b.teamId!,
              teamName: b.teamName ?? 'Team #${b.teamId}',
              shortName: b.teamShortName,
              slot: b.slot ?? (i + 1),
            ),
          );
        }
      }
      setState(() => _loading = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load match teams. Please try again.';
      });
    }
  }

  void _autoNumber() {
    setState(() {
      for (var i = 0; i < _entries.length; i++) {
        _entries[i].slotCtrl.text = '${i + 1}';
      }
    });
  }

  Set<int> _duplicateSlots() {
    final counts = <int, int>{};
    for (final e in _entries) {
      if (e.slotNumber > 0) {
        counts[e.slotNumber] = (counts[e.slotNumber] ?? 0) + 1;
      }
    }
    return counts.entries.where((e) => e.value > 1).map((e) => e.key).toSet();
  }

  Future<void> _addConfirmedTeam() async {
    final existingIds = _entries.map((e) => e.teamId).toSet();
    final available = widget.session.bookings
        .where((b) => b.isConfirmed && b.teamId != null && !existingIds.contains(b.teamId))
        .toList();

    if (available.isEmpty) {
      showScrimSnackBar(
        context,
        'All confirmed teams are already in this match.',
        isError: true,
      );
      return;
    }

    final picked = await showModalBottomSheet<OrgScrimBookingEntity>(
      context: context,
      backgroundColor: AppColors.cardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ScrimSheetHandle(),
              const SizedBox(height: AppSpacing.md),
              const Text(
                'Add Confirmed Team to Match',
                style: AppTextStyles.titleMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 320),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: available.length,
                  separatorBuilder: (_, __) =>
                      const Divider(color: AppColors.divider, height: 1),
                  itemBuilder: (_, i) {
                    final b = available[i];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        b.teamName ?? 'Team',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        b.referenceCode ?? 'Confirmed',
                        style: AppTextStyles.bodySmall,
                      ),
                      trailing: const Icon(
                        Icons.add_circle_outline_rounded,
                        color: AppColors.primary,
                      ),
                      onTap: () => Navigator.of(ctx).pop(b),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (picked == null || picked.teamId == null || !mounted) return;
    final nextSlot = _entries.isEmpty
        ? 1
        : (_entries.map((e) => e.slotNumber).reduce((a, b) => a > b ? a : b) + 1);

    setState(() => _saving = true);
    final res = await ref
        .read(organizerScrimControllerProvider.notifier)
        .addTeamToMatch(
          widget.seriesId,
          matchId: widget.match.id,
          teamId: picked.teamId!,
          slot: nextSlot,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    if (res.ok) {
      showScrimSnackBar(context, res.message);
      await _load();
    } else {
      setState(() => _error = res.message);
    }
  }

  Future<void> _removeTeam(_MatchSlotEntry entry) async {
    final confirmed = await showScrimConfirmDialog(
      context,
      title: 'Remove ${entry.teamName}?',
      message: 'Remove this team from this match lobby?',
      confirmLabel: 'Remove',
    );
    if (!confirmed || !mounted) return;

    setState(() => _saving = true);
    final res = await ref
        .read(organizerScrimControllerProvider.notifier)
        .removeTeamFromMatch(
          widget.seriesId,
          matchId: widget.match.id,
          teamId: entry.teamId,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    if (res.ok) {
      showScrimSnackBar(context, res.message);
      await _load();
    } else {
      setState(() => _error = res.message);
    }
  }

  Future<void> _saveSlots() async {
    FocusScope.of(context).unfocus();
    setState(() => _error = null);

    if (_entries.isEmpty) {
      setState(() => _error = 'No teams to update.');
      return;
    }

    for (final e in _entries) {
      if (e.slotNumber < 1 || e.slotNumber > 128) {
        setState(
          () => _error = '${e.teamName}: Slot number must be between 1 and 128.',
        );
        return;
      }
    }

    final dups = _duplicateSlots();
    if (dups.isNotEmpty) {
      setState(
        () => _error =
            'Duplicate slot number(s): ${dups.map((s) => '#$s').join(', ')}. Tap Auto-Number to fix.',
      );
      return;
    }

    setState(() => _saving = true);
    final payload = _entries
        .map(
          (e) => <String, dynamic>{
            'team_id': e.teamId,
            'slot': e.slotNumber,
          },
        )
        .toList();

    final notifier = ref.read(organizerScrimControllerProvider.notifier);
    final res = await notifier.updateMatchSlots(
      widget.seriesId,
      matchId: widget.match.id,
      slots: payload,
    );
    if (!mounted) return;
    if (!res.ok) {
      setState(() {
        _saving = false;
        _error = res.message;
      });
      return;
    }

    if (_syncToSlotLineup) {
      final syncRes = await notifier.updateSessionSlots(
        widget.seriesId,
        widget.session.id,
        slots: payload,
      );
      if (!mounted) return;
      if (!syncRes.ok) {
        Navigator.of(context).pop(
          ScrimActionResult(
            ok: true,
            message:
                'Match slots saved (slot lineup sync warning: ${syncRes.message})',
          ),
        );
        return;
      }
    }

    Navigator.of(context).pop(res);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;
    final matchTitle = widget.match.name ??
        'Match #${widget.match.matchNumber ?? widget.match.id}';
    final dups = _duplicateSlots();

    return PopScope(
      canPop: !_saving,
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
                    Icons.format_list_numbered_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm + 2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Manage Match Slots',
                        style: AppTextStyles.titleMedium,
                      ),
                      Text(
                        '$matchTitle • Drag or edit slot #',
                        style: AppTextStyles.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (!_loading && _entries.isNotEmpty)
                  IconButton(
                    onPressed: _saving ? null : _autoNumber,
                    tooltip: 'Auto-number #1 → #N',
                    icon: const Icon(
                      Icons.auto_fix_high_rounded,
                      color: AppColors.accent,
                    ),
                  ),
                IconButton(
                  onPressed: _saving ? null : _addConfirmedTeam,
                  tooltip: 'Add team to match',
                  icon: const Icon(
                    Icons.group_add_rounded,
                    color: AppColors.primary,
                  ),
                ),
                IconButton(
                  onPressed:
                      _saving ? null : () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          const Divider(color: AppColors.divider, height: 1),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                0,
              ),
              child: ScrimErrorBanner(message: _error!),
            ),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : _entries.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.groups_outlined,
                                size: 42,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              const Text(
                                'No teams assigned to this match yet.',
                                style: AppTextStyles.bodyMedium,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              ElevatedButton.icon(
                                onPressed: _addConfirmedTeam,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: AppColors.textPrimary,
                                ),
                                icon: const Icon(Icons.group_add_rounded, size: 18),
                                label: const Text('Add Team'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ReorderableListView.builder(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        itemCount: _entries.length,
                        onReorder: (oldIndex, newIndex) {
                          setState(() {
                            if (newIndex > oldIndex) newIndex--;
                            final item = _entries.removeAt(oldIndex);
                            _entries.insert(newIndex, item);
                            _autoNumber();
                          });
                        },
                        itemBuilder: (_, i) {
                          final e = _entries[i];
                          final isDup = dups.contains(e.slotNumber);
                          return Container(
                            key: ValueKey(e.teamId),
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.cardBackground,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              border: Border.all(
                                color: isDup
                                    ? AppColors.warning
                                    : AppColors.cardBorder,
                              ),
                            ),
                            child: Row(
                              children: [
                                ReorderableDragStartListener(
                                  index: i,
                                  child: const Padding(
                                    padding: EdgeInsets.only(right: 8),
                                    child: Icon(
                                      Icons.drag_indicator_rounded,
                                      color: AppColors.textSecondary,
                                      size: 20,
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: 56,
                                  child: TextField(
                                    controller: e.slotCtrl,
                                    enabled: !_saving,
                                    textAlign: TextAlign.center,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
                                    onChanged: (_) => setState(() {}),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primary,
                                    ),
                                    decoration: const InputDecoration(
                                      prefixText: '#',
                                      isDense: true,
                                      contentPadding: EdgeInsets.symmetric(
                                        horizontal: 4,
                                        vertical: 8,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        e.teamName,
                                        style:
                                            AppTextStyles.bodyMedium.copyWith(
                                          color: AppColors.textPrimary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      if (e.shortName != null &&
                                          e.shortName!.isNotEmpty)
                                        Text(
                                          e.shortName!.toUpperCase(),
                                          style:
                                              AppTextStyles.bodySmall.copyWith(
                                            color: AppColors.accent,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  onPressed:
                                      _saving ? null : () => _removeTeam(e),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: AppColors.error,
                                    size: 18,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              (bottomInset > bottomSafe ? bottomInset : bottomSafe) +
                  AppSpacing.md,
            ),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.divider)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_entries.isNotEmpty)
                  CheckboxListTile(
                    value: _syncToSlotLineup,
                    onChanged: _saving
                        ? null
                        : (v) =>
                            setState(() => _syncToSlotLineup = v ?? true),
                    activeColor: AppColors.primary,
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(
                      'Also sync as Slot Lineup (updates booking slot #s)',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                SizedBox(
                  height: 50,
                  width: double.infinity,
                  child: ElevatedButton.icon(
                onPressed:
                    (_saving || _loading || _entries.isEmpty) ? null : _saveSlots,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.textPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                ),
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.textPrimary,
                        ),
                      )
                    : const Icon(Icons.save_rounded, size: 18),
                label: Text(
                  _syncToSlotLineup
                      ? 'Save & Sync Slot Lineup'
                      : 'Save Match Slots',
                  style: AppTextStyles.labelLarge,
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

// ============================================================================
// 2. TEAM ROSTER / PLAYERS SHEET (Native `/organizer/scrims/players/*`)
// ============================================================================

Future<void> showScrimTeamRosterSheet(
  BuildContext context, {
  required int seriesId,
  required int sessionId,
  required int teamId,
  required String teamName,
  String? teamShortName,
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
      heightFactor: 0.88,
      child: _TeamRosterSheetBody(
        seriesId: seriesId,
        sessionId: sessionId,
        teamId: teamId,
        teamName: teamName,
        teamShortName: teamShortName,
      ),
    ),
  );
}

class _TeamRosterSheetBody extends ConsumerStatefulWidget {
  const _TeamRosterSheetBody({
    required this.seriesId,
    required this.sessionId,
    required this.teamId,
    required this.teamName,
    this.teamShortName,
  });

  final int seriesId;
  final int sessionId;
  final int teamId;
  final String teamName;
  final String? teamShortName;

  @override
  ConsumerState<_TeamRosterSheetBody> createState() =>
      _TeamRosterSheetBodyState();
}

class _TeamRosterSheetBodyState extends ConsumerState<_TeamRosterSheetBody> {
  bool _busy = false;
  static const _roles = ['igl', 'fragger', 'support', 'sniper', 'scout'];

  List<OrgScrimPlayerEntity> _playersFromState(OrganizerScrimState state) {
    final session = state.sessions
        .where((s) => s.id == widget.sessionId)
        .firstOrNull;
    final booking = session?.bookings
        .where((b) => b.teamId == widget.teamId)
        .firstOrNull;
    return booking?.players ?? const [];
  }

  Future<void> _openPlayerForm({OrgScrimPlayerEntity? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final uidCtrl = TextEditingController(text: existing?.gameUid ?? '');
    String role = existing?.role?.toLowerCase() ?? 'fragger';
    if (!_roles.contains(role)) role = 'fragger';
    String? formError;
    Map<String, String> fieldErrors = const {};
    bool saving = false;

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
              0,
              AppSpacing.lg,
              bottomPad,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const ScrimSheetHandle(),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    existing != null ? 'Edit Player' : 'Add Player',
                    style: AppTextStyles.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: nameCtrl,
                    enabled: !saving,
                    maxLength: 20,
                    style: AppTextStyles.titleMedium,
                    decoration: InputDecoration(
                      labelText: 'In-Game Name (IGN) *',
                      helperText: 'Max 20 characters',
                      errorText: fieldErrors['name'],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm + 2),
                  TextField(
                    controller: uidCtrl,
                    enabled: !saving,
                    maxLength: 18,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: AppTextStyles.titleMedium,
                    decoration: InputDecoration(
                      labelText: 'Game UID (optional)',
                      helperText: '2–18 digits',
                      errorText: fieldErrors['game_uid'],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Text('Role', style: AppTextStyles.bodySmall),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _roles.map((r) {
                      final selected = role == r;
                      return GestureDetector(
                        onTap: saving ? null : () => setSheet(() => role = r),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.primary.withValues(alpha: 0.18)
                                : AppColors.surface,
                            borderRadius: BorderRadius.circular(AppRadius.full),
                            border: Border.all(
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.cardBorder,
                            ),
                          ),
                          child: Text(
                            r.toUpperCase(),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  if (formError != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    ScrimErrorBanner(message: formError!),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: saving
                          ? null
                          : () async {
                              if (nameCtrl.text.trim().length < 2) {
                                setSheet(
                                  () => formError =
                                      'Player name must be at least 2 characters.',
                                );
                                return;
                              }
                              final uid = uidCtrl.text.trim();
                              if (uid.isNotEmpty &&
                                  !RegExp(r'^\d{2,18}$').hasMatch(uid)) {
                                setSheet(
                                  () => formError =
                                      'Game UID must be 2–18 digits.',
                                );
                                return;
                              }
                              setSheet(() {
                                saving = true;
                                formError = null;
                                fieldErrors = const {};
                              });
                              final notifier = ref.read(
                                organizerScrimControllerProvider.notifier,
                              );
                              final res = existing != null
                                  ? await notifier.updateScrimPlayer(
                                      widget.seriesId,
                                      playerId: existing.id,
                                      name: nameCtrl.text,
                                      gameUid: uidCtrl.text,
                                      role: role,
                                    )
                                  : await notifier.storeScrimPlayer(
                                      widget.seriesId,
                                      teamId: widget.teamId,
                                      name: nameCtrl.text,
                                      gameUid: uidCtrl.text,
                                      role: role,
                                    );
                              if (!ctx.mounted) return;
                              if (res.ok) {
                                Navigator.of(ctx).pop();
                                showScrimSnackBar(context, res.message);
                              } else {
                                setSheet(() {
                                  saving = false;
                                  formError = res.message;
                                  fieldErrors = res.fieldErrors;
                                });
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.textPrimary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.full),
                        ),
                      ),
                      child: saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.textPrimary,
                              ),
                            )
                          : Text(
                              existing != null ? 'Save Player' : 'Add Player',
                              style: AppTextStyles.labelLarge,
                            ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    nameCtrl.dispose();
    uidCtrl.dispose();
  }

  Future<void> _deletePlayer(OrgScrimPlayerEntity player) async {
    final ok = await showScrimConfirmDialog(
      context,
      title: 'Remove ${player.name}?',
      message: 'Remove this player from ${widget.teamName}\'s roster?',
      confirmLabel: 'Remove',
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    final res = await ref
        .read(organizerScrimControllerProvider.notifier)
        .deleteScrimPlayer(widget.seriesId, playerId: player.id);
    if (!mounted) return;
    setState(() => _busy = false);
    showScrimSnackBar(context, res.message, isError: !res.ok);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(organizerScrimControllerProvider);
    final players = _playersFromState(state);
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
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: const Icon(
                  Icons.badge_outlined,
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
                      widget.teamName,
                      style: AppTextStyles.titleMedium,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '${players.length} player(s) in roster',
                      style: AppTextStyles.bodySmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _busy ? null : () => _openPlayerForm(),
                tooltip: 'Add player',
                icon: const Icon(
                  Icons.person_add_alt_1_rounded,
                  color: AppColors.primary,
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
        Expanded(
          child: players.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.people_outline_rounded,
                          size: 42,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        const Text(
                          'No players added to this team yet.',
                          style: AppTextStyles.bodyMedium,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        ElevatedButton.icon(
                          onPressed: () => _openPlayerForm(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.textPrimary,
                          ),
                          icon: const Icon(Icons.person_add_rounded, size: 18),
                          label: const Text('Add Player'),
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
                  itemCount: players.length,
                  itemBuilder: (_, i) {
                    final p = players[i];
                    final role = p.role?.toUpperCase();
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.cardBackground,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundColor:
                                AppColors.primary.withValues(alpha: 0.16),
                            child: Text(
                              p.name.isNotEmpty ? p.name[0].toUpperCase() : '?',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w800,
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
                                        p.name,
                                        style: AppTextStyles.bodyMedium
                                            .copyWith(
                                          color: AppColors.textPrimary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (role != null && role.isNotEmpty) ...[
                                      const SizedBox(width: 6),
                                      ScrimStatusPill(
                                        label: role,
                                        color: AppColors.accent,
                                      ),
                                    ],
                                  ],
                                ),
                                if (p.gameUid != null && p.gameUid!.isNotEmpty)
                                  Text(
                                    'UID: ${p.gameUid}',
                                    style: AppTextStyles.bodySmall
                                        .copyWith(fontSize: 11),
                                  ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: _busy
                                ? null
                                : () => _openPlayerForm(existing: p),
                            icon: const Icon(
                              Icons.edit_rounded,
                              size: 18,
                              color: AppColors.textSecondary,
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                          IconButton(
                            onPressed: _busy ? null : () => _deletePlayer(p),
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: AppColors.error,
                            ),
                            visualDensity: VisualDensity.compact,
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
// 3. PER-MATCH LEADERBOARD SHEET (`POST /organizer/leaderboard/match`)
// ============================================================================

Future<void> showScrimMatchLeaderboardSheet(
  BuildContext context, {
  required OrgScrimMatchEntity match,
  required ValueChanged<List<LeaderboardItemEntity>>? onOpenPoster,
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
      child: _MatchLeaderboardSheetBody(
        match: match,
        onOpenPoster: onOpenPoster,
      ),
    ),
  );
}

class _MatchLeaderboardSheetBody extends ConsumerStatefulWidget {
  const _MatchLeaderboardSheetBody({
    required this.match,
    this.onOpenPoster,
  });

  final OrgScrimMatchEntity match;
  final ValueChanged<List<LeaderboardItemEntity>>? onOpenPoster;

  @override
  ConsumerState<_MatchLeaderboardSheetBody> createState() =>
      _MatchLeaderboardSheetBodyState();
}

class _MatchLeaderboardSheetBodyState
    extends ConsumerState<_MatchLeaderboardSheetBody> {
  List<LeaderboardItemEntity> _items = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  int _toInt(dynamic v, [int fallback = 0]) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v.trim()) ?? fallback;
    return fallback;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final raw = await ref
          .read(organizerScrimControllerProvider.notifier)
          .fetchMatchLeaderboard(widget.match.id);
      if (!mounted) return;
      final parsed = raw.asMap().entries.map((entry) {
        final i = entry.key;
        final m = entry.value;
        final team = m['team'] is Map
            ? Map<String, dynamic>.from(m['team'] as Map)
            : null;
        return LeaderboardItemEntity(
          id: _toInt(m['id'], i + 1),
          teamId: _toInt(m['team_id'] ?? team?['id']),
          teamName: (m['team_name'] as String?) ??
              (team?['name'] as String?) ??
              'Team',
          matches: _toInt(m['matches'], 1),
          wins: _toInt(m['wins']),
          kills: _toInt(m['kills']),
          points: _toInt(m['points'] ?? m['total_points']),
          rank: _toInt(m['rank'], i + 1),
          killPoints: _toInt(m['kill_points']),
          placementPoints: _toInt(m['placement_points']),
        );
      }).toList()
        ..sort((a, b) => (a.rank ?? 999).compareTo(b.rank ?? 999));

      setState(() {
        _items = parsed;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load match leaderboard.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;
    final matchTitle = widget.match.name ??
        'Match #${widget.match.matchNumber ?? widget.match.id}';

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
                      '$matchTitle Leaderboard',
                      style: AppTextStyles.titleMedium,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'Match point breakdown (Pos + Kills)',
                      style: AppTextStyles.bodySmall,
                    ),
                  ],
                ),
              ),
              if (!_loading &&
                  _items.isNotEmpty &&
                  widget.onOpenPoster != null)
                TextButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    widget.onOpenPoster!(_items);
                  },
                  icon: const Icon(
                    Icons.image_outlined,
                    size: 16,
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
                  : _items.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(AppSpacing.xl),
                            child: Text(
                              'No leaderboard data yet. Submit match results first.',
                              style: AppTextStyles.bodyMedium,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : ListView(
                          padding: EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            AppSpacing.md,
                            AppSpacing.md,
                            bottomSafe + AppSpacing.lg,
                          ),
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                color: AppColors.cardBackground,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.md),
                                border: Border.all(color: AppColors.cardBorder),
                              ),
                              child: Column(
                                children: [
                                  const Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    child: Row(
                                      children: [
                                        SizedBox(
                                          width: 30,
                                          child: Text(
                                            '#',
                                            style: AppTextStyles.bodySmall,
                                          ),
                                        ),
                                        Expanded(
                                          child: Text(
                                            'TEAM',
                                            style: AppTextStyles.bodySmall,
                                          ),
                                        ),
                                        SizedBox(
                                          width: 36,
                                          child: Text(
                                            'POS',
                                            textAlign: TextAlign.center,
                                            style: AppTextStyles.bodySmall,
                                          ),
                                        ),
                                        SizedBox(
                                          width: 36,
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
                                  const Divider(
                                    color: AppColors.divider,
                                    height: 1,
                                  ),
                                  ..._items.asMap().entries.map((entry) {
                                    final idx = entry.key;
                                    final r = entry.value;
                                    final rank = r.rank ?? (idx + 1);
                                    final c = switch (rank) {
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
                                                  '#$rank',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w800,
                                                    color: c,
                                                  ),
                                                ),
                                              ),
                                              Expanded(
                                                child: Text(
                                                  r.teamName ?? 'Team',
                                                  style: AppTextStyles
                                                      .bodyMedium
                                                      .copyWith(
                                                    color:
                                                        AppColors.textPrimary,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                              SizedBox(
                                                width: 36,
                                                child: Text(
                                                  '${r.placementPoints}',
                                                  textAlign: TextAlign.center,
                                                  style: AppTextStyles.bodySmall
                                                      .copyWith(
                                                    color:
                                                        AppColors.textPrimary,
                                                  ),
                                                ),
                                              ),
                                              SizedBox(
                                                width: 36,
                                                child: Text(
                                                  '${r.kills}',
                                                  textAlign: TextAlign.center,
                                                  style: AppTextStyles.bodySmall
                                                      .copyWith(
                                                    color:
                                                        AppColors.textPrimary,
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
                                        if (idx < _items.length - 1)
                                          const Divider(
                                            color: AppColors.divider,
                                            height: 1,
                                          ),
                                      ],
                                    );
                                  }),
                                ],
                              ),
                            ),
                          ],
                        ),
        ),
      ],
    );
  }
}

// ============================================================================
// 4. CUMULATIVE SERIES STANDINGS SHEET (`POST /organizer/scrims/standings`)
// ============================================================================

Future<void> showSeriesStandingsSheet(
  BuildContext context, {
  required int seriesId,
  required String seriesName,
  ValueChanged<List<LeaderboardItemEntity>>? onOpenPoster,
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
      child: _SeriesStandingsSheetBody(
        seriesId: seriesId,
        seriesName: seriesName,
        onOpenPoster: onOpenPoster,
      ),
    ),
  );
}

class _SeriesStandingsSheetBody extends ConsumerStatefulWidget {
  const _SeriesStandingsSheetBody({
    required this.seriesId,
    required this.seriesName,
    this.onOpenPoster,
  });

  final int seriesId;
  final String seriesName;
  final ValueChanged<List<LeaderboardItemEntity>>? onOpenPoster;

  @override
  ConsumerState<_SeriesStandingsSheetBody> createState() =>
      _SeriesStandingsSheetBodyState();
}

class _SeriesStandingsSheetBodyState
    extends ConsumerState<_SeriesStandingsSheetBody> {
  String _period = 'all';
  String? _customFrom;
  String? _customTo;
  List<OrgScrimStandingEntity> _rows = const [];
  bool _loading = true;
  String? _error;

  static const _periods = [
    ('all', 'All Time'),
    ('today', 'Today'),
    ('7d', 'Last 7 Days'),
    ('30d', 'Last 30 Days'),
    ('custom', 'Custom'),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _pickCustomRange() async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 30)),
    );
    if (range == null || !mounted) return;
    setState(() {
      _period = 'custom';
      _customFrom = ScrimFormatters.formatIsoDate(range.start);
      _customTo = ScrimFormatters.formatIsoDate(range.end);
    });
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final today = OrganizerScrimController.todayIso();
      final isToday = _period == 'today';
      final isCustom = _period == 'custom';
      final rows = await ref
          .read(organizerScrimControllerProvider.notifier)
          .fetchSeriesStandings(
            widget.seriesId,
            period: (isToday || isCustom) ? 'custom' : _period,
            from: isToday ? today : (isCustom ? _customFrom : null),
            to: isToday ? today : (isCustom ? _customTo : null),
          );
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load cumulative series standings.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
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
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: const Icon(
                  Icons.emoji_events_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.sm + 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Series Overall Standings',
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
              if (!_loading && _rows.isNotEmpty && widget.onOpenPoster != null)
                TextButton.icon(
                  onPressed: () {
                    final items = _rows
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
                            rank: e.value.rank > 0 ? e.value.rank : e.key + 1,
                            placementPoints: e.value.placementPoints,
                            killPoints: e.value.killPoints,
                          ),
                        )
                        .toList();
                    Navigator.of(context).pop();
                    widget.onOpenPoster!(items);
                  },
                  icon: const Icon(
                    Icons.image_outlined,
                    size: 16,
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
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _periods.map((p) {
                final selected = _period == p.$1;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: _loading
                        ? null
                        : () {
                            if (p.$1 == 'custom') {
                              _pickCustomRange();
                              return;
                            }
                            setState(() => _period = p.$1);
                            _load();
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
                        p.$1 == 'custom' &&
                                _period == 'custom' &&
                                _customFrom != null &&
                                _customTo != null
                            ? '${ScrimFormatters.formatShortDate(_customFrom)} – ${ScrimFormatters.formatShortDate(_customTo)}'
                            : p.$2,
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
        ),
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
                  : _rows.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(AppSpacing.xl),
                            child: Text(
                              'No cumulative standings found for this period yet.',
                              style: AppTextStyles.bodyMedium,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : ListView(
                          padding: EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            AppSpacing.sm,
                            AppSpacing.md,
                            bottomSafe + AppSpacing.lg,
                          ),
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                color: AppColors.cardBackground,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.md),
                                border: Border.all(color: AppColors.cardBorder),
                              ),
                              child: Column(
                                children: [
                                  const Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    child: Row(
                                      children: [
                                        SizedBox(
                                          width: 30,
                                          child: Text(
                                            '#',
                                            style: AppTextStyles.bodySmall,
                                          ),
                                        ),
                                        Expanded(
                                          child: Text(
                                            'TEAM',
                                            style: AppTextStyles.bodySmall,
                                          ),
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
                                  const Divider(
                                    color: AppColors.divider,
                                    height: 1,
                                  ),
                                  ..._rows.asMap().entries.map((entry) {
                                    final idx = entry.key;
                                    final r = entry.value;
                                    final rank = r.rank > 0 ? r.rank : idx + 1;
                                    final c = switch (rank) {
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
                                                  '#$rank',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w800,
                                                    color: c,
                                                  ),
                                                ),
                                              ),
                                              Expanded(
                                                child: Text(
                                                  r.teamName ?? 'Team',
                                                  style: AppTextStyles
                                                      .bodyMedium
                                                      .copyWith(
                                                    color:
                                                        AppColors.textPrimary,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                              SizedBox(
                                                width: 30,
                                                child: Text(
                                                  '${r.matches}',
                                                  textAlign: TextAlign.center,
                                                  style: AppTextStyles.bodySmall
                                                      .copyWith(
                                                    color:
                                                        AppColors.textSecondary,
                                                  ),
                                                ),
                                              ),
                                              SizedBox(
                                                width: 30,
                                                child: Text(
                                                  '${r.wins}',
                                                  textAlign: TextAlign.center,
                                                  style: AppTextStyles.bodySmall
                                                      .copyWith(
                                                    color:
                                                        AppColors.textPrimary,
                                                  ),
                                                ),
                                              ),
                                              SizedBox(
                                                width: 34,
                                                child: Text(
                                                  '${r.kills}',
                                                  textAlign: TextAlign.center,
                                                  style: AppTextStyles.bodySmall
                                                      .copyWith(
                                                    color:
                                                        AppColors.textPrimary,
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
                                        if (idx < _rows.length - 1)
                                          const Divider(
                                            color: AppColors.divider,
                                            height: 1,
                                          ),
                                      ],
                                    );
                                  }),
                                ],
                              ),
                            ),
                          ],
                        ),
        ),
      ],
    );
  }
}
