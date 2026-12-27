import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../player_squads/domain/entities/player_squad_entity.dart';
import '../../domain/player_scrim_entity.dart';
import '../controller/player_scrim_controller.dart';

class _PlayerRow {
  _PlayerRow({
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

Future<(bool ok, String message)?> showScrimBookingSheet(
  BuildContext context, {
  required WidgetRef ref,
  required ScrimSessionEntity session,
}) async {
  PlayerSquadsOverviewEntity overview;
  try {
    overview = await ref.read(playerSquadRepositoryProvider).getSquadsOverview();
  } catch (_) {
    return (false, 'Could not load your squads and presets.');
  }

  if (!context.mounted) return null;

  return showModalBottomSheet<(bool, String)>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.88,
      child: _ScrimBookingSheetBody(
        session: session,
        overview: overview,
      ),
    ),
  );
}

class _ScrimBookingSheetBody extends ConsumerStatefulWidget {
  const _ScrimBookingSheetBody({
    required this.session,
    required this.overview,
  });

  final ScrimSessionEntity session;
  final PlayerSquadsOverviewEntity overview;

  @override
  ConsumerState<_ScrimBookingSheetBody> createState() =>
      _ScrimBookingSheetBodyState();
}

class _ScrimBookingSheetBodyState
    extends ConsumerState<_ScrimBookingSheetBody> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _shortNameCtrl = TextEditingController();
  final _countryCtrl = TextEditingController();
  final List<_PlayerRow> _rows = [];

  /// 0 = Preset, 1 = New Squad, 2 = Existing Team
  late int _mode;
  String? _errorMessage;

  List<SquadRoleOptionEntity> get _roles =>
      widget.overview.playerRoles.isNotEmpty
          ? widget.overview.playerRoles
          : const [
              SquadRoleOptionEntity(value: 'igl', label: 'IGL'),
              SquadRoleOptionEntity(value: 'fragger', label: 'Fragger'),
              SquadRoleOptionEntity(value: 'support', label: 'Support'),
              SquadRoleOptionEntity(value: 'sniper', label: 'Sniper'),
              SquadRoleOptionEntity(value: 'scout', label: 'Scout'),
            ];

  int get _maxPlayers => widget.session.maxPlayersPerTeam > 0
      ? widget.session.maxPlayersPerTeam
      : 4;

  @override
  void initState() {
    super.initState();
    if (widget.overview.presets.isNotEmpty) {
      _mode = 0;
    } else if (widget.overview.teams.isNotEmpty) {
      _mode = 2;
    } else {
      _mode = 1;
    }

    final gp = _matchGameProfile();
    _rows.add(
      _PlayerRow(
        name: gp?.inGameName ?? '',
        gameUid: gp?.gameUid ?? '',
        role: gp?.preferredRole ?? _roles.first.value,
      ),
    );
  }

  SquadGameProfileEntity? _matchGameProfile() {
    final profiles = widget.overview.gameProfiles;
    if (profiles.isEmpty) return null;
    if (widget.session.gameId != null) {
      final byId = profiles
          .where((p) => p.gameId == widget.session.gameId)
          .firstOrNull;
      if (byId != null) return byId;
    }
    final gameName = (widget.session.gameName ?? '').trim().toLowerCase();
    if (gameName.isNotEmpty) {
      final byName = profiles
          .where((p) => p.gameName.trim().toLowerCase() == gameName)
          .firstOrNull;
      if (byName != null) return byName;
    }
    return profiles.first;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _shortNameCtrl.dispose();
    _countryCtrl.dispose();
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  Future<void> _submitPreset(SquadPresetEntity preset) async {
    setState(() => _errorMessage = null);
    final result = await ref
        .read(playerScrimControllerProvider.notifier)
        .bookPayload({
      'session_id': widget.session.id,
      'preset_id': preset.id,
    });
    if (!mounted) return;
    if (result.$1) {
      Navigator.of(context).pop(result);
    } else {
      setState(() => _errorMessage = result.$2);
    }
  }

  Future<void> _submitTeam(SquadTeamEntity team) async {
    setState(() => _errorMessage = null);
    final result = await ref
        .read(playerScrimControllerProvider.notifier)
        .bookPayload({
      'session_id': widget.session.id,
      'team_id': team.id,
    });
    if (!mounted) return;
    if (result.$1) {
      Navigator.of(context).pop(result);
    } else {
      setState(() => _errorMessage = result.$2);
    }
  }

  Future<void> _submitNewSquad() async {
    setState(() => _errorMessage = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final result = await ref
        .read(playerScrimControllerProvider.notifier)
        .bookPayload({
      'session_id': widget.session.id,
      'name': _nameCtrl.text.trim(),
      if (_shortNameCtrl.text.trim().isNotEmpty)
        'short_name': _shortNameCtrl.text.trim().toUpperCase(),
      if (_countryCtrl.text.trim().isNotEmpty)
        'country': _countryCtrl.text.trim().toUpperCase(),
      'players': _rows
          .map(
            (r) => {
              'name': r.nameCtrl.text.trim(),
              'game_uid': r.uidCtrl.text.trim(),
              'role': r.role,
            },
          )
          .toList(),
    });
    if (!mounted) return;
    if (result.$1) {
      Navigator.of(context).pop(result);
    } else {
      setState(() => _errorMessage = result.$2);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMutating = ref.watch(
      playerScrimControllerProvider.select((s) => s.isMutating),
    );
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;
    final bottomPad =
        (bottomInset > bottomSafe ? bottomInset : bottomSafe) + AppSpacing.lg;

    return SafeArea(
      top: false,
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
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Book ${widget.session.seriesName ?? 'Scrim'}',
                        style: AppTextStyles.headlineMedium.copyWith(
                          fontSize: 19,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        [
                          if (widget.session.sessionDate != null)
                            PlayerScrimFormatters.chipDate(
                              widget.session.sessionDate!,
                            ),
                          if (widget.session.slotLabel != null)
                            widget.session.slotLabel!,
                          if (PlayerScrimFormatters.timeRange(
                            widget.session.slotStartTime ??
                                widget.session.startsAt,
                            widget.session.slotEndTime ??
                                widget.session.endsAt,
                          ).isNotEmpty)
                            PlayerScrimFormatters.timeRange(
                              widget.session.slotStartTime ??
                                  widget.session.startsAt,
                              widget.session.slotEndTime ??
                                  widget.session.endsAt,
                            ),
                          'Max $_maxPlayers players',
                        ].join(' • '),
                        style: AppTextStyles.bodySmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: _ModeTab(
                    label: 'Preset (${widget.overview.presets.length})',
                    selected: _mode == 0,
                    onTap: () => setState(() => _mode = 0),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: _ModeTab(
                    label: 'New Squad',
                    selected: _mode == 1,
                    onTap: () => setState(() => _mode = 1),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: _ModeTab(
                    label: 'Team (${widget.overview.teams.length})',
                    selected: _mode == 2,
                    onTap: () => setState(() => _mode = 2),
                  ),
                ),
              ],
            ),
          ),
          const Divider(color: AppColors.divider, height: 12),
          if (_errorMessage != null)
            Container(
              margin: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              padding: const EdgeInsets.all(AppSpacing.sm + 4),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: AppColors.error.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: AppColors.error,
                    size: 18,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: switch (_mode) {
              0 => _buildPresetsList(isMutating, bottomPad),
              1 => _buildNewSquadForm(isMutating, bottomPad),
              _ => _buildTeamsList(isMutating, bottomPad),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPresetsList(bool isMutating, double bottomPad) {
    final presets = widget.overview.presets;
    if (presets.isEmpty) {
      return Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.xl,
          AppSpacing.xl,
          bottomPad,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.bookmark_border_rounded,
              size: 44,
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: AppSpacing.md),
            const Text(
              'No saved presets yet',
              style: AppTextStyles.titleMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            const Text(
              'Book directly using the New Squad tab, or save a preset under Squads.',
              style: AppTextStyles.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            ElevatedButton(
              onPressed: () => setState(() => _mode = 1),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
              ),
              child: const Text(
                'Enter New Squad',
                style: AppTextStyles.labelLarge,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        bottomPad,
      ),
      itemCount: presets.length,
      itemBuilder: (_, i) {
        final p = presets[i];
        final isEmptyPreset = p.playersCount <= 0;
        final isTooLarge = p.playersCount > _maxPlayers;
        final disabled = isMutating || isEmptyPreset || isTooLarge;
        final warnText = isEmptyPreset
            ? 'No players yet — edit preset in Squads first'
            : (isTooLarge
                ? 'Too many players (max $_maxPlayers allowed for this slot)'
                : null);

        return Container(
          margin: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: warnText != null
                  ? AppColors.warning.withValues(alpha: 0.45)
                  : (p.isDefault
                      ? AppColors.primary.withValues(alpha: 0.45)
                      : AppColors.cardBorder),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.shortName != null ? '${p.name} (${p.shortName})' : p.name,
                      style: AppTextStyles.titleMedium,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '${p.playersCount} player(s)${p.isDefault ? ' • Default' : ''}',
                      style: AppTextStyles.bodySmall,
                    ),
                    if (warnText != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        warnText,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.warning,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: disabled ? null : () => _submitPreset(p),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                ),
                child: const Text('Book', style: AppTextStyles.labelLarge),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTeamsList(bool isMutating, double bottomPad) {
    final teams = widget.overview.teams;
    if (teams.isEmpty) {
      return Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.xl,
          AppSpacing.xl,
          bottomPad,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.groups_outlined,
              size: 44,
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: AppSpacing.md),
            const Text(
              'No existing tournament teams',
              style: AppTextStyles.titleMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            const Text(
              'Use the New Squad or Preset tab to book this scrim directly.',
              style: AppTextStyles.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            ElevatedButton(
              onPressed: () => setState(() => _mode = 1),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
              ),
              child: const Text(
                'Enter New Squad',
                style: AppTextStyles.labelLarge,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        bottomPad,
      ),
      itemCount: teams.length,
      itemBuilder: (_, i) {
        final t = teams[i];
        return Container(
          margin: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.name, style: AppTextStyles.titleMedium),
                    Text(
                      '${t.memberCount} member(s)',
                      style: AppTextStyles.bodySmall,
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: isMutating ? null : () => _submitTeam(t),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                ),
                child: const Text('Book', style: AppTextStyles.labelLarge),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildNewSquadForm(bool isMutating, double bottomPad) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.xs,
          AppSpacing.md,
          bottomPad,
        ),
        children: [
          TextFormField(
            controller: _nameCtrl,
            maxLength: 40,
            enabled: !isMutating,
            style: AppTextStyles.titleMedium,
            decoration: const InputDecoration(
              labelText: 'Squad / Team Name *',
              hintText: 'e.g. Soul Esports',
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
                    labelText: 'Tag',
                    hintText: 'SOUL',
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
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Players (${_rows.length}/$_maxPlayers)',
                  style: AppTextStyles.titleMedium,
                ),
              ),
              if (_rows.length < _maxPlayers)
                TextButton.icon(
                  onPressed: isMutating
                      ? null
                      : () => setState(
                            () => _rows.add(
                              _PlayerRow(role: _roles.first.value),
                            ),
                          ),
                  icon: const Icon(
                    Icons.add_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  label: const Text('Add Player', style: AppTextStyles.link),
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
              margin: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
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
                      if (_rows.length > 1)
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
                  ),
                  TextFormField(
                    controller: row.nameCtrl,
                    maxLength: 20,
                    enabled: !isMutating,
                    style: AppTextStyles.titleMedium,
                    decoration: const InputDecoration(
                      labelText: 'In-Game Name (IGN) *',
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required.' : null,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  TextFormField(
                    controller: row.uidCtrl,
                    maxLength: 18,
                    keyboardType: TextInputType.number,
                    enabled: !isMutating,
                    style: AppTextStyles.titleMedium,
                    decoration: const InputDecoration(
                      labelText: 'Game UID *',
                      hintText: '2–18 numeric digits',
                    ),
                    validator: (v) {
                      final s = v?.trim() ?? '';
                      if (!RegExp(r'^\d{2,18}$').hasMatch(s)) {
                        return 'Enter 2–18 numeric digits.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  DropdownButtonFormField<String>(
                    initialValue: validRole,
                    dropdownColor: AppColors.cardBackground,
                    decoration: const InputDecoration(labelText: 'Role *'),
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
                            if (val != null) setState(() => row.role = val);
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
              onPressed: isMutating ? null : _submitNewSquad,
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
                  : const Text(
                      'Book Scrim Slot',
                      style: AppTextStyles.labelLarge,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  const _ModeTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.cardBackground,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.divider,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: selected ? AppColors.textPrimary : AppColors.textSecondary,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}
