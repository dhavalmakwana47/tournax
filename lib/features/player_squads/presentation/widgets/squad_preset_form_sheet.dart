import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/player_squad_entity.dart';
import '../controller/player_squad_controller.dart';
import 'registered_player_search_sheet.dart';

class _PresetPlayerRow {
  _PresetPlayerRow({
    this.userId,
    this.linkedUsername,
    String name = '',
    String gameUid = '',
    this.role = 'fragger',
  })  : nameCtrl = TextEditingController(text: name),
        uidCtrl = TextEditingController(text: gameUid);

  int? userId;
  String? linkedUsername;
  final TextEditingController nameCtrl;
  final TextEditingController uidCtrl;
  String role;

  void dispose() {
    nameCtrl.dispose();
    uidCtrl.dispose();
  }
}

Future<void> showSquadPresetFormSheet(
  BuildContext context, {
  required List<SquadGameOptionEntity> games,
  required List<SquadRoleOptionEntity> roles,
  SquadPresetEntity? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.92,
      child: _SquadPresetFormBody(
        games: games,
        roles: roles,
        existing: existing,
      ),
    ),
  );
}

class _SquadPresetFormBody extends ConsumerStatefulWidget {
  const _SquadPresetFormBody({
    required this.games,
    required this.roles,
    this.existing,
  });

  final List<SquadGameOptionEntity> games;
  final List<SquadRoleOptionEntity> roles;
  final SquadPresetEntity? existing;

  @override
  ConsumerState<_SquadPresetFormBody> createState() =>
      _SquadPresetFormBodyState();
}

class _SquadPresetFormBodyState extends ConsumerState<_SquadPresetFormBody> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _shortNameCtrl;
  late final TextEditingController _countryCtrl;
  late final TextEditingController _captainNameCtrl;
  late final TextEditingController _captainEmailCtrl;
  late final TextEditingController _captainPhoneCtrl;
  final List<_PresetPlayerRow> _rows = [];
  int? _gameId;
  bool _isDefault = false;

  List<SquadRoleOptionEntity> get _roles => widget.roles.isNotEmpty
      ? widget.roles
      : const [
          SquadRoleOptionEntity(value: 'igl', label: 'IGL'),
          SquadRoleOptionEntity(value: 'fragger', label: 'Fragger'),
          SquadRoleOptionEntity(value: 'support', label: 'Support'),
          SquadRoleOptionEntity(value: 'sniper', label: 'Sniper'),
          SquadRoleOptionEntity(value: 'scout', label: 'Scout'),
        ];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _shortNameCtrl = TextEditingController(text: e?.shortName ?? '');
    _countryCtrl = TextEditingController(text: e?.country ?? '');
    _captainNameCtrl = TextEditingController(text: e?.captainName ?? '');
    _captainEmailCtrl = TextEditingController(text: e?.captainEmail ?? '');
    _captainPhoneCtrl = TextEditingController(text: e?.captainPhone ?? '');
    _gameId = e?.gameId ?? (widget.games.isNotEmpty ? widget.games.first.id : null);
    _isDefault = e?.isDefault ?? false;

    if (e != null && e.players.isNotEmpty) {
      for (final p in e.players) {
        _rows.add(
          _PresetPlayerRow(
            userId: p.userId,
            linkedUsername: p.username,
            name: p.name,
            gameUid: p.gameUid,
            role: p.role,
          ),
        );
      }
    } else {
      _rows.add(_PresetPlayerRow(role: _roles.first.value));
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _shortNameCtrl.dispose();
    _countryCtrl.dispose();
    _captainNameCtrl.dispose();
    _captainEmailCtrl.dispose();
    _captainPhoneCtrl.dispose();
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  Future<void> _pickRegisteredPlayer(int rowIndex) async {
    final row = _rows[rowIndex];
    final selectedGameName = widget.games
        .where((g) => g.id == _gameId)
        .firstOrNull
        ?.name;
    final picked = await showRegisteredPlayerSearchSheet(
      context,
      gameId: _gameId,
      gameName: selectedGameName,
      excludeUserIds: {
        for (var i = 0; i < _rows.length; i++)
          if (i != rowIndex && _rows[i].userId != null) _rows[i].userId!,
      },
    );
    if (picked == null || !mounted) return;
    final profile = picked.profileForGame(_gameId);
    final rawIgn = (profile?.inGameName?.trim().isNotEmpty == true)
        ? profile!.inGameName!.trim()
        : picked.name.trim();
    final cappedIgn = rawIgn.length > 20 ? rawIgn.substring(0, 20) : rawIgn;
    setState(() {
      row.userId = picked.id;
      row.linkedUsername = picked.username;
      if (cappedIgn.isNotEmpty) {
        row.nameCtrl.text = cappedIgn;
      }
      if (profile?.gameUid != null && profile!.gameUid!.trim().isNotEmpty) {
        row.uidCtrl.text = profile.gameUid!.trim();
      }
      final preferredRole = profile?.preferredRole?.toLowerCase();
      if (preferredRole != null &&
          _roles.any((r) => r.value == preferredRole)) {
        row.role = preferredRole;
      }
    });
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final payload = <String, dynamic>{
      'name': _nameCtrl.text.trim(),
      if (_shortNameCtrl.text.trim().isNotEmpty)
        'short_name': _shortNameCtrl.text.trim().toUpperCase(),
      if (_countryCtrl.text.trim().isNotEmpty)
        'country': _countryCtrl.text.trim().toUpperCase(),
      if (_captainNameCtrl.text.trim().isNotEmpty)
        'captain_name': _captainNameCtrl.text.trim(),
      if (_captainEmailCtrl.text.trim().isNotEmpty)
        'captain_email': _captainEmailCtrl.text.trim(),
      if (_captainPhoneCtrl.text.trim().isNotEmpty)
        'captain_phone': _captainPhoneCtrl.text.trim(),
      if (_gameId != null) 'game_id': _gameId,
      'is_default': _isDefault,
      'players': _rows
          .map(
            (r) => {
              if (r.userId != null) 'user_id': r.userId,
              'name': r.nameCtrl.text.trim(),
              'game_uid': r.uidCtrl.text.trim(),
              'role': r.role,
            },
          )
          .toList(),
    };

    final error = await ref
        .read(playerSquadControllerProvider.notifier)
        .savePreset(presetId: widget.existing?.id, payload: payload);

    if (!mounted) return;

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error,
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textPrimary),
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMutating = ref.watch(
      playerSquadControllerProvider.select((s) => s.isMutating),
    );

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.sm,
            ),
            child: Row(
              children: [
                Text(
                  widget.existing != null
                      ? 'Edit Squad Preset'
                      : 'New Squad Preset',
                  style: AppTextStyles.headlineMedium.copyWith(fontSize: 20),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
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
                  MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
                ),
                children: [
                  TextFormField(
                    controller: _nameCtrl,
                    maxLength: 40,
                    enabled: !isMutating,
                    style: AppTextStyles.titleMedium,
                    decoration: const InputDecoration(
                      labelText: 'Squad Name *',
                      hintText: 'e.g. Team Alpha',
                    ),
                    validator: (v) => (v == null || v.trim().length < 2)
                        ? 'Enter squad name (min 2 chars).'
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _shortNameCtrl,
                          maxLength: 6,
                          enabled: !isMutating,
                          style: AppTextStyles.titleMedium,
                          decoration: const InputDecoration(
                            labelText: 'Short Tag',
                            hintText: 'ALPH',
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: TextFormField(
                          controller: _countryCtrl,
                          maxLength: 3,
                          enabled: !isMutating,
                          style: AppTextStyles.titleMedium,
                          decoration: const InputDecoration(
                            labelText: 'Country',
                            hintText: 'IND',
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (widget.games.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    DropdownButtonFormField<int>(
                      key: ValueKey('preset-game-${_gameId ?? 'none'}'),
                      initialValue: widget.games.any((g) => g.id == _gameId)
                          ? _gameId
                          : widget.games.first.id,
                      dropdownColor: AppColors.cardBackground,
                      decoration: const InputDecoration(labelText: 'Game'),
                      items: widget.games
                          .map(
                            (g) => DropdownMenuItem(
                              value: g.id,
                              child: Text(
                                g.name,
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: isMutating
                          ? null
                          : (val) => setState(() => _gameId = val),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  TextFormField(
                    controller: _captainNameCtrl,
                    maxLength: 20,
                    enabled: !isMutating,
                    style: AppTextStyles.titleMedium,
                    decoration: const InputDecoration(
                      labelText: 'Captain Name (optional)',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextFormField(
                    controller: _captainEmailCtrl,
                    maxLength: 100,
                    keyboardType: TextInputType.emailAddress,
                    enabled: !isMutating,
                    style: AppTextStyles.titleMedium,
                    decoration: const InputDecoration(
                      labelText: 'Captain Email (optional)',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextFormField(
                    controller: _captainPhoneCtrl,
                    maxLength: 20,
                    keyboardType: TextInputType.number,
                    enabled: !isMutating,
                    style: AppTextStyles.titleMedium,
                    decoration: const InputDecoration(
                      labelText: 'Captain Phone (optional)',
                    ),
                  ),
                  SwitchListTile(
                    value: _isDefault,
                    onChanged: isMutating
                        ? null
                        : (v) => setState(() => _isDefault = v),
                    activeColor: AppColors.primary,
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Set as default squad',
                      style: AppTextStyles.titleMedium,
                    ),
                    subtitle: const Text(
                      'Auto-fills tournament registration forms.',
                      style: AppTextStyles.bodySmall,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Players (${_rows.length}/8)',
                          style: AppTextStyles.titleMedium,
                        ),
                      ),
                      if (_rows.length < 8)
                        TextButton.icon(
                          onPressed: isMutating
                              ? null
                              : () => setState(
                                    () => _rows.add(
                                      _PresetPlayerRow(
                                        role: _roles.first.value,
                                      ),
                                    ),
                                  ),
                          icon: const Icon(
                            Icons.add_rounded,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          label: const Text(
                            'Add Player',
                            style: AppTextStyles.link,
                          ),
                        ),
                    ],
                  ),
                  ...List.generate(_rows.length, (i) {
                    final row = _rows[i];
                    final validRole = _roles.any((r) => r.value == row.role)
                        ? row.role
                        : _roles.first.value;
                    row.role = validRole;

                    return Container(
                      key: ObjectKey(row),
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
                              Text(
                                'Player ${i + 1}',
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const Spacer(),
                              TextButton.icon(
                                onPressed: isMutating
                                    ? null
                                    : () => _pickRegisteredPlayer(i),
                                style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                icon: const Icon(
                                  Icons.person_search_rounded,
                                  size: 16,
                                  color: AppColors.accent,
                                ),
                                label: Text(
                                  row.linkedUsername != null
                                      ? '@${row.linkedUsername}'
                                      : (row.userId != null
                                          ? 'Linked #${row.userId}'
                                          : 'Link User'),
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.accent,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (_rows.length > 1) ...[
                                const SizedBox(width: 8),
                                IconButton(
                                  onPressed: isMutating
                                      ? null
                                      : () => setState(() {
                                            final removed = _rows.removeAt(i);
                                            removed.dispose();
                                          }),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: AppColors.error,
                                    size: 18,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          TextFormField(
                            controller: row.nameCtrl,
                            maxLength: 20,
                            enabled: !isMutating,
                            style: AppTextStyles.titleMedium,
                            decoration: const InputDecoration(
                              labelText: 'In-Game Name (IGN) *',
                            ),
                            validator: (v) =>
                                (v == null || v.trim().isEmpty)
                                    ? 'Required.'
                                    : null,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          TextFormField(
                            controller: row.uidCtrl,
                            maxLength: 18,
                            keyboardType: TextInputType.number,
                            enabled: !isMutating,
                            style: AppTextStyles.titleMedium,
                            decoration: const InputDecoration(
                              labelText: 'Game UID *',
                              hintText: '2–18 digits',
                            ),
                            validator: (v) {
                              final s = v?.trim() ?? '';
                              if (!RegExp(r'^\d{2,18}$').hasMatch(s)) {
                                return 'Enter 2–18 numeric digits.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          DropdownButtonFormField<String>(
                            key: ValueKey(
                              'preset-role-${row.hashCode}-$validRole',
                            ),
                            initialValue: validRole,
                            dropdownColor: AppColors.cardBackground,
                            decoration:
                                const InputDecoration(labelText: 'Role *'),
                            items: _roles
                                .map(
                                  (r) => DropdownMenuItem(
                                    value: r.value,
                                    child: Text(
                                      r.label,
                                      style: AppTextStyles.bodyMedium.copyWith(
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: isMutating
                                ? null
                                : (val) {
                                    if (val != null) {
                                      setState(() => row.role = val);
                                    }
                                  },
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: isMutating ? null : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.full),
                        ),
                      ),
                      child: isMutating
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: AppColors.textPrimary,
                              ),
                            )
                          : Text(
                              widget.existing != null
                                  ? 'Update Preset'
                                  : 'Save Preset',
                              style: AppTextStyles.labelLarge,
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
