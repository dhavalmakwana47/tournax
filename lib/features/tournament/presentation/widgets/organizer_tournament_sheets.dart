import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_constants.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_cached_network_image.dart';
import '../../../../core/widgets/portal_ui.dart';
import '../../domain/entities/match_entity.dart';
import '../../domain/entities/tournament_entity.dart';

// ───────────────────────────────────────────────────────────────────────────
// 1. MATCH ROOM ID / PASSWORD / PUBLISH SHEET
// ───────────────────────────────────────────────────────────────────────────

Future<bool?> showTournamentMatchRoomSheet(
  BuildContext context, {
  required WidgetRef ref,
  required MatchEntity match,
  required String tournamentName,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _MatchRoomSheet(
      match: match,
      tournamentName: tournamentName,
    ),
  );
}

class _MatchRoomSheet extends ConsumerStatefulWidget {
  const _MatchRoomSheet({
    required this.match,
    required this.tournamentName,
  });

  final MatchEntity match;
  final String tournamentName;

  @override
  ConsumerState<_MatchRoomSheet> createState() => _MatchRoomSheetState();
}

class _MatchRoomSheetState extends ConsumerState<_MatchRoomSheet> {
  late final TextEditingController _roomIdCtrl;
  late final TextEditingController _roomPassCtrl;
  late bool _publish;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _roomIdCtrl = TextEditingController(text: widget.match.roomId ?? '');
    _roomPassCtrl =
        TextEditingController(text: widget.match.roomPassword ?? '');
    _publish = widget.match.isRoomPublished;
  }

  @override
  void dispose() {
    _roomIdCtrl.dispose();
    _roomPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final roomId = _roomIdCtrl.text.trim();
    if (_publish && roomId.isEmpty) {
      showPortalSnackBar(
        context,
        'Enter a Room ID before publishing.',
        isError: true,
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final res = await ref.read(apiClientProvider).post(
        ApiConstants.matchesRoom,
        data: {
          'match_id': widget.match.id,
          'room_id': roomId.isEmpty ? null : roomId,
          'room_password': _roomPassCtrl.text.trim().isEmpty
              ? null
              : _roomPassCtrl.text.trim(),
          'publish_room': _publish,
        },
      );
      if (!mounted) return;
      showPortalSnackBar(
        context,
        (res['message'] ?? 'Room credentials saved.').toString(),
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showPortalSnackBar(context, e.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showPortalSnackBar(
        context,
        'Could not update room credentials.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom +
        MediaQuery.viewPaddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.vpn_key_rounded, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Room Credentials • ${widget.match.name ?? 'Match #${widget.match.matchNumber}'}',
                  style: AppTextStyles.titleMedium,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(false),
                icon: const Icon(Icons.close_rounded, size: 20),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _roomIdCtrl,
            enabled: !_saving,
            maxLength: 64,
            style: AppTextStyles.titleMedium,
            decoration: const InputDecoration(
              labelText: 'Room ID',
              counterText: '',
            ),
          ),
          const SizedBox(height: AppSpacing.sm + 2),
          TextField(
            controller: _roomPassCtrl,
            enabled: !_saving,
            maxLength: 64,
            style: AppTextStyles.titleMedium,
            decoration: const InputDecoration(
              labelText: 'Room Password',
              counterText: '',
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _publish,
            activeThumbColor: AppColors.success,
            title: const Text(
              'Publish to eligible squads',
              style: AppTextStyles.titleMedium,
            ),
            subtitle: const Text(
              'When enabled, slotted teams can view ID & Password in Match Center.',
              style: AppTextStyles.bodySmall,
            ),
            onChanged: _saving ? null : (v) => setState(() => _publish = v),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              if (_roomIdCtrl.text.trim().isNotEmpty) ...[
                OutlinedButton.icon(
                  onPressed: () {
                    final text = [
                      '🎮 ${widget.tournamentName}',
                      'Match: ${widget.match.name ?? 'Match #${widget.match.matchNumber}'}',
                      'Room ID: ${_roomIdCtrl.text.trim()}',
                      if (_roomPassCtrl.text.trim().isNotEmpty)
                        'Password: ${_roomPassCtrl.text.trim()}',
                    ].join('\n');
                    Clipboard.setData(ClipboardData(text: text));
                    showPortalSnackBar(context, 'Room message copied!');
                  },
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: const Text('Copy'),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(_publish ? 'Save & Publish' : 'Save Hidden'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ───────────────────────────────────────────────────────────────────────────
// 2. TOURNAMENT MATCH PROOFS & DISPUTES REVIEW SHEET
// ───────────────────────────────────────────────────────────────────────────

Future<void> showTournamentMatchProofsSheet(
  BuildContext context, {
  required MatchEntity match,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.background,
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.88,
      child: _TournamentMatchProofsSheet(match: match),
    ),
  );
}

class _TournamentMatchProofsSheet extends ConsumerStatefulWidget {
  const _TournamentMatchProofsSheet({required this.match});

  final MatchEntity match;

  @override
  ConsumerState<_TournamentMatchProofsSheet> createState() =>
      _TournamentMatchProofsSheetState();
}

class _TournamentMatchProofsSheetState
    extends ConsumerState<_TournamentMatchProofsSheet> {
  bool _loading = true;
  bool _reviewing = false;
  String? _error;
  List<Map<String, dynamic>> _submissions = const [];

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).post(
        ApiConstants.matchesProofs,
        data: {'match_id': widget.match.id},
      );
      final data = res['data'] is Map
          ? Map<String, dynamic>.from(res['data'] as Map)
          : const <String, dynamic>{};
      if (!mounted) return;
      setState(() {
        _submissions = (data['submissions'] as List? ?? const [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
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
        _error = 'Could not load match proofs.';
      });
    }
  }

  Future<void> _review(int submissionId, String status) async {
    final noteCtrl = TextEditingController();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          status == 'approved' ? 'Approve Proof?' : 'Reject Proof?',
        ),
        content: TextField(
          controller: noteCtrl,
          maxLines: 3,
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.textPrimary,
          ),
          decoration: const InputDecoration(
            labelText: 'Organizer note (optional)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  status == 'approved' ? AppColors.success : AppColors.error,
            ),
            child: Text(status == 'approved' ? 'Approve' : 'Reject'),
          ),
        ],
      ),
    );
    final note = noteCtrl.text.trim();
    WidgetsBinding.instance.addPostFrameCallback((_) => noteCtrl.dispose());
    if (confirm != true || !mounted) return;

    setState(() => _reviewing = true);
    try {
      await ref.read(apiClientProvider).post(
        ApiConstants.matchesProofsReview,
        data: {
          'submission_id': submissionId,
          'status': status,
          if (note.isNotEmpty) 'organizer_note': note,
        },
      );
      if (!mounted) return;
      setState(() => _reviewing = false);
      showPortalSnackBar(
        context,
        'Submission ${status == 'approved' ? 'approved' : 'rejected'}.',
      );
      await _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _reviewing = false);
      showPortalSnackBar(context, e.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _reviewing = false);
      showPortalSnackBar(context, 'Failed to review proof.', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 10),
          child: Row(
            children: [
              const Icon(Icons.fact_check_outlined, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Proofs & Disputes • Match #${widget.match.matchNumber}',
                  style: AppTextStyles.titleMedium,
                ),
              ),
              IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded, size: 20)),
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
                  ? PortalStateView.error(message: _error!, onRetry: _load)
                  : _submissions.isEmpty
                      ? const PortalStateView(
                          icon: Icons.upload_file_outlined,
                          title: 'No proofs submitted yet',
                          message:
                              'Team proof screenshots and disputes will appear here.',
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          itemCount: _submissions.length,
                          itemBuilder: (_, i) {
                            final s = _submissions[i];
                            final id = (s['id'] as num?)?.toInt() ?? 0;
                            final status =
                                (s['status'] ?? 'pending').toString();
                            final type = (s['type'] ?? 'proof').toString();
                            final team = s['team'] is Map
                                ? (s['team']['name'] ?? 'Team').toString()
                                : (s['team_name'] ?? 'Team').toString();
                            final images = (s['images'] as List? ??
                                    s['image_urls'] as List? ??
                                    const [])
                                .map((e) => e is Map
                                    ? (e['url'] ?? '').toString()
                                    : e.toString())
                                .where((u) => u.isNotEmpty)
                                .toList();

                            final statusColor = status == 'approved'
                                ? AppColors.success
                                : (status == 'rejected'
                                    ? AppColors.error
                                    : AppColors.warning);

                            return PortalCard(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          team,
                                          style: AppTextStyles.titleMedium,
                                        ),
                                      ),
                                      PortalStatusBadge(
                                        label: type.toUpperCase(),
                                        color: type == 'dispute'
                                            ? AppColors.warning
                                            : AppColors.info,
                                      ),
                                      const SizedBox(width: 6),
                                      PortalStatusBadge(
                                        label: status.toUpperCase(),
                                        color: statusColor,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    [
                                      if (s['claimed_rank'] != null)
                                        'Rank #${s['claimed_rank']}',
                                      if (s['claimed_kills'] != null)
                                        '${s['claimed_kills']} Kills',
                                      if (s['team_slot'] != null)
                                        'Slot #${s['team_slot']}',
                                    ].join(' • '),
                                    style: AppTextStyles.bodySmall.copyWith(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if ((s['reason'] ?? '')
                                      .toString()
                                      .isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      s['reason'].toString(),
                                      style: AppTextStyles.bodySmall,
                                    ),
                                  ],
                                  if (images.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    SizedBox(
                                      height: 68,
                                      child: ListView.separated(
                                        scrollDirection: Axis.horizontal,
                                        itemCount: images.length,
                                        separatorBuilder: (_, __) =>
                                            const SizedBox(width: 6),
                                        itemBuilder: (_, idx) => ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          child: AppCachedNetworkImage(
                                            imageUrl: images[idx],
                                            width: 68,
                                            height: 68,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                  if (status == 'pending') ...[
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: OutlinedButton(
                                            onPressed: _reviewing
                                                ? null
                                                : () => _review(id, 'rejected'),
                                            style: OutlinedButton.styleFrom(
                                              side: const BorderSide(
                                                color: AppColors.error,
                                              ),
                                              minimumSize: const Size(0, 36),
                                            ),
                                            child: const Text(
                                              'Reject',
                                              style: TextStyle(
                                                color: AppColors.error,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: ElevatedButton(
                                            onPressed: _reviewing
                                                ? null
                                                : () => _review(id, 'approved'),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor:
                                                  AppColors.success,
                                              minimumSize: const Size(0, 36),
                                            ),
                                            child: const Text('Approve'),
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

// ───────────────────────────────────────────────────────────────────────────
// 3. TOURNAMENT POLLS MANAGEMENT SHEET
// ───────────────────────────────────────────────────────────────────────────

Future<void> showTournamentPollsSheet(
  BuildContext context, {
  required TournamentEntity tournament,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.background,
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.9,
      child: _TournamentPollsSheet(tournament: tournament),
    ),
  );
}

class _TournamentPollsSheet extends ConsumerStatefulWidget {
  const _TournamentPollsSheet({required this.tournament});

  final TournamentEntity tournament;

  @override
  ConsumerState<_TournamentPollsSheet> createState() =>
      _TournamentPollsSheetState();
}

class _TournamentPollsSheetState extends ConsumerState<_TournamentPollsSheet> {
  bool _loading = true;
  bool _mutating = false;
  String? _error;
  List<Map<String, dynamic>> _polls = const [];

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).post(
        ApiConstants.tournamentsPolls,
        data: {'tournament_id': widget.tournament.id},
      );
      if (!mounted) return;
      setState(() {
        _polls = (res['data'] as List? ?? const [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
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
        _error = 'Could not load polls.';
      });
    }
  }

  Future<void> _createPoll() async {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final optCtrls = [TextEditingController(), TextEditingController()];
    String voterScope = 'public';
    bool allowMultiple = false;

    final submit = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: const Text('Create Tournament Poll'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Question / Title *',
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: descCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Description (optional)',
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: voterScope,
                  decoration: const InputDecoration(
                    labelText: 'Who can vote?',
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem(value: 'public', child: Text('Public')),
                    DropdownMenuItem(
                      value: 'participants',
                      child: Text('Registered Players Only'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialog(() => voterScope = v);
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: allowMultiple,
                  dense: true,
                  title: const Text('Allow multiple selections'),
                  onChanged: (v) => setDialog(() => allowMultiple = v),
                ),
                const SizedBox(height: 6),
                ...List.generate(
                  optCtrls.length,
                  (i) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: TextField(
                      controller: optCtrls[i],
                      decoration: InputDecoration(
                        labelText: 'Option ${i + 1} *',
                        isDense: true,
                      ),
                    ),
                  ),
                ),
                if (optCtrls.length < 8)
                  TextButton.icon(
                    onPressed: () =>
                        setDialog(() => optCtrls.add(TextEditingController())),
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: const Text('Add Option'),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );

    final title = titleCtrl.text.trim();
    final desc = descCtrl.text.trim();
    final options = optCtrls
        .map((c) => c.text.trim())
        .where((s) => s.isNotEmpty)
        .map((s) => {'label': s})
        .toList();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      titleCtrl.dispose();
      descCtrl.dispose();
      for (final c in optCtrls) {
        c.dispose();
      }
    });

    if (submit != true || !mounted) return;
    if (title.length < 3 || options.length < 2) {
      showPortalSnackBar(
        context,
        'Enter a question and at least 2 options.',
        isError: true,
      );
      return;
    }

    setState(() => _mutating = true);
    try {
      await ref.read(apiClientProvider).post(
        ApiConstants.tournamentsPollsStore,
        data: {
          'tournament_id': widget.tournament.id,
          'title': title,
          if (desc.isNotEmpty) 'description': desc,
          'scope': 'tournament',
          'voter_scope': voterScope,
          'allow_multiple': allowMultiple,
          'options': options,
        },
      );
      if (!mounted) return;
      setState(() => _mutating = false);
      showPortalSnackBar(context, 'Poll created.');
      await _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _mutating = false);
      showPortalSnackBar(context, e.message, isError: true);
    }
  }

  Future<void> _toggleStatus(int pollId, String currentStatus) async {
    final next = currentStatus == 'active' ? 'closed' : 'active';
    setState(() => _mutating = true);
    try {
      await ref.read(apiClientProvider).post(
        ApiConstants.tournamentsPollsStatus,
        data: {
          'tournament_id': widget.tournament.id,
          'poll_id': pollId,
          'status': next,
        },
      );
      if (!mounted) return;
      setState(() => _mutating = false);
      await _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _mutating = false);
      showPortalSnackBar(context, e.message, isError: true);
    }
  }

  Future<void> _deletePoll(int pollId) async {
    setState(() => _mutating = true);
    try {
      await ref.read(apiClientProvider).post(
        ApiConstants.tournamentsPollsDelete,
        data: {
          'tournament_id': widget.tournament.id,
          'poll_id': pollId,
        },
      );
      if (!mounted) return;
      setState(() => _mutating = false);
      showPortalSnackBar(context, 'Poll deleted.');
      await _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _mutating = false);
      showPortalSnackBar(context, e.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 10),
          child: Row(
            children: [
              const Icon(Icons.poll_rounded, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Polls • ${widget.tournament.name}',
                  style: AppTextStyles.titleMedium,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton.icon(
                onPressed: _mutating ? null : _createPoll,
                icon: const Icon(Icons.add_rounded, size: 17),
                label: const Text('New'),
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
                  ? PortalStateView.error(message: _error!, onRetry: _load)
                  : _polls.isEmpty
                      ? PortalStateView(
                          icon: Icons.poll_outlined,
                          title: 'No polls yet',
                          message:
                              'Create polls so players and fans can vote directly inside the tournament.',
                          actionLabel: 'Create Poll',
                          actionIcon: Icons.add_rounded,
                          onAction: _createPoll,
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          itemCount: _polls.length,
                          itemBuilder: (_, i) {
                            final p = _polls[i];
                            final id = (p['id'] as num?)?.toInt() ?? 0;
                            final status = (p['status'] ?? 'active').toString();
                            final options = (p['options'] as List? ?? const [])
                                .whereType<Map>()
                                .toList();
                            return PortalCard(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          (p['title'] ?? 'Poll').toString(),
                                          style: AppTextStyles.titleMedium,
                                        ),
                                      ),
                                      PortalStatusBadge(
                                        label: status.toUpperCase(),
                                        color: status == 'active'
                                            ? AppColors.success
                                            : AppColors.textSecondary,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${p['total_votes'] ?? 0} total vote(s)',
                                    style: AppTextStyles.bodySmall,
                                  ),
                                  const SizedBox(height: 8),
                                  ...options.map((o) => Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 4),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                (o['label'] ?? '').toString(),
                                                style: AppTextStyles.bodySmall
                                                    .copyWith(
                                                  color: AppColors.textPrimary,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              '${o['votes_count'] ?? 0}',
                                              style: AppTextStyles.bodySmall
                                                  .copyWith(
                                                color: AppColors.primary,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                      )),
                                  const Divider(
                                    color: AppColors.divider,
                                    height: 16,
                                  ),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      TextButton(
                                        onPressed: _mutating
                                            ? null
                                            : () => _toggleStatus(id, status),
                                        child: Text(
                                          status == 'active'
                                              ? 'Close Poll'
                                              : 'Reopen',
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: _mutating
                                            ? null
                                            : () => _deletePoll(id),
                                        child: const Text(
                                          'Delete',
                                          style: TextStyle(
                                            color: AppColors.error,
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

// ───────────────────────────────────────────────────────────────────────────
// 4. BULK GROUP / MATCH GENERATORS
// ───────────────────────────────────────────────────────────────────────────

Future<bool?> showBulkGroupToolsSheet(
  BuildContext context, {
  required WidgetRef ref,
  required int roundId,
}) async {
  final countCtrl = TextEditingController(text: '4');
  bool busy = false;

  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (context, setDialog) => AlertDialog(
        title: const Text('Group Tools'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: countCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Total Groups (e.g. 4 for A–D)',
                isDense: true,
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: busy
                  ? null
                  : () async {
                      setDialog(() => busy = true);
                      try {
                        final res = await ref.read(apiClientProvider).post(
                          ApiConstants.groupsGenerate,
                          data: {
                            'round_id': roundId,
                            'count': int.tryParse(countCtrl.text.trim()) ?? 4,
                          },
                        );
                        if (!context.mounted) return;
                        showPortalSnackBar(
                          context,
                          (res['message'] ?? 'Groups generated.').toString(),
                        );
                        Navigator.of(ctx).pop(true);
                      } on ApiException catch (e) {
                        if (!context.mounted) return;
                        setDialog(() => busy = false);
                        showPortalSnackBar(context, e.message, isError: true);
                      }
                    },
              icon: const Icon(Icons.auto_awesome_rounded, size: 16),
              label: const Text('Auto-Generate Groups'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: busy
                  ? null
                  : () async {
                      setDialog(() => busy = true);
                      try {
                        final res = await ref.read(apiClientProvider).post(
                          ApiConstants.groupsAutoDistribute,
                          data: {'round_id': roundId, 'shuffle': false},
                        );
                        if (!context.mounted) return;
                        showPortalSnackBar(
                          context,
                          (res['message'] ?? 'Teams distributed.').toString(),
                        );
                        Navigator.of(ctx).pop(true);
                      } on ApiException catch (e) {
                        if (!context.mounted) return;
                        setDialog(() => busy = false);
                        showPortalSnackBar(context, e.message, isError: true);
                      }
                    },
              icon: const Icon(Icons.balance_rounded, size: 16),
              label: const Text('Auto-Distribute Teams'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: busy
                  ? null
                  : () async {
                      setDialog(() => busy = true);
                      try {
                        final res = await ref.read(apiClientProvider).post(
                          ApiConstants.groupsAutoDistribute,
                          data: {'round_id': roundId, 'shuffle': true},
                        );
                        if (!context.mounted) return;
                        showPortalSnackBar(
                          context,
                          (res['message'] ?? 'Teams shuffled into groups.')
                              .toString(),
                        );
                        Navigator.of(ctx).pop(true);
                      } on ApiException catch (e) {
                        if (!context.mounted) return;
                        setDialog(() => busy = false);
                        showPortalSnackBar(context, e.message, isError: true);
                      }
                    },
              icon: const Icon(Icons.shuffle_rounded, size: 16),
              label: const Text('Shuffle & Distribute Teams'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.of(ctx).pop(false),
            child: const Text('Close'),
          ),
        ],
      ),
    ),
  );
  WidgetsBinding.instance.addPostFrameCallback((_) => countCtrl.dispose());
  return ok;
}

Future<bool?> showGenerateMatchesDialog(
  BuildContext context, {
  required WidgetRef ref,
  required int groupId,
}) async {
  final countCtrl = TextEditingController(text: '3');
  bool busy = false;

  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (context, setDialog) => AlertDialog(
        title: const Text('Bulk Generate Matches'),
        content: TextField(
          controller: countCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Number of matches to add',
            isDense: true,
          ),
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: busy
                ? null
                : () async {
                    setDialog(() => busy = true);
                    try {
                      final res = await ref.read(apiClientProvider).post(
                        ApiConstants.matchesGenerate,
                        data: {
                          'group_id': groupId,
                          'count': int.tryParse(countCtrl.text.trim()) ?? 3,
                        },
                      );
                      if (!context.mounted) return;
                      showPortalSnackBar(
                        context,
                        (res['message'] ?? 'Matches generated.').toString(),
                      );
                      Navigator.of(ctx).pop(true);
                    } on ApiException catch (e) {
                      if (!context.mounted) return;
                      setDialog(() => busy = false);
                      showPortalSnackBar(context, e.message, isError: true);
                    }
                  },
            child: const Text('Generate'),
          ),
        ],
      ),
    ),
  );
  WidgetsBinding.instance.addPostFrameCallback((_) => countCtrl.dispose());
  return ok;
}
