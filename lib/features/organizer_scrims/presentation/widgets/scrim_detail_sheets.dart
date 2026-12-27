import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/organizer_scrim_entity.dart';
import '../controller/organizer_scrim_controller.dart';
import 'scrim_ui_helpers.dart';

Future<ScrimActionResult?> showPublishScrimRoomSheet(
  BuildContext context, {
  required int seriesId,
  required OrgScrimSessionEntity session,
  OrgScrimMatchEntity? match,
}) {
  return showModalBottomSheet<ScrimActionResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.cardBackground,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (_) => _PublishRoomSheet(
      seriesId: seriesId,
      session: session,
      match: match,
    ),
  );
}

class _PublishRoomSheet extends ConsumerStatefulWidget {
  const _PublishRoomSheet({
    required this.seriesId,
    required this.session,
    this.match,
  });

  final int seriesId;
  final OrgScrimSessionEntity session;
  final OrgScrimMatchEntity? match;

  @override
  ConsumerState<_PublishRoomSheet> createState() => _PublishRoomSheetState();
}

class _PublishRoomSheetState extends ConsumerState<_PublishRoomSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _idCtrl;
  late final TextEditingController _passCtrl;
  late bool _publishNow;
  bool _submitting = false;
  String? _generalError;
  Map<String, String> _serverErrors = const {};

  @override
  void initState() {
    super.initState();
    _idCtrl = TextEditingController(text: widget.match?.roomId ?? '');
    _passCtrl = TextEditingController(text: widget.match?.roomPassword ?? '');
    _publishNow = true;
  }

  @override
  void dispose() {
    _idCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  void _clearFieldError(String key) {
    if (_serverErrors.containsKey(key)) {
      setState(() {
        _serverErrors = Map.of(_serverErrors)..remove(key);
      });
    }
  }

  Future<void> _submit() async {
    setState(() {
      _generalError = null;
      _serverErrors = const {};
    });
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _submitting = true);
    final res = await ref
        .read(organizerScrimControllerProvider.notifier)
        .publishRoom(
          widget.seriesId,
          widget.session.id,
          matchId: widget.match?.id,
          roomId: _idCtrl.text,
          roomPassword: _passCtrl.text,
          publish: _publishNow,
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
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;
    final bottomPad =
        (bottomInset > bottomSafe ? bottomInset : bottomSafe) + AppSpacing.lg;
    final matchTitle = widget.match != null
        ? (widget.match!.name ??
            'Match #${widget.match!.matchNumber ?? widget.match!.id}')
        : 'All Matches in ${widget.session.slotLabel ?? 'Lobby'}';

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        bottomPad,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ScrimSheetHandle(),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: const Icon(
                      Icons.vpn_key_rounded,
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
                          widget.match == null
                              ? 'Broadcast Room Credentials'
                              : (widget.match!.roomPublished
                                  ? 'Update Room Credentials'
                                  : 'Set Room Credentials'),
                          style: AppTextStyles.titleMedium,
                        ),
                        Text(
                          matchTitle,
                          style: AppTextStyles.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed:
                        _submitting ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _idCtrl,
                enabled: !_submitting,
                maxLength: 64,
                style: AppTextStyles.titleMedium,
                onChanged: (_) => _clearFieldError('room_id'),
                decoration: InputDecoration(
                  labelText: _publishNow ? 'Room ID *' : 'Room ID',
                  hintText: 'Enter custom room ID',
                  prefixIcon: const Icon(
                    Icons.meeting_room_outlined,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                  counterText: '',
                  errorText: _serverErrors['room_id'],
                ),
                validator: (v) {
                  final text = (v ?? '').trim();
                  if (_publishNow && text.isEmpty) {
                    return 'Room ID is required before publishing.';
                  }
                  if (text.length > 64) return 'Max 64 characters.';
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _passCtrl,
                enabled: !_submitting,
                maxLength: 64,
                style: AppTextStyles.titleMedium,
                onChanged: (_) => _clearFieldError('room_password'),
                decoration: InputDecoration(
                  labelText: 'Room Password',
                  hintText: 'Leave empty if no password',
                  prefixIcon: const Icon(
                    Icons.lock_outline_rounded,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                  counterText: '',
                  errorText: _serverErrors['room_password'],
                ),
                validator: (v) =>
                    ((v ?? '').trim().length > 64) ? 'Max 64 characters.' : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: SwitchListTile(
                  value: _publishNow,
                  onChanged:
                      _submitting ? null : (v) => setState(() => _publishNow = v),
                  activeThumbColor: AppColors.primary,
                  title: const Text(
                    'Publish to confirmed teams',
                    style: AppTextStyles.titleMedium,
                  ),
                  subtitle: Text(
                    _publishNow
                        ? 'Confirmed squads can view ID & Password immediately.'
                        : 'Saved as draft — hidden from players until published.',
                    style: AppTextStyles.bodySmall,
                  ),
                ),
              ),
              if (_generalError != null && _serverErrors.isEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                ScrimErrorBanner(message: _generalError!),
              ] else if (_generalError != null) ...[
                const SizedBox(height: AppSpacing.md),
                ScrimErrorBanner(
                  message: _generalError!,
                  details: _serverErrors.entries
                      .where((e) =>
                          e.key != 'room_id' && e.key != 'room_password')
                      .map((e) => e.value)
                      .toList(),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _submitting ? null : _submit,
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
                      : Icon(
                          _publishNow
                              ? Icons.send_rounded
                              : Icons.save_outlined,
                          size: 18,
                        ),
                  label: Text(
                    _publishNow ? 'Save & Publish Room' : 'Save Draft',
                    style: AppTextStyles.labelLarge,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ManualPlayerRow {
  _ManualPlayerRow({
    String name = '',
    String gameUid = '',
    this.role = 'fragger',
  })  : nameCtrl = TextEditingController(text: name),
        uidCtrl = TextEditingController(text: gameUid);

  final TextEditingController nameCtrl;
  final TextEditingController uidCtrl;
  String role;

  void dispose() {
    nameCtrl.dispose();
    uidCtrl.dispose();
  }
}

Future<ScrimActionResult?> showAddScrimTeamSheet(
  BuildContext context, {
  required int seriesId,
  required OrgScrimSessionEntity session,
  int maxPlayersPerTeam = 4,
}) {
  return showModalBottomSheet<ScrimActionResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.cardBackground,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.9,
      child: _AddTeamSheet(
        seriesId: seriesId,
        session: session,
        maxPlayersPerTeam: maxPlayersPerTeam < 1 ? 4 : maxPlayersPerTeam,
      ),
    ),
  );
}

class _AddTeamSheet extends ConsumerStatefulWidget {
  const _AddTeamSheet({
    required this.seriesId,
    required this.session,
    required this.maxPlayersPerTeam,
  });

  final int seriesId;
  final OrgScrimSessionEntity session;
  final int maxPlayersPerTeam;

  @override
  ConsumerState<_AddTeamSheet> createState() => _AddTeamSheetState();
}

class _AddTeamSheetState extends ConsumerState<_AddTeamSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _tagCtrl = TextEditingController();
  final _countryCtrl = TextEditingController();
  final List<_ManualPlayerRow> _players = [];
  bool _submitting = false;
  String? _generalError;
  Map<String, String> _serverErrors = const {};

  static const _roles = ['igl', 'fragger', 'support', 'sniper', 'scout'];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _tagCtrl.dispose();
    _countryCtrl.dispose();
    for (final p in _players) {
      p.dispose();
    }
    super.dispose();
  }

  void _clearFieldError(String key) {
    if (_serverErrors.containsKey(key)) {
      setState(() {
        _serverErrors = Map.of(_serverErrors)..remove(key);
      });
    }
  }

  void _addPlayerRow() {
    if (_players.length >= widget.maxPlayersPerTeam) return;
    setState(() {
      _players.add(
        _ManualPlayerRow(
          role: _players.isEmpty ? 'igl' : 'fragger',
        ),
      );
      _clearFieldError('players');
    });
  }

  void _removePlayerRow(int index) {
    setState(() {
      final removed = _players.removeAt(index);
      removed.dispose();
      _serverErrors = Map.of(_serverErrors)
        ..removeWhere((k, _) => k.startsWith('players.'));
    });
  }

  Future<void> _submit() async {
    setState(() {
      _generalError = null;
      _serverErrors = const {};
    });
    if (!(_formKey.currentState?.validate() ?? false)) return;

    // Validate optional player rows & check duplicate UIDs
    final seenUids = <String>{};
    final playersPayload = <Map<String, dynamic>>[];
    for (var i = 0; i < _players.length; i++) {
      final p = _players[i];
      final pName = p.nameCtrl.text.trim();
      final pUid = p.uidCtrl.text.trim();

      if (pName.isEmpty) {
        setState(() => _generalError = 'Player #${i + 1}: IGN is required.');
        return;
      }
      if (pUid.isNotEmpty) {
        if (!RegExp(r'^\d{2,18}$').hasMatch(pUid)) {
          setState(
            () => _generalError = 'Player #${i + 1}: Game UID must be 2–18 digits.',
          );
          return;
        }
        if (!seenUids.add(pUid.toLowerCase())) {
          setState(
            () => _generalError = 'Duplicate Game UID "$pUid" in roster.',
          );
          return;
        }
      }

      playersPayload.add({
        'name': pName,
        if (pUid.isNotEmpty) 'game_uid': pUid,
        'role': p.role,
      });
    }

    setState(() => _submitting = true);
    final res = await ref
        .read(organizerScrimControllerProvider.notifier)
        .registerTeam(
          widget.seriesId,
          widget.session.id,
          name: _nameCtrl.text,
          shortName: _tagCtrl.text,
          country: _countryCtrl.text,
          players: playersPayload,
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
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;
    final bottomPad =
        (bottomInset > bottomSafe ? bottomInset : bottomSafe) + AppSpacing.lg;

    final spotsLeft =
        (widget.session.capacity - widget.session.confirmedCount).clamp(0, 999);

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
                    Icons.group_add_rounded,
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
                        'Add Team Manually',
                        style: AppTextStyles.titleMedium,
                      ),
                      Text(
                        widget.session.capacity > 0
                            ? '$spotsLeft team spot(s) remaining in ${widget.session.slotLabel ?? 'slot'}'
                            : 'Team will be added and auto-confirmed.',
                        style: AppTextStyles.bodySmall,
                      ),
                    ],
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
            child: Form(
              key: _formKey,
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.md,
                  bottomPad,
                ),
                children: [
                  if (_generalError != null) ...[
                    ScrimErrorBanner(
                      message: _generalError!,
                      details: _serverErrors.entries
                          .where(
                            (e) =>
                                e.key != 'name' &&
                                e.key != 'short_name' &&
                                e.key != 'country' &&
                                !e.key.startsWith('players.'),
                          )
                          .map((e) => e.value)
                          .toList(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],

                  // ── Team Info ──
                  TextFormField(
                    controller: _nameCtrl,
                    enabled: !_submitting,
                    maxLength: 40,
                    textCapitalization: TextCapitalization.words,
                    style: AppTextStyles.titleMedium,
                    onChanged: (_) => _clearFieldError('name'),
                    decoration: InputDecoration(
                      labelText: 'Team Name *',
                      hintText: 'e.g. Team SouL',
                      prefixIcon: const Icon(
                        Icons.shield_outlined,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                      errorText: _serverErrors['name'],
                    ),
                    validator: (v) {
                      final text = (v ?? '').trim();
                      if (text.isEmpty) return 'Team name is required.';
                      if (text.length < 2) return 'Enter at least 2 characters.';
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _tagCtrl,
                          enabled: !_submitting,
                          maxLength: 6,
                          textCapitalization: TextCapitalization.characters,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[A-Za-z0-9]'),
                            ),
                          ],
                          style: AppTextStyles.titleMedium,
                          onChanged: (_) => _clearFieldError('short_name'),
                          decoration: InputDecoration(
                            labelText: 'Team Tag',
                            hintText: 'e.g. SOUL',
                            errorText: _serverErrors['short_name'],
                          ),
                          validator: (v) {
                            final text = (v ?? '').trim();
                            if (text.isNotEmpty && text.length < 2) {
                              return '2–6 chars';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: TextFormField(
                          controller: _countryCtrl,
                          enabled: !_submitting,
                          maxLength: 3,
                          textCapitalization: TextCapitalization.characters,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[A-Za-z]'),
                            ),
                          ],
                          style: AppTextStyles.titleMedium,
                          onChanged: (_) => _clearFieldError('country'),
                          decoration: InputDecoration(
                            labelText: 'Country',
                            hintText: 'e.g. IND',
                            errorText: _serverErrors['country'],
                          ),
                          validator: (v) {
                            final text = (v ?? '').trim();
                            if (text.isNotEmpty && text.length < 2) {
                              return '2–3 letters';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: AppSpacing.md),
                  const Divider(color: AppColors.divider, height: 1),
                  const SizedBox(height: AppSpacing.md),

                  // ── Squad Players Builder ──
                  Row(
                    children: [
                      const Icon(
                        Icons.people_alt_outlined,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Players (${_players.length}/${widget.maxPlayersPerTeam})',
                              style: AppTextStyles.titleMedium,
                            ),
                            const Text(
                              'Optional — add squad roster now or later',
                              style: AppTextStyles.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      if (_players.length < widget.maxPlayersPerTeam)
                        TextButton.icon(
                          onPressed: _submitting ? null : _addPlayerRow,
                          style: TextButton.styleFrom(
                            backgroundColor:
                                AppColors.primary.withValues(alpha: 0.14),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(AppRadius.full),
                            ),
                          ),
                          icon: const Icon(
                            Icons.person_add_alt_1_rounded,
                            size: 15,
                            color: AppColors.primary,
                          ),
                          label: const Text(
                            'Add Player',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),

                  if (_players.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: const Text(
                        'No players added yet. Tap "+ Add Player" to include IGN, UID & role.',
                        style: AppTextStyles.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                    )
                  else
                    ...List.generate(_players.length, (i) {
                      final p = _players[i];
                      final nameErr = _serverErrors['players.$i.name'];
                      final uidErr = _serverErrors['players.$i.game_uid'];

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary
                                        .withValues(alpha: 0.14),
                                    borderRadius:
                                        BorderRadius.circular(AppRadius.sm),
                                  ),
                                  child: Text(
                                    'PLAYER #${i + 1}',
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                IconButton(
                                  onPressed: _submitting
                                      ? null
                                      : () => _removePlayerRow(i),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 18,
                                    color: AppColors.error,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: TextFormField(
                                    controller: p.nameCtrl,
                                    enabled: !_submitting,
                                    maxLength: 20,
                                    style: AppTextStyles.bodyMedium.copyWith(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    onChanged: (_) =>
                                        _clearFieldError('players.$i.name'),
                                    decoration: InputDecoration(
                                      labelText: 'IGN *',
                                      isDense: true,
                                      counterText: '',
                                      errorText: nameErr,
                                    ),
                                    validator: (v) =>
                                        (v == null || v.trim().isEmpty)
                                            ? 'Required'
                                            : null,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 2,
                                  child: TextFormField(
                                    controller: p.uidCtrl,
                                    enabled: !_submitting,
                                    maxLength: 18,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
                                    style: AppTextStyles.bodyMedium.copyWith(
                                      color: AppColors.textPrimary,
                                    ),
                                    onChanged: (_) => _clearFieldError(
                                      'players.$i.game_uid',
                                    ),
                                    decoration: InputDecoration(
                                      labelText: 'UID',
                                      isDense: true,
                                      counterText: '',
                                      errorText: uidErr,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: _roles.map((r) {
                                final selected = p.role == r;
                                return GestureDetector(
                                  onTap: _submitting
                                      ? null
                                      : () => setState(() => p.role = r),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? AppColors.primary
                                              .withValues(alpha: 0.18)
                                          : AppColors.cardBackground,
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.full,
                                      ),
                                      border: Border.all(
                                        color: selected
                                            ? AppColors.primary
                                            : AppColors.cardBorder,
                                      ),
                                    ),
                                    child: Text(
                                      r.toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 10,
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
                          ],
                        ),
                      );
                    }),

                  const SizedBox(height: AppSpacing.md),
                ],
              ),
            ),
          ),

          // ── Sticky Submit Bar ──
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
            child: SizedBox(
              height: 50,
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _submitting ? null : _submit,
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
                    : const Icon(Icons.check_rounded, size: 18),
                label: Text(
                  _players.isEmpty
                      ? 'Register & Confirm Team'
                      : 'Register Team (${_players.length} Players)',
                  style: AppTextStyles.labelLarge,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<ScrimActionResult?> showAddScrimMatchSheet(
  BuildContext context, {
  required int seriesId,
  required OrgScrimSessionEntity session,
}) {
  return showModalBottomSheet<ScrimActionResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.cardBackground,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (_) => _AddMatchSheet(seriesId: seriesId, session: session),
  );
}

class _AddMatchSheet extends ConsumerStatefulWidget {
  const _AddMatchSheet({required this.seriesId, required this.session});
  final int seriesId;
  final OrgScrimSessionEntity session;

  @override
  ConsumerState<_AddMatchSheet> createState() => _AddMatchSheetState();
}

class _AddMatchSheetState extends ConsumerState<_AddMatchSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  final _mapCtrl = TextEditingController();
  bool _submitting = false;
  String? _generalError;
  Map<String, String> _serverErrors = const {};

  static const _quickMaps = ['Erangel', 'Miramar', 'Sanhok', 'Vikendi', 'Livik'];

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(
      text: 'Match ${widget.session.matches.length + 1}',
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _mapCtrl.dispose();
    super.dispose();
  }

  void _clearFieldError(String key) {
    if (_serverErrors.containsKey(key)) {
      setState(() {
        _serverErrors = Map.of(_serverErrors)..remove(key);
      });
    }
  }

  Future<void> _submit() async {
    setState(() {
      _generalError = null;
      _serverErrors = const {};
    });
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _submitting = true);
    final res = await ref
        .read(organizerScrimControllerProvider.notifier)
        .createMatch(
          widget.seriesId,
          widget.session.id,
          name: _nameCtrl.text,
          map: _mapCtrl.text,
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
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;
    final bottomPad =
        (bottomInset > bottomSafe ? bottomInset : bottomSafe) + AppSpacing.lg;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        bottomPad,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ScrimSheetHandle(),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: const Icon(
                      Icons.sports_esports_rounded,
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
                          'Add Match',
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
                    onPressed:
                        _submitting ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _nameCtrl,
                enabled: !_submitting,
                maxLength: 80,
                style: AppTextStyles.titleMedium,
                onChanged: (_) => _clearFieldError('name'),
                decoration: InputDecoration(
                  labelText: 'Match Name',
                  hintText: 'e.g. Match 1',
                  counterText: '',
                  errorText: _serverErrors['name'],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _mapCtrl,
                enabled: !_submitting,
                maxLength: 40,
                style: AppTextStyles.titleMedium,
                onChanged: (_) => _clearFieldError('map'),
                decoration: InputDecoration(
                  labelText: 'Map (optional)',
                  hintText: 'e.g. Erangel',
                  prefixIcon: const Icon(
                    Icons.map_outlined,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                  counterText: '',
                  errorText: _serverErrors['map'],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _quickMaps
                    .map(
                      (m) => ActionChip(
                        label: Text(
                          m,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: _mapCtrl.text == m
                                ? AppColors.primary
                                : AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        backgroundColor: _mapCtrl.text == m
                            ? AppColors.primary.withValues(alpha: 0.16)
                            : AppColors.surface,
                        side: BorderSide(
                          color: _mapCtrl.text == m
                              ? AppColors.primary
                              : AppColors.cardBorder,
                        ),
                        onPressed: _submitting
                            ? null
                            : () => setState(() {
                                  _mapCtrl.text = m;
                                  _clearFieldError('map');
                                }),
                      ),
                    )
                    .toList(),
              ),
              if (_generalError != null) ...[
                const SizedBox(height: AppSpacing.md),
                ScrimErrorBanner(
                  message: _generalError!,
                  details: _serverErrors.entries
                      .where((e) => e.key != 'name' && e.key != 'map')
                      .map((e) => e.value)
                      .toList(),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _submitting ? null : _submit,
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
                      : const Icon(Icons.add_rounded, size: 18),
                  label: const Text(
                    'Add Match',
                    style: AppTextStyles.labelLarge,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<ScrimActionResult?> showRejectBookingSheet(
  BuildContext context, {
  required int seriesId,
  required OrgScrimBookingEntity booking,
}) {
  return showModalBottomSheet<ScrimActionResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.cardBackground,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (_) => _RejectBookingSheet(seriesId: seriesId, booking: booking),
  );
}

class _RejectBookingSheet extends ConsumerStatefulWidget {
  const _RejectBookingSheet({required this.seriesId, required this.booking});
  final int seriesId;
  final OrgScrimBookingEntity booking;

  @override
  ConsumerState<_RejectBookingSheet> createState() =>
      _RejectBookingSheetState();
}

class _RejectBookingSheetState extends ConsumerState<_RejectBookingSheet> {
  final _ctrl = TextEditingController();
  bool _submitting = false;
  String? _error;
  Map<String, String> _serverErrors = const {};

  static const _quickReasons = [
    'Incomplete squad details',
    'Duplicate registration',
    'Slots are full',
    'Rule violation',
  ];

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_ctrl.text.trim().length > 250) {
      setState(() => _error = 'Reason must be 250 characters or fewer.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
      _serverErrors = const {};
    });

    final res = await ref
        .read(organizerScrimControllerProvider.notifier)
        .rejectBooking(
          widget.seriesId,
          widget.booking.id,
          reason: _ctrl.text,
        );
    if (!mounted) return;
    if (res.ok) {
      Navigator.of(context).pop(res);
    } else {
      setState(() {
        _submitting = false;
        _error = res.message;
        _serverErrors = res.fieldErrors;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;
    final bottomPad =
        (bottomInset > bottomSafe ? bottomInset : bottomSafe) + AppSpacing.lg;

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
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: const Icon(
                    Icons.block_rounded,
                    color: AppColors.error,
                    size: 20,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm + 2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Reject ${widget.booking.teamName ?? 'Booking'}?',
                        style: AppTextStyles.titleMedium,
                      ),
                      if (widget.booking.referenceCode != null)
                        Text(
                          widget.booking.referenceCode!,
                          style: AppTextStyles.bodySmall,
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _ctrl,
              enabled: !_submitting,
              maxLines: 3,
              maxLength: 250,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textPrimary,
              ),
              decoration: InputDecoration(
                labelText: 'Reason (optional)',
                hintText: 'Let the squad know why their booking was rejected',
                errorText: _serverErrors['reason'],
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _quickReasons
                  .map(
                    (r) => ActionChip(
                      label: Text(
                        r,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                      backgroundColor: AppColors.surface,
                      side: const BorderSide(color: AppColors.cardBorder),
                      onPressed: _submitting
                          ? null
                          : () => setState(() => _ctrl.text = r),
                    ),
                  )
                  .toList(),
            ),
            if (_error != null && _serverErrors.isEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              ScrimErrorBanner(message: _error!),
            ],
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        _submitting ? null : () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      side: const BorderSide(color: AppColors.cardBorder),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.full),
                      ),
                    ),
                    child: const Text('Cancel', style: AppTextStyles.bodyMedium),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _submitting ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      backgroundColor: AppColors.error,
                      foregroundColor: AppColors.textPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.full),
                      ),
                    ),
                    child: _submitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.textPrimary,
                            ),
                          )
                        : Text(
                            'Reject Booking',
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Future<ScrimActionResult?> showEditScrimMatchSheet(
  BuildContext context, {
  required int seriesId,
  required OrgScrimSessionEntity session,
  required OrgScrimMatchEntity match,
}) {
  return showModalBottomSheet<ScrimActionResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.cardBackground,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (_) => _EditMatchSheet(
      seriesId: seriesId,
      session: session,
      match: match,
    ),
  );
}

class _EditMatchSheet extends ConsumerStatefulWidget {
  const _EditMatchSheet({
    required this.seriesId,
    required this.session,
    required this.match,
  });

  final int seriesId;
  final OrgScrimSessionEntity session;
  final OrgScrimMatchEntity match;

  @override
  ConsumerState<_EditMatchSheet> createState() => _EditMatchSheetState();
}

class _EditMatchSheetState extends ConsumerState<_EditMatchSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _numCtrl;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _mapCtrl;
  late String _status;
  String? _scheduledAt;
  bool _submitting = false;
  String? _generalError;
  Map<String, String> _serverErrors = const {};

  static const _quickMaps = ['Erangel', 'Miramar', 'Sanhok', 'Vikendi', 'Livik'];
  static const _statuses = ['scheduled', 'live', 'completed', 'cancelled'];

  @override
  void initState() {
    super.initState();
    _numCtrl = TextEditingController(
      text: widget.match.matchNumber?.toString() ?? '',
    );
    _nameCtrl = TextEditingController(
      text: widget.match.name ?? 'Match ${widget.match.matchNumber ?? ''}',
    );
    _mapCtrl = TextEditingController(text: widget.match.map ?? '');
    _scheduledAt = widget.match.scheduledAt;
    final rawStatus = (widget.match.status ?? 'scheduled').toLowerCase();
    _status = _statuses.contains(rawStatus) ? rawStatus : 'scheduled';
  }

  Future<void> _pickScheduledAt() async {
    final now = DateTime.now();
    final initial = _scheduledAt != null
        ? (DateTime.tryParse(_scheduledAt!.replaceFirst(' ', 'T')) ?? now)
        : now;
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now.subtract(const Duration(days: 30)),
      lastDate: now.add(const Duration(days: 120)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initial.hour, minute: initial.minute),
    );
    if (time == null || !mounted) return;
    final combined = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    setState(() {
      _scheduledAt = ScrimFormatters.formatDateTimeApi(combined);
      _clearFieldError('scheduled_at');
    });
  }

  @override
  void dispose() {
    _numCtrl.dispose();
    _nameCtrl.dispose();
    _mapCtrl.dispose();
    super.dispose();
  }

  void _clearFieldError(String key) {
    if (_serverErrors.containsKey(key)) {
      setState(() {
        _serverErrors = Map.of(_serverErrors)..remove(key);
      });
    }
  }

  Future<void> _submit() async {
    setState(() {
      _generalError = null;
      _serverErrors = const {};
    });
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _submitting = true);
    final res = await ref
        .read(organizerScrimControllerProvider.notifier)
        .updateMatch(
          widget.seriesId,
          matchId: widget.match.id,
          matchNumber: int.tryParse(_numCtrl.text.trim()),
          name: _nameCtrl.text,
          map: _mapCtrl.text,
          scheduledAt: _scheduledAt,
          status: _status,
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
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;
    final bottomPad =
        (bottomInset > bottomSafe ? bottomInset : bottomSafe) + AppSpacing.lg;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        bottomPad,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ScrimSheetHandle(),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: const Icon(
                      Icons.edit_rounded,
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
                          'Edit Match',
                          style: AppTextStyles.titleMedium,
                        ),
                        Text(
                          widget.session.slotLabel ??
                              'Slot #${widget.session.id}',
                          style: AppTextStyles.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed:
                        _submitting ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 100,
                    child: TextFormField(
                      controller: _numCtrl,
                      enabled: !_submitting,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: AppTextStyles.titleMedium,
                      onChanged: (_) => _clearFieldError('match_number'),
                      decoration: InputDecoration(
                        labelText: 'Match # *',
                        errorText: _serverErrors['match_number'],
                      ),
                      validator: (v) {
                        final n = int.tryParse(v?.trim() ?? '');
                        if (n == null || n < 1 || n > 99) return '1–99';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: TextFormField(
                      controller: _nameCtrl,
                      enabled: !_submitting,
                      maxLength: 80,
                      style: AppTextStyles.titleMedium,
                      onChanged: (_) => _clearFieldError('name'),
                      decoration: InputDecoration(
                        labelText: 'Match Name',
                        hintText: 'e.g. Match 1',
                        counterText: '',
                        errorText: _serverErrors['name'],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _mapCtrl,
                enabled: !_submitting,
                maxLength: 40,
                style: AppTextStyles.titleMedium,
                onChanged: (_) => _clearFieldError('map'),
                decoration: InputDecoration(
                  labelText: 'Map (optional)',
                  hintText: 'e.g. Erangel',
                  prefixIcon: const Icon(
                    Icons.map_outlined,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                  counterText: '',
                  errorText: _serverErrors['map'],
                ),
              ),
              const SizedBox(height: AppSpacing.xs + 2),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _quickMaps
                    .map(
                      (m) => ActionChip(
                        label: Text(
                          m,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: _mapCtrl.text == m
                                ? AppColors.primary
                                : AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        backgroundColor: _mapCtrl.text == m
                            ? AppColors.primary.withValues(alpha: 0.16)
                            : AppColors.surface,
                        side: BorderSide(
                          color: _mapCtrl.text == m
                              ? AppColors.primary
                              : AppColors.cardBorder,
                        ),
                        onPressed: _submitting
                            ? null
                            : () => setState(() {
                                  _mapCtrl.text = m;
                                  _clearFieldError('map');
                                }),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: AppSpacing.md),
              GestureDetector(
                onTap: _submitting ? null : _pickScheduledAt,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.inputFill,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: _serverErrors['scheduled_at'] != null
                          ? AppColors.error
                          : AppColors.inputBorder,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.event_available_rounded,
                        size: 18,
                        color: _scheduledAt != null
                            ? AppColors.primary
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Scheduled Time (optional)',
                              style: AppTextStyles.bodySmall
                                  .copyWith(fontSize: 10),
                            ),
                            Text(
                              _scheduledAt != null
                                  ? ScrimFormatters.formatDateTimeShort(
                                      _scheduledAt,
                                    )
                                  : 'Tap to pick date & time',
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: _scheduledAt != null
                                    ? AppColors.textPrimary
                                    : AppColors.textSecondary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_scheduledAt != null)
                        GestureDetector(
                          onTap: _submitting
                              ? null
                              : () => setState(() => _scheduledAt = null),
                          child: const Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (_serverErrors['scheduled_at'] != null) ...[
                const SizedBox(height: 4),
                Text(
                  _serverErrors['scheduled_at']!,
                  style:
                      AppTextStyles.bodySmall.copyWith(color: AppColors.error),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              Text(
                'Status',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.xs + 2),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _statuses.map((st) {
                  final selected = _status == st;
                  final c = ScrimColors.matchStatus(st);
                  return GestureDetector(
                    onTap: _submitting
                        ? null
                        : () => setState(() {
                              _status = st;
                              _clearFieldError('status');
                            }),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? c.withValues(alpha: 0.18)
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.full),
                        border: Border.all(
                          color: selected ? c : AppColors.cardBorder,
                          width: selected ? 1.4 : 1,
                        ),
                      ),
                      child: Text(
                        st.toUpperCase(),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: selected ? c : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              if (_serverErrors['status'] != null) ...[
                const SizedBox(height: 6),
                Text(
                  _serverErrors['status']!,
                  style:
                      AppTextStyles.bodySmall.copyWith(color: AppColors.error),
                ),
              ],
              if (_generalError != null) ...[
                const SizedBox(height: AppSpacing.md),
                ScrimErrorBanner(
                  message: _generalError!,
                  details: _serverErrors.entries
                      .where(
                        (e) =>
                            e.key != 'match_number' &&
                            e.key != 'name' &&
                            e.key != 'map' &&
                            e.key != 'status',
                      )
                      .map((e) => e.value)
                      .toList(),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _submitting ? null : _submit,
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
                    'Save Match',
                    style: AppTextStyles.labelLarge,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<ScrimActionResult?> showGenerateSessionsSheet(
  BuildContext context, {
  required OrgScrimSeriesEntity series,
  String? initialDate,
  VoidCallback? onEditSlots,
}) {
  return showModalBottomSheet<ScrimActionResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.cardBackground,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (_) => _GenerateSessionsSheet(
      series: series,
      initialDate: initialDate,
      onEditSlots: onEditSlots,
    ),
  );
}

class _GenerateSessionsSheet extends ConsumerStatefulWidget {
  const _GenerateSessionsSheet({
    required this.series,
    this.initialDate,
    this.onEditSlots,
  });

  final OrgScrimSeriesEntity series;
  final String? initialDate;
  final VoidCallback? onEditSlots;

  @override
  ConsumerState<_GenerateSessionsSheet> createState() =>
      _GenerateSessionsSheetState();
}

class _GenerateSessionsSheetState
    extends ConsumerState<_GenerateSessionsSheet> {
  final _formKey = GlobalKey<FormState>();
  final _daysCtrl = TextEditingController(text: '14');
  final _labelCtrl = TextEditingController();
  final _capCtrl = TextEditingController();

  /// 0 = Generate Range, 1 = From Template, 2 = Custom Slot
  int _mode = 0;
  late String _sessionDate;
  int? _templateId;
  String _startTime = '20:00';
  String _endTime = '22:00';
  bool _submitting = false;
  String? _error;
  Map<String, String> _serverErrors = const {};

  static const _presets = [7, 14, 30];

  @override
  void initState() {
    super.initState();
    _sessionDate =
        widget.initialDate ?? ScrimFormatters.formatIsoDate(DateTime.now());
    final firstActive =
        widget.series.slots.where((s) => s.isActive && s.id != null).firstOrNull;
    _templateId = firstActive?.id ??
        widget.series.slots.where((s) => s.id != null).firstOrNull?.id;
  }

  @override
  void dispose() {
    _daysCtrl.dispose();
    _labelCtrl.dispose();
    _capCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final initial = DateTime.tryParse(_sessionDate) ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now.subtract(const Duration(days: 30)),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _sessionDate = ScrimFormatters.formatIsoDate(picked);
      _serverErrors = const {};
    });
  }

  Future<void> _pickTime({required bool isStart}) async {
    final parts = (isStart ? _startTime : _endTime).split(':');
    final initial = TimeOfDay(
      hour: (int.tryParse(parts[0]) ?? 20).clamp(0, 23),
      minute: (parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0).clamp(0, 59),
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null || !mounted) return;
    final fmt =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    setState(() {
      if (isStart) {
        _startTime = fmt;
      } else {
        _endTime = fmt;
      }
      _serverErrors = const {};
    });
  }

  Future<void> _submit() async {
    setState(() {
      _error = null;
      _serverErrors = const {};
    });
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final notifier = ref.read(organizerScrimControllerProvider.notifier);
    ScrimActionResult res;

    if (_mode == 0) {
      final days = int.tryParse(_daysCtrl.text.trim()) ?? 14;
      setState(() => _submitting = true);
      res = await notifier.generateSessions(widget.series.id, days: days);
    } else if (_mode == 1) {
      if (_templateId == null) {
        setState(() => _error = 'Select a slot template first.');
        return;
      }
      setState(() => _submitting = true);
      res = await notifier.storeSessionFromTemplate(
        widget.series.id,
        sessionDate: _sessionDate,
        slotTemplateId: _templateId!,
      );
    } else {
      if (_startTime == _endTime) {
        setState(() => _error = 'Start time and end time cannot be the same.');
        return;
      }
      setState(() => _submitting = true);
      res = await notifier.storeCustomSession(
        widget.series.id,
        sessionDate: _sessionDate,
        label: _labelCtrl.text,
        startTime: _startTime,
        endTime: _endTime,
        capacity: int.tryParse(_capCtrl.text.trim()),
      );
    }

    if (!mounted) return;
    if (res.ok) {
      Navigator.of(context).pop(res);
    } else {
      setState(() {
        _submitting = false;
        _error = res.message;
        _serverErrors = res.fieldErrors;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;
    final bottomPad =
        (bottomInset > bottomSafe ? bottomInset : bottomSafe) + AppSpacing.lg;
    final selectedDays = int.tryParse(_daysCtrl.text.trim());
    final activeSlots = widget.series.slots.where((s) => s.isActive).length;
    final templates =
        widget.series.slots.where((s) => s.id != null).toList();

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        bottomPad,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ScrimSheetHandle(),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: const Icon(
                      Icons.add_box_rounded,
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
                          'Add Slot',
                          style: AppTextStyles.titleMedium,
                        ),
                        Text(
                          'Bulk generate, add from template, or create a custom slot',
                          style: AppTextStyles.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed:
                        _submitting ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              // ── Mode Switcher ──
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Row(
                  children: [
                    for (final tab in const [
                      (0, 'Generate'),
                      (1, 'Template'),
                      (2, 'Custom'),
                    ])
                      Expanded(
                        child: GestureDetector(
                          onTap: _submitting
                              ? null
                              : () => setState(() {
                                    _mode = tab.$1;
                                    _error = null;
                                    _serverErrors = const {};
                                  }),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: _mode == tab.$1
                                  ? AppColors.primary.withValues(alpha: 0.18)
                                  : Colors.transparent,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.sm),
                              border: _mode == tab.$1
                                  ? Border.all(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.55),
                                    )
                                  : null,
                            ),
                            child: Text(
                              tab.$2,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: _mode == tab.$1
                                    ? AppColors.primary
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              if (_mode == 0) ...[
                Text(
                  'Generates upcoming slots for $activeSlots active template(s) on ${ScrimFormatters.formatDaysSummary(widget.series.daysOfWeek)}.',
                  style: AppTextStyles.bodySmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: _presets.map((d) {
                    final isSelected = selectedDays == d;
                    return Expanded(
                      child: Padding(
                        padding:
                            EdgeInsets.only(right: d == _presets.last ? 0 : 8),
                        child: GestureDetector(
                          onTap: _submitting
                              ? null
                              : () => setState(() {
                                    _daysCtrl.text = '$d';
                                    _serverErrors = const {};
                                  }),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primary.withValues(alpha: 0.18)
                                  : AppColors.surface,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.md),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.cardBorder,
                              ),
                            ),
                            child: Text(
                              '$d Days',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _daysCtrl,
                  enabled: !_submitting,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: AppTextStyles.titleMedium,
                  decoration: InputDecoration(
                    labelText: 'Number of Days *',
                    helperText: 'Existing slots are skipped automatically.',
                    errorText: _serverErrors['days'],
                  ),
                  validator: (v) {
                    if (_mode != 0) return null;
                    final n = int.tryParse(v?.trim() ?? '');
                    if (n == null || n < 1 || n > 60) {
                      return 'Enter between 1 and 60 days.';
                    }
                    return null;
                  },
                ),
              ] else ...[
                // Shared date picker for Template & Custom modes
                _SlotPickerBox(
                  label: 'Slot Date *',
                  value: ScrimFormatters.formatShortDate(_sessionDate),
                  icon: Icons.event_rounded,
                  onTap: _submitting ? null : _pickDate,
                ),
                const SizedBox(height: AppSpacing.md),
                if (_mode == 1) ...[
                  if (templates.isEmpty)
                    const ScrimErrorBanner(
                      message:
                          'No saved slot templates found. Use Custom tab or Edit Series to add templates.',
                    )
                  else
                    DropdownButtonFormField<int>(
                      initialValue: _templateId,
                      dropdownColor: AppColors.cardBackground,
                      decoration: InputDecoration(
                        labelText: 'Slot Template *',
                        errorText: _serverErrors['slot_template_id'],
                      ),
                      items: templates
                          .map(
                            (t) => DropdownMenuItem(
                              value: t.id,
                              child: Text(
                                '${t.label} • ${ScrimFormatters.formatTimeRange(t.startTime, t.endTime)}',
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: _submitting
                          ? null
                          : (v) => setState(() => _templateId = v),
                    ),
                ] else ...[
                  TextFormField(
                    controller: _labelCtrl,
                    enabled: !_submitting,
                    maxLength: 80,
                    style: AppTextStyles.titleMedium,
                    decoration: InputDecoration(
                      labelText: 'Slot Label (optional)',
                      hintText: 'e.g. Late Night Special',
                      counterText: '',
                      errorText: _serverErrors['label'],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm + 2),
                  Row(
                    children: [
                      Expanded(
                        child: _SlotPickerBox(
                          label: 'Start Time *',
                          value: ScrimFormatters.formatTime12h(_startTime),
                          icon: Icons.access_time_rounded,
                          onTap:
                              _submitting ? null : () => _pickTime(isStart: true),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _SlotPickerBox(
                          label: 'End Time *',
                          value: ScrimFormatters.formatTime12h(_endTime),
                          icon: Icons.access_time_filled_rounded,
                          onTap: _submitting
                              ? null
                              : () => _pickTime(isStart: false),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm + 2),
                  TextFormField(
                    controller: _capCtrl,
                    enabled: !_submitting,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: AppTextStyles.titleMedium,
                    decoration: InputDecoration(
                      labelText: 'Capacity Override (optional)',
                      hintText: 'Default: ${widget.series.maxTeamsPerSlot}',
                      errorText: _serverErrors['capacity'],
                    ),
                    validator: (v) {
                      if (_mode != 2) return null;
                      final raw = (v ?? '').trim();
                      if (raw.isEmpty) return null;
                      final n = int.tryParse(raw);
                      if (n == null || n < 2 || n > 128) return '2–128 teams';
                      return null;
                    },
                  ),
                ],
              ],

              if (widget.onEditSlots != null && _mode == 0) ...[
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Need a recurring time template?',
                        style: AppTextStyles.bodySmall,
                      ),
                    ),
                    TextButton(
                      onPressed: _submitting
                          ? null
                          : () {
                              Navigator.of(context).pop();
                              widget.onEditSlots!();
                            },
                      child: Text(
                        'Edit Templates',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.md),
                ScrimErrorBanner(
                  message: _error!,
                  details: _serverErrors.values.toList(),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _submitting ? null : _submit,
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
                      : const Icon(Icons.add_rounded, size: 18),
                  label: Text(
                    _mode == 0
                        ? 'Generate Slots'
                        : (_mode == 1 ? 'Add Slot' : 'Create Custom Slot'),
                    style: AppTextStyles.labelLarge,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<ScrimActionResult?> showEditScrimSlotSheet(
  BuildContext context, {
  required int seriesId,
  required OrgScrimSeriesEntity? series,
  required OrgScrimSessionEntity session,
}) {
  return showModalBottomSheet<ScrimActionResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.cardBackground,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (_) => _EditScrimSlotSheet(
      seriesId: seriesId,
      series: series,
      session: session,
    ),
  );
}

class _EditScrimSlotSheet extends ConsumerStatefulWidget {
  const _EditScrimSlotSheet({
    required this.seriesId,
    this.series,
    required this.session,
  });

  final int seriesId;
  final OrgScrimSeriesEntity? series;
  final OrgScrimSessionEntity session;

  @override
  ConsumerState<_EditScrimSlotSheet> createState() =>
      _EditScrimSlotSheetState();
}

class _EditScrimSlotSheetState extends ConsumerState<_EditScrimSlotSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _labelCtrl;
  late final TextEditingController _capCtrl;
  late String _sessionDate;
  late String _startTime;
  late String _endTime;
  String? _bookingOpensAt;
  String? _bookingClosesAt;
  bool _reopenBooking = false;
  bool _submitting = false;
  String? _error;
  Map<String, String> _serverErrors = const {};

  @override
  void initState() {
    super.initState();
    final (sTime, eTime) = widget.session.resolveTimes(widget.series);
    _labelCtrl = TextEditingController(text: widget.session.slotLabel ?? '');
    _capCtrl = TextEditingController(
      text: widget.session.capacityRaw?.toString() ?? '',
    );
    _sessionDate = widget.session.sessionDate ??
        ScrimFormatters.formatIsoDate(DateTime.now());
    _startTime = ScrimFormatters.normalizeHHMM(sTime ?? '20:00');
    _endTime = ScrimFormatters.normalizeHHMM(eTime ?? '22:00');
    _bookingOpensAt = widget.session.bookingOpensAt;
    _bookingClosesAt = widget.session.bookingClosesAt;
  }

  Future<void> _pickBookingDateTime({required bool isOpen}) async {
    final now = DateTime.now();
    final raw = isOpen ? _bookingOpensAt : _bookingClosesAt;
    final initial = raw != null
        ? (DateTime.tryParse(raw.replaceFirst(' ', 'T')) ?? now)
        : now;
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now.subtract(const Duration(days: 60)),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initial.hour, minute: initial.minute),
    );
    if (time == null || !mounted) return;
    final fmt = ScrimFormatters.formatDateTimeApi(
      DateTime(date.year, date.month, date.day, time.hour, time.minute),
    );
    setState(() {
      if (isOpen) {
        _bookingOpensAt = fmt;
      } else {
        _bookingClosesAt = fmt;
      }
      _error = null;
    });
  }

  @override
  void dispose() {
    _labelCtrl.dispose();
    _capCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final initial = DateTime.tryParse(_sessionDate) ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now.subtract(const Duration(days: 60)),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked == null || !mounted) return;
    setState(() => _sessionDate = ScrimFormatters.formatIsoDate(picked));
  }

  Future<void> _pickTime({required bool isStart}) async {
    final parts = (isStart ? _startTime : _endTime).split(':');
    final initial = TimeOfDay(
      hour: (int.tryParse(parts[0]) ?? 20).clamp(0, 23),
      minute: (parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0).clamp(0, 59),
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null || !mounted) return;
    final fmt =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    setState(() {
      if (isStart) {
        _startTime = fmt;
      } else {
        _endTime = fmt;
      }
    });
  }

  Future<void> _submit() async {
    setState(() {
      _error = null;
      _serverErrors = const {};
    });
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_startTime == _endTime) {
      setState(() => _error = 'Start time and end time cannot be the same.');
      return;
    }
    if (_bookingOpensAt != null && _bookingClosesAt != null) {
      final opens = DateTime.tryParse(_bookingOpensAt!.replaceFirst(' ', 'T'));
      final closes =
          DateTime.tryParse(_bookingClosesAt!.replaceFirst(' ', 'T'));
      if (opens != null && closes != null && !closes.isAfter(opens)) {
        setState(
          () => _error =
              'Booking close time must be after the booking open time.',
        );
        return;
      }
    }

    setState(() => _submitting = true);
    final res = await ref
        .read(organizerScrimControllerProvider.notifier)
        .updateSession(
          widget.seriesId,
          widget.session.id,
          sessionDate: _sessionDate,
          label: _labelCtrl.text,
          startTime: _startTime,
          endTime: _endTime,
          capacity: int.tryParse(_capCtrl.text.trim()),
          bookingOpensAt: _bookingOpensAt,
          bookingClosesAt: _bookingClosesAt,
          reopenBooking: _reopenBooking,
        );
    if (!mounted) return;
    if (res.ok) {
      Navigator.of(context).pop(res);
    } else {
      setState(() {
        _submitting = false;
        _error = res.message;
        _serverErrors = res.fieldErrors;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;
    final bottomPad =
        (bottomInset > bottomSafe ? bottomInset : bottomSafe) + AppSpacing.lg;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        bottomPad,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ScrimSheetHandle(),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: const Icon(
                      Icons.edit_calendar_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm + 2),
                  const Expanded(
                    child: Text('Edit Slot', style: AppTextStyles.titleMedium),
                  ),
                  IconButton(
                    onPressed:
                        _submitting ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _SlotPickerBox(
                label: 'Slot Date *',
                value: ScrimFormatters.formatShortDate(_sessionDate),
                icon: Icons.event_rounded,
                onTap: _submitting ? null : _pickDate,
              ),
              const SizedBox(height: AppSpacing.sm + 2),
              TextFormField(
                controller: _labelCtrl,
                enabled: !_submitting,
                maxLength: 80,
                style: AppTextStyles.titleMedium,
                decoration: InputDecoration(
                  labelText: 'Slot Label',
                  counterText: '',
                  errorText: _serverErrors['label'],
                ),
              ),
              const SizedBox(height: AppSpacing.sm + 2),
              Row(
                children: [
                  Expanded(
                    child: _SlotPickerBox(
                      label: 'Start Time *',
                      value: ScrimFormatters.formatTime12h(_startTime),
                      icon: Icons.access_time_rounded,
                      onTap:
                          _submitting ? null : () => _pickTime(isStart: true),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _SlotPickerBox(
                      label: 'End Time *',
                      value: ScrimFormatters.formatTime12h(_endTime),
                      icon: Icons.access_time_filled_rounded,
                      onTap:
                          _submitting ? null : () => _pickTime(isStart: false),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm + 2),
              TextFormField(
                controller: _capCtrl,
                enabled: !_submitting,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: AppTextStyles.titleMedium,
                decoration: InputDecoration(
                  labelText: 'Capacity Override (optional)',
                  hintText:
                      'Default: ${widget.series?.maxTeamsPerSlot ?? widget.session.capacity}',
                  errorText: _serverErrors['capacity'],
                ),
                validator: (v) {
                  final raw = (v ?? '').trim();
                  if (raw.isEmpty) return null;
                  final n = int.tryParse(raw);
                  if (n == null || n < 2 || n > 128) return '2–128 teams';
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.sm + 2),
              _SlotPickerBox(
                label: 'Booking Opens At (optional)',
                value: _bookingOpensAt != null
                    ? ScrimFormatters.formatDateTimeShort(_bookingOpensAt)
                    : 'Auto (from series)',
                icon: Icons.lock_open_rounded,
                onTap: _submitting
                    ? null
                    : () => _pickBookingDateTime(isOpen: true),
                onClear: _submitting || _bookingOpensAt == null
                    ? null
                    : () => setState(() => _bookingOpensAt = null),
              ),
              const SizedBox(height: AppSpacing.sm),
              _SlotPickerBox(
                label: 'Booking Closes At (optional)',
                value: _bookingClosesAt != null
                    ? ScrimFormatters.formatDateTimeShort(_bookingClosesAt)
                    : 'Auto (from series)',
                icon: Icons.timer_off_outlined,
                onTap: _submitting
                    ? null
                    : () => _pickBookingDateTime(isOpen: false),
                onClear: _submitting || _bookingClosesAt == null
                    ? null
                    : () => setState(() => _bookingClosesAt = null),
              ),
              if (widget.session.isLocked) ...[
                const SizedBox(height: AppSpacing.sm),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: SwitchListTile(
                    value: _reopenBooking,
                    onChanged: _submitting
                        ? null
                        : (v) => setState(() => _reopenBooking = v),
                    activeThumbColor: AppColors.success,
                    title: const Text(
                      'Reopen bookings',
                      style: AppTextStyles.titleMedium,
                    ),
                    subtitle: const Text(
                      'Unlock slot and allow teams to book again.',
                      style: AppTextStyles.bodySmall,
                    ),
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.md),
                ScrimErrorBanner(
                  message: _error!,
                  details: _serverErrors.values.toList(),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _submitting ? null : _submit,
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
                    'Save Slot',
                    style: AppTextStyles.labelLarge,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlotPickerBox extends StatelessWidget {
  const _SlotPickerBox({
    required this.label,
    required this.value,
    required this.icon,
    this.onTap,
    this.onClear,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback? onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.inputFill,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.inputBorder),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: AppColors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: AppTextStyles.bodySmall.copyWith(fontSize: 10),
                  ),
                  Text(
                    value,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (onClear != null)
              GestureDetector(
                onTap: onClear,
                child: const Icon(
                  Icons.close_rounded,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
