import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../player_squads/domain/entities/player_squad_entity.dart';
import '../../../player_squads/presentation/widgets/registered_player_search_sheet.dart';
import '../../../player_squads/presentation/widgets/squad_participation_widgets.dart';
import '../../domain/player_scrim_entity.dart';
import '../controller/player_scrim_controller.dart';

class _PlayerRow {
  _PlayerRow({
    String name = '',
    String gameUid = '',
    this.role = 'fragger',
    this.userId,
    this.linkedLabel,
  })  : nameCtrl = TextEditingController(text: name),
        uidCtrl = TextEditingController(text: gameUid);

  final TextEditingController nameCtrl;
  final TextEditingController uidCtrl;
  String role;
  int? userId;
  String? linkedLabel;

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

  /// 0 = Preset, 1 = New Squad
  late int _mode;
  String? _errorMessage;
  bool _saveAsPreset = false;
  SquadPresetEntity? _reviewingPreset;
  bool _reviewingNewSquad = false;
  int? _selectedPresetIdForForm;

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

  void _disposeRowsLater(List<_PlayerRow> oldRows) {
    if (oldRows.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final r in oldRows) {
        r.dispose();
      }
    });
  }

  void _applyPresetToForm(SquadPresetEntity preset, {bool switchToForm = false}) {
    final oldRows = List<_PlayerRow>.from(_rows);
    final newRows = <_PlayerRow>[];

    _nameCtrl.text = preset.name;
    _shortNameCtrl.text = preset.shortName ?? '';
    _countryCtrl.text = preset.country ?? '';

    final slice = preset.players.take(_maxPlayers).toList();
    if (slice.isEmpty) {
      newRows.add(_PlayerRow(role: _roles.first.value));
    } else {
      for (final p in slice) {
        newRows.add(
          _PlayerRow(
            name: p.name,
            gameUid: p.gameUid,
            role: p.role.toLowerCase(),
            userId: p.userId,
            linkedLabel: p.username?.isNotEmpty == true
                ? '@${p.username}'
                : (p.userId != null ? 'Linked account' : null),
          ),
        );
      }
    }

    setState(() {
      _rows
        ..clear()
        ..addAll(newRows);
      _selectedPresetIdForForm = preset.id;
      _errorMessage = null;
      if (switchToForm) {
        _mode = 1;
        _reviewingPreset = null;
        _reviewingNewSquad = false;
      }
    });
    _disposeRowsLater(oldRows);

    if (mounted) {
      final trimmed = preset.players.length > _maxPlayers;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            trimmed
                ? 'Loaded "${preset.name}" (${slice.length}/$_maxPlayers players — trimmed to lobby limit). You can edit before booking.'
                : 'Loaded "${preset.name}" (${slice.length} player${slice.length == 1 ? '' : 's'}). Edit anything before booking.',
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textPrimary),
          ),
          backgroundColor: trimmed ? AppColors.warning : AppColors.success,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    }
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

  Future<void> _searchPlayerForRow(int rowIndex) async {
    final selected = await showRegisteredPlayerSearchSheet(
      context,
      gameId: widget.session.gameId,
      gameName: widget.session.gameName,
      excludeUserIds: {
        for (var i = 0; i < _rows.length; i++)
          if (i != rowIndex && _rows[i].userId != null) _rows[i].userId!,
      },
    );
    if (!mounted || selected == null) return;

    final row = _rows[rowIndex];
    final profile = selected.profileForGame(widget.session.gameId);
    final rawIgn = (profile?.inGameName?.trim().isNotEmpty == true)
        ? profile!.inGameName!.trim()
        : selected.name.trim();
    final cappedIgn = rawIgn.length > 20 ? rawIgn.substring(0, 20) : rawIgn;

    setState(() {
      row.userId = selected.id;
      row.linkedLabel = selected.username.isNotEmpty
          ? '@${selected.username}'
          : selected.name;
      if (cappedIgn.isNotEmpty) {
        row.nameCtrl.text = cappedIgn;
      }
      if (profile?.gameUid != null && profile!.gameUid!.trim().isNotEmpty) {
        row.uidCtrl.text = profile.gameUid!.trim();
      }
      if (profile?.preferredRole != null &&
          _roles.any((r) => r.value == profile!.preferredRole)) {
        row.role = profile!.preferredRole!;
      }
    });
  }

  String? _findDuplicateRosterError() {
    final seenUserIds = <int>{};
    final seenIgns = <String>{};
    final seenUids = <String>{};
    for (var i = 0; i < _rows.length; i++) {
      final linkedId = _rows[i].userId;
      if (linkedId != null && !seenUserIds.add(linkedId)) {
        return 'The same TournaX player is linked more than once (Player ${i + 1}).';
      }
      final ign = _rows[i].nameCtrl.text.trim().toLowerCase();
      if (!seenIgns.add(ign)) {
        return 'Duplicate IGN found for Player ${i + 1}. Each player must be unique.';
      }
      final uid = _rows[i].uidCtrl.text.trim();
      if (!seenUids.add(uid)) {
        return 'Duplicate Game UID "$uid" found for Player ${i + 1}.';
      }
    }
    return null;
  }

  void _reviewNewSquad() {
    setState(() => _errorMessage = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final dupError = _findDuplicateRosterError();
    if (dupError != null) {
      setState(() => _errorMessage = dupError);
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _reviewingNewSquad = true);
  }

  Future<void> _submitNewSquad() async {
    setState(() => _errorMessage = null);

    // Re-check duplicates (Form fields were validated before entering Review)
    final dupError = _findDuplicateRosterError();
    if (dupError != null) {
      setState(() => _errorMessage = dupError);
      return;
    }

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
              if (r.userId != null) 'user_id': r.userId,
              'name': r.nameCtrl.text.trim(),
              'game_uid': r.uidCtrl.text.trim(),
              'role': r.role,
            },
          )
          .toList(),
    });
    if (!mounted) return;
    if (result.$1) {
      if (_saveAsPreset) {
        try {
          await ref.read(playerSquadRemoteDatasourceProvider).createPreset({
            'name': _nameCtrl.text.trim(),
            if (_shortNameCtrl.text.trim().isNotEmpty)
              'short_name': _shortNameCtrl.text.trim().toUpperCase(),
            if (_countryCtrl.text.trim().isNotEmpty)
              'country': _countryCtrl.text.trim().toUpperCase(),
            if (widget.session.gameId != null && widget.session.gameId! > 0)
              'game_id': widget.session.gameId,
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
          });
        } catch (_) {
          // Non-blocking: booking already succeeded
        }
      }
      if (mounted) Navigator.of(context).pop(result);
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
                  child: SquadModeTab(
                    label: 'Preset (${widget.overview.presets.length})',
                    selected: _mode == 0,
                    onTap: () => setState(() {
                      _mode = 0;
                      _reviewingNewSquad = false;
                      _errorMessage = null;
                    }),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs + 2),
                Expanded(
                  child: SquadModeTab(
                    label: 'New Squad',
                    selected: _mode == 1,
                    onTap: () => setState(() {
                      _mode = 1;
                      _reviewingPreset = null;
                      _errorMessage = null;
                    }),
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
            child: _mode == 0
                ? (_reviewingPreset != null
                    ? _buildPresetReview(_reviewingPreset!, isMutating, bottomPad)
                    : _buildPresetsList(isMutating, bottomPad))
                : (_reviewingNewSquad
                    ? _buildNewSquadReview(isMutating, bottomPad)
                    : _buildNewSquadForm(isMutating, bottomPad)),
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
                ? 'Too many players (max $_maxPlayers allowed for this lobby)'
                : null);

        return InkWell(
          onTap: isMutating
              ? null
              : () => setState(() {
                    _errorMessage = null;
                    _reviewingPreset = p;
                  }),
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Container(
            margin: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
            padding: const EdgeInsets.all(12),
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.shortName != null
                                ? '${p.name} (${p.shortName})'
                                : p.name,
                            style: AppTextStyles.titleMedium,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            [
                              '${p.playersCount} player(s)',
                              if (p.gameName != null) p.gameName!,
                              if (p.country != null) p.country!,
                              if (p.isDefault) 'Default',
                            ].join(' • '),
                            style: AppTextStyles.bodySmall,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 36,
                      child: ElevatedButton(
                        onPressed: isMutating
                            ? null
                            : () => setState(() {
                                  _errorMessage = null;
                                  _reviewingPreset = p;
                                }),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: disabled
                              ? AppColors.surface
                              : AppColors.primary,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.full),
                          ),
                        ),
                        child: Text(
                          disabled ? 'Details' : 'Review',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: disabled
                                ? AppColors.textSecondary
                                : Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (p.players.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 5,
                    children: p.players
                        .map(
                          (pl) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppColors.cardBorder),
                            ),
                            child: Text(
                              '${pl.name} • ${pl.role.toUpperCase()}',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textPrimary,
                                fontSize: 10.5,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
                if (warnText != null) ...[
                  const SizedBox(height: 6),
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
        );
      },
    );
  }

  Widget _buildPresetReview(
    SquadPresetEntity preset,
    bool isMutating,
    double bottomPad,
  ) {
    final isEmptyPreset = preset.players.isEmpty;
    final isTooLarge = preset.players.length > _maxPlayers;
    final blocked = isEmptyPreset || isTooLarge;

    return _buildSquadReview(
      isMutating: isMutating,
      bottomPad: bottomPad,
      backLabel: 'Back to Presets',
      onBack: () => setState(() {
        _reviewingPreset = null;
        _errorMessage = null;
      }),
      detailsTitle: 'Preset Details',
      detailsIcon: Icons.bookmark_rounded,
      detailRows: [
        SquadReviewInfoRow(label: 'Team Name', value: preset.name),
        if (preset.shortName?.isNotEmpty == true)
          SquadReviewInfoRow(label: 'Short Tag', value: preset.shortName!),
        if (preset.country?.isNotEmpty == true)
          SquadReviewInfoRow(label: 'Country', value: preset.country!),
        if (preset.gameName?.isNotEmpty == true)
          SquadReviewInfoRow(label: 'Preset Game', value: preset.gameName!),
        if (preset.captainName?.isNotEmpty == true)
          SquadReviewInfoRow(label: 'Captain', value: preset.captainName!),
        if (preset.captainEmail?.isNotEmpty == true)
          SquadReviewInfoRow(label: 'Email', value: preset.captainEmail!),
        if (preset.captainPhone?.isNotEmpty == true)
          SquadReviewInfoRow(label: 'Phone', value: preset.captainPhone!),
      ],
      players: preset.players
          .map(
            (pl) => SquadReviewPlayerItem(
              name: pl.name,
              gameUid: pl.gameUid,
              role: pl.role,
              isLinked: pl.userId != null,
              linkedLabel: pl.username?.isNotEmpty == true
                  ? '@${pl.username}'
                  : null,
              country: pl.country,
            ),
          )
          .toList(),
      emptyPlayersMessage:
          'This preset has no players yet. Edit it under Squads first.',
      warningMessage: blocked
          ? (isEmptyPreset
              ? 'Add at least 1 player to this preset in Squads before booking.'
              : 'This preset has ${preset.players.length} players, exceeding the lobby limit of $_maxPlayers. Update it in Squads or tap Edit Squad.')
          : null,
      onEdit: () => _applyPresetToForm(preset, switchToForm: true),
      onConfirm: () => _submitPreset(preset),
    );
  }

  Widget _buildNewSquadReview(bool isMutating, double bottomPad) {
    final teamName = _nameCtrl.text.trim();
    final shortTag = _shortNameCtrl.text.trim().toUpperCase();
    final country = _countryCtrl.text.trim().toUpperCase();

    return _buildSquadReview(
      isMutating: isMutating,
      bottomPad: bottomPad,
      backLabel: 'Back to Edit',
      onBack: () => setState(() {
        _reviewingNewSquad = false;
        _errorMessage = null;
      }),
      detailsTitle: 'Squad Details',
      detailsIcon: Icons.groups_rounded,
      detailRows: [
        SquadReviewInfoRow(label: 'Team Name', value: teamName),
        if (shortTag.isNotEmpty)
          SquadReviewInfoRow(label: 'Short Tag', value: shortTag),
        if (country.isNotEmpty)
          SquadReviewInfoRow(label: 'Country', value: country),
        if (_saveAsPreset)
          const SquadReviewInfoRow(
            label: 'Save Preset',
            value: 'Yes — save after booking',
          ),
      ],
      players: _rows
          .map(
            (r) => SquadReviewPlayerItem(
              name: r.nameCtrl.text.trim(),
              gameUid: r.uidCtrl.text.trim(),
              role: r.role,
              isLinked: r.userId != null,
              linkedLabel: r.linkedLabel,
            ),
          )
          .toList(),
      emptyPlayersMessage:
          'No players added yet. Tap Edit Squad to add players.',
      warningMessage: null,
      onEdit: () => setState(() {
        _reviewingNewSquad = false;
        _errorMessage = null;
      }),
      onConfirm: _submitNewSquad,
    );
  }

  Widget _buildSquadReview({
    required bool isMutating,
    required double bottomPad,
    required String backLabel,
    required VoidCallback onBack,
    required String detailsTitle,
    required IconData detailsIcon,
    required List<Widget> detailRows,
    required List<SquadReviewPlayerItem> players,
    required String emptyPlayersMessage,
    required String? warningMessage,
    required VoidCallback onEdit,
    required VoidCallback onConfirm,
  }) {
    final blocked = warningMessage != null;
    final timeRange = PlayerScrimFormatters.timeRange(
      widget.session.slotStartTime ?? widget.session.startsAt,
      widget.session.slotEndTime ?? widget.session.endsAt,
    );

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        bottomPad,
      ),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: isMutating ? null : onBack,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              visualDensity: VisualDensity.compact,
            ),
            icon: const Icon(
              Icons.arrow_back_rounded,
              size: 16,
              color: AppColors.primary,
            ),
            label: Text(backLabel, style: AppTextStyles.link),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),

        // Lobby Summary Card
        SquadReviewCard(
          title: 'Lobby Details',
          icon: Icons.schedule_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SquadReviewInfoRow(
                label: 'Series',
                value: widget.session.seriesName ?? 'Scrim',
              ),
              if (widget.session.gameName != null)
                SquadReviewInfoRow(
                  label: 'Game',
                  value: widget.session.gameName!,
                ),
              if (widget.session.sessionDate != null)
                SquadReviewInfoRow(
                  label: 'Date',
                  value: PlayerScrimFormatters.chipDate(
                    widget.session.sessionDate!,
                  ),
                ),
              if (widget.session.slotLabel != null || timeRange.isNotEmpty)
                SquadReviewInfoRow(
                  label: 'Lobby',
                  value: [
                    if (widget.session.slotLabel != null)
                      widget.session.slotLabel!,
                    if (timeRange.isNotEmpty) timeRange,
                  ].join(' • '),
                ),
              SquadReviewInfoRow(
                label: 'Roster Limit',
                value: 'Max $_maxPlayers players/team',
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm + 2),

        // Preset / Squad Details Card
        SquadReviewCard(
          title: detailsTitle,
          icon: detailsIcon,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: detailRows,
          ),
        ),
        const SizedBox(height: AppSpacing.sm + 2),

        // Roster Players Card
        SquadReviewPlayersCard(
          title: 'Players to Book (${players.length}/$_maxPlayers)',
          players: players,
          emptyMessage: emptyPlayersMessage,
        ),

        if (blocked) ...[
          const SizedBox(height: AppSpacing.sm + 2),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.sm),
              border: Border.all(
                color: AppColors.warning.withValues(alpha: 0.4),
              ),
            ),
            child: Text(
              warningMessage,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.warning,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],

        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: isMutating ? null : onEdit,
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.primary),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                  ),
                  icon: const Icon(
                    Icons.edit_outlined,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  label: const Text(
                    'Edit Squad',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              flex: 2,
              child: SizedBox(
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: (isMutating || blocked) ? null : onConfirm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    disabledBackgroundColor: AppColors.surface,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                  ),
                  icon: isMutating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(
                          Icons.check_circle_outline_rounded,
                          size: 18,
                          color: Colors.white,
                        ),
                  label: Text(
                    isMutating ? 'Booking...' : 'Confirm & Book',
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.labelLarge,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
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
          if (widget.overview.presets.isNotEmpty) ...[
            DropdownButtonFormField<int>(
              key: ValueKey('scrim-preset-${_selectedPresetIdForForm ?? 'none'}'),
              initialValue: _selectedPresetIdForForm,
              dropdownColor: AppColors.cardBackground,
              decoration: const InputDecoration(
                labelText: 'Autofill from Saved Preset (optional)',
                hintText: 'Choose a preset to load & edit',
                prefixIcon: Icon(
                  Icons.bookmark_outline_rounded,
                  color: AppColors.textSecondary,
                ),
              ),
              items: widget.overview.presets
                  .map(
                    (p) => DropdownMenuItem(
                      value: p.id,
                      child: Text(
                        p.shortName != null
                            ? '${p.name} [${p.shortName}] • ${p.playersCount}p'
                            : '${p.name} • ${p.playersCount}p',
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: isMutating
                  ? null
                  : (id) {
                      final match = widget.overview.presets
                          .where((p) => p.id == id)
                          .firstOrNull;
                      if (match != null) _applyPresetToForm(match);
                    },
            ),
            const SizedBox(height: AppSpacing.sm + 2),
          ],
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
              key: ObjectKey(row),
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
                      const SizedBox(width: 8),
                      if (row.userId != null)
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.success.withValues(alpha: 0.14),
                              borderRadius:
                                  BorderRadius.circular(AppRadius.full),
                              border: Border.all(
                                color: AppColors.success.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.verified_rounded,
                                  size: 12,
                                  color: AppColors.success,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    row.linkedLabel ?? 'Linked',
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.success,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                GestureDetector(
                                  onTap: isMutating
                                      ? null
                                      : () => setState(() {
                                            row.userId = null;
                                            row.linkedLabel = null;
                                          }),
                                  child: const Icon(
                                    Icons.close_rounded,
                                    size: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        InkWell(
                          onTap: isMutating
                              ? null
                              : () => _searchPlayerForRow(i),
                          borderRadius: BorderRadius.circular(AppRadius.full),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.12),
                              borderRadius:
                                  BorderRadius.circular(AppRadius.full),
                              border: Border.all(
                                color: AppColors.primary.withValues(alpha: 0.4),
                              ),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.person_search_rounded,
                                  size: 13,
                                  color: AppColors.primary,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Search Player',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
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
                    key: ValueKey('scrim-role-${row.hashCode}-$validRole'),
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
          CheckboxListTile(
            value: _saveAsPreset,
            onChanged: isMutating
                ? null
                : (v) => setState(() => _saveAsPreset = v ?? false),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: AppColors.primary,
            dense: true,
            title: Text(
              'Save this roster as a Squad Preset',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: isMutating ? null : _reviewNewSquad,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
              ),
              child: const Text(
                'Review Booking',
                style: AppTextStyles.labelLarge,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
