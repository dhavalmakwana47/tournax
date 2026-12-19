import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../profile/presentation/controller/profile_controller.dart';
import '../../domain/entities/participation_request_entity.dart';
import '../controller/participation_request_controller.dart';

class _RosterFieldRow {
  _RosterFieldRow({
    String name = '',
    String gameUid = '',
    this.role = 'fragger',
    this.userId,
  })  : nameController = TextEditingController(text: name),
        uidController = TextEditingController(text: gameUid);

  final TextEditingController nameController;
  final TextEditingController uidController;
  String role;
  int? userId;

  void dispose() {
    nameController.dispose();
    uidController.dispose();
  }
}

class TournamentApplyPage extends ConsumerStatefulWidget {
  const TournamentApplyPage({
    super.key,
    required this.tournamentId,
    this.tournamentName,
  });

  final int tournamentId;
  final String? tournamentName;

  @override
  ConsumerState<TournamentApplyPage> createState() =>
      _TournamentApplyPageState();
}

class _TournamentApplyPageState extends ConsumerState<TournamentApplyPage> {
  final _formKey = GlobalKey<FormState>();
  final _teamNameCtrl = TextEditingController();
  final _shortNameCtrl = TextEditingController();
  final _countryCtrl = TextEditingController();
  final _captainNameCtrl = TextEditingController();
  final _captainEmailCtrl = TextEditingController();
  final _captainPhoneCtrl = TextEditingController();
  final List<_RosterFieldRow> _rosterRows = [];
  String? _selectedLineupKey;

  @override
  void initState() {
    super.initState();
    Future.microtask(_initForm);
  }

  Future<void> _initForm() async {
    final form = await ref
        .read(participationRequestControllerProvider.notifier)
        .loadForm(tournamentId: widget.tournamentId);

    if (!mounted || form == null) return;

    final profile = ref.read(profileControllerProvider).profile;
    if (profile != null) {
      if (_captainNameCtrl.text.isEmpty) {
        _captainNameCtrl.text = profile.name.length > 20
            ? profile.name.substring(0, 20)
            : profile.name;
      }
      if (_captainEmailCtrl.text.isEmpty) {
        _captainEmailCtrl.text = profile.email.length > 30
            ? ''
            : profile.email;
      }
    }

    // Autofill default squad preset if available, otherwise Player 1 from default Game UID
    final defaultLineup = form.savedLineups
        .where((l) => l.isDefault)
        .cast<SavedLineupOptionEntity?>()
        .firstOrNull;

    if (defaultLineup != null) {
      _applyLineup(defaultLineup, form.maxPlayersPerTeam);
    } else if (_rosterRows.isEmpty) {
      final gp = form.defaultGameProfile;
      final defaultRole = gp?.preferredRole ??
          (form.playerRoles.isNotEmpty
              ? form.playerRoles.first.value
              : 'fragger');
      setState(() {
        _rosterRows.add(
          _RosterFieldRow(
            name: gp?.inGameName ?? '',
            gameUid: gp?.gameUid ?? '',
            role: defaultRole,
          ),
        );
      });
    }
  }

  void _applyLineup(SavedLineupOptionEntity lineup, int maxPlayers) {
    for (final row in _rosterRows) {
      row.dispose();
    }
    _rosterRows.clear();

    _teamNameCtrl.text = lineup.teamName;
    _shortNameCtrl.text = lineup.shortName ?? '';
    _countryCtrl.text = lineup.country ?? '';
    if (lineup.captainName?.isNotEmpty == true) {
      _captainNameCtrl.text = lineup.captainName!;
    }
    if (lineup.captainEmail?.isNotEmpty == true) {
      _captainEmailCtrl.text = lineup.captainEmail!;
    }
    if (lineup.captainPhone?.isNotEmpty == true) {
      _captainPhoneCtrl.text = lineup.captainPhone!;
    }

    final slice = lineup.players.take(maxPlayers).toList();
    if (slice.isEmpty) {
      _rosterRows.add(_RosterFieldRow());
    } else {
      for (final p in slice) {
        _rosterRows.add(
          _RosterFieldRow(
            name: p.name,
            gameUid: p.gameUid ?? '',
            role: p.role,
            userId: p.userId,
          ),
        );
      }
    }

    setState(() => _selectedLineupKey = lineup.key);
  }

  void _addPlayerRow(RegistrationFormEntity form) {
    if (_rosterRows.length >= form.maxPlayersPerTeam) return;
    final defaultRole =
        form.playerRoles.isNotEmpty ? form.playerRoles.first.value : 'fragger';
    setState(() => _rosterRows.add(_RosterFieldRow(role: defaultRole)));
  }

  void _removePlayerRow(int index) {
    if (_rosterRows.length <= 1) return;
    setState(() {
      final row = _rosterRows.removeAt(index);
      row.dispose();
    });
  }

  Future<void> _submit(RegistrationFormEntity form) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final payload = <String, dynamic>{
      'tournament_id': widget.tournamentId,
      'team_name': _teamNameCtrl.text.trim(),
      if (_shortNameCtrl.text.trim().isNotEmpty)
        'short_name': _shortNameCtrl.text.trim().toUpperCase(),
      if (_countryCtrl.text.trim().isNotEmpty)
        'country': _countryCtrl.text.trim().toUpperCase(),
      'captain_name': _captainNameCtrl.text.trim(),
      'captain_email': _captainEmailCtrl.text.trim(),
      if (_captainPhoneCtrl.text.trim().isNotEmpty)
        'captain_phone': _captainPhoneCtrl.text.trim(),
      'players': _rosterRows
          .map(
            (r) => {
              if (r.userId != null) 'user_id': r.userId,
              'name': r.nameController.text.trim(),
              'game_uid': r.uidController.text.trim(),
              'role': r.role,
            },
          )
          .toList(),
    };

    final created = await ref
        .read(participationRequestControllerProvider.notifier)
        .submitRequest(payload);

    if (!mounted) return;

    if (created != null) {
      await _showSuccessDialog(created);
    } else {
      final state = ref.read(participationRequestControllerProvider);
      final msg = state.fieldErrors.isNotEmpty
          ? state.fieldErrors.values.first
          : (state.formError ?? 'Failed to submit application.');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            msg,
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textPrimary),
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _showSuccessDialog(ParticipationRequestEntity created) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: const BorderSide(color: AppColors.cardBorder),
        ),
        title: const Row(
          children: [
            Icon(Icons.check_circle_rounded, color: AppColors.success),
            SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'Application Submitted',
                style: AppTextStyles.titleMedium,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Your squad "${created.teamName}" is pending organizer review. Save this reference code to track your status:',
              style: AppTextStyles.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            InkWell(
              onTap: () {
                Clipboard.setData(ClipboardData(text: created.referenceCode));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Reference code copied',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    backgroundColor: AppColors.success,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      created.referenceCode,
                      style: AppTextStyles.headlineMedium.copyWith(
                        color: AppColors.primary,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    const Icon(
                      Icons.copy_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              context.pop(true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.full),
              ),
            ),
            child: const Text('Done', style: AppTextStyles.labelLarge),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _teamNameCtrl.dispose();
    _shortNameCtrl.dispose();
    _countryCtrl.dispose();
    _captainNameCtrl.dispose();
    _captainEmailCtrl.dispose();
    _captainPhoneCtrl.dispose();
    for (final row in _rosterRows) {
      row.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(participationRequestControllerProvider);
    final form = state.form;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Text(
          widget.tournamentName != null
              ? 'Apply • ${widget.tournamentName}'
              : 'Apply to Tournament',
          style: AppTextStyles.titleMedium,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        top: false,
        child: _buildBody(state, form),
      ),
    );
  }

  Widget _buildBody(
    ParticipationRequestState state,
    RegistrationFormEntity? form,
  ) {
    if (state.isFormLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (form == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: AppColors.error,
                size: 48,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                state.formError ?? 'Unable to load registration form.',
                style: AppTextStyles.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.lg),
              ElevatedButton(
                onPressed: _initForm,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                ),
                child: const Text('Retry', style: AppTextStyles.labelLarge),
              ),
            ],
          ),
        ),
      );
    }

    if (!form.summary.isOpen) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.lock_clock_rounded,
                color: AppColors.warning,
                size: 52,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                form.summary.publicLabel ?? 'Registration is currently closed',
                style: AppTextStyles.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              const Text(
                'Check back later or explore other open tournaments.',
                style: AppTextStyles.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final roles = form.playerRoles.isNotEmpty
        ? form.playerRoles
        : const [
            PlayerRoleOptionEntity(value: 'igl', label: 'IGL'),
            PlayerRoleOptionEntity(value: 'fragger', label: 'Fragger'),
            PlayerRoleOptionEntity(value: 'support', label: 'Support'),
            PlayerRoleOptionEntity(value: 'sniper', label: 'Sniper'),
            PlayerRoleOptionEntity(value: 'scout', label: 'Scout'),
          ];

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: AppColors.success.withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.how_to_reg_rounded,
                  color: AppColors.success,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    '${form.summary.remainingSlots} / ${form.summary.maxTeams} slots open • Max ${form.maxPlayersPerTeam} players per team',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (form.savedLineups.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            const Text('Autofill from Saved Squad', style: AppTextStyles.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<String>(
              value: _selectedLineupKey,
              dropdownColor: AppColors.cardBackground,
              decoration: const InputDecoration(
                hintText: 'Choose a saved squad preset',
                prefixIcon: Icon(
                  Icons.groups_rounded,
                  color: AppColors.textSecondary,
                ),
              ),
              items: form.savedLineups
                  .map(
                    (l) => DropdownMenuItem(
                      value: l.key,
                      child: Text(
                        l.label,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (key) {
                final match = form.savedLineups
                    .where((l) => l.key == key)
                    .firstOrNull;
                if (match != null) _applyLineup(match, form.maxPlayersPerTeam);
              },
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          const Text('Team Details', style: AppTextStyles.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          TextFormField(
            controller: _teamNameCtrl,
            enabled: !state.isSubmitting,
            maxLength: 40,
            style: AppTextStyles.titleMedium,
            decoration: const InputDecoration(
              labelText: 'Team Name *',
              hintText: 'e.g. Soul Esports',
            ),
            validator: (v) {
              if (v == null || v.trim().length < 2) {
                return 'Enter a team name (min 2 chars).';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _shortNameCtrl,
                  enabled: !state.isSubmitting,
                  maxLength: 6,
                  style: AppTextStyles.titleMedium,
                  decoration: const InputDecoration(
                    labelText: 'Short Tag',
                    hintText: 'e.g. SOUL',
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: TextFormField(
                  controller: _countryCtrl,
                  enabled: !state.isSubmitting,
                  maxLength: 3,
                  style: AppTextStyles.titleMedium,
                  decoration: const InputDecoration(
                    labelText: 'Country',
                    hintText: 'e.g. IND',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const Text('Captain / Contact', style: AppTextStyles.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          TextFormField(
            controller: _captainNameCtrl,
            enabled: !state.isSubmitting,
            maxLength: 20,
            style: AppTextStyles.titleMedium,
            decoration: const InputDecoration(
              labelText: 'Captain Name *',
              hintText: 'Max 20 characters',
            ),
            validator: (v) => (v == null || v.trim().length < 2)
                ? 'Enter captain name (min 2 chars).'
                : null,
          ),
          const SizedBox(height: AppSpacing.sm),
          TextFormField(
            controller: _captainEmailCtrl,
            enabled: !state.isSubmitting,
            maxLength: 30,
            keyboardType: TextInputType.emailAddress,
            style: AppTextStyles.titleMedium,
            decoration: const InputDecoration(
              labelText: 'Captain Email *',
              hintText: 'contact@team.com',
            ),
            validator: (v) {
              final s = v?.trim() ?? '';
              if (s.isEmpty || !s.contains('@')) return 'Enter a valid email.';
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          TextFormField(
            controller: _captainPhoneCtrl,
            enabled: !state.isSubmitting,
            maxLength: 20,
            keyboardType: TextInputType.number,
            style: AppTextStyles.titleMedium,
            decoration: const InputDecoration(
              labelText: 'Phone (optional)',
              hintText: 'Digits only',
            ),
            validator: (v) {
              final s = v?.trim() ?? '';
              if (s.isNotEmpty && !RegExp(r'^\d{1,20}$').hasMatch(s)) {
                return 'Digits only (up to 20).';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Roster (${_rosterRows.length}/${form.maxPlayersPerTeam})',
                  style: AppTextStyles.titleMedium,
                ),
              ),
              if (_rosterRows.length < form.maxPlayersPerTeam)
                TextButton.icon(
                  onPressed:
                      state.isSubmitting ? null : () => _addPlayerRow(form),
                  icon: const Icon(
                    Icons.add_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  label: const Text('Add Player', style: AppTextStyles.link),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ...List.generate(_rosterRows.length, (i) {
            final row = _rosterRows[i];
            final validRole = roles.any((r) => r.value == row.role)
                ? row.role
                : roles.first.value;
            row.role = validRole;

            return Container(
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
                      if (_rosterRows.length > 1)
                        IconButton(
                          onPressed: state.isSubmitting
                              ? null
                              : () => _removePlayerRow(i),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: AppColors.error,
                            size: 20,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  TextFormField(
                    controller: row.nameController,
                    enabled: !state.isSubmitting,
                    maxLength: 20,
                    style: AppTextStyles.titleMedium,
                    decoration: const InputDecoration(
                      labelText: 'In-Game Name (IGN) *',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Enter IGN.'
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextFormField(
                    controller: row.uidController,
                    enabled: !state.isSubmitting,
                    maxLength: 18,
                    keyboardType: TextInputType.number,
                    style: AppTextStyles.titleMedium,
                    decoration: const InputDecoration(
                      labelText: 'Game UID *',
                      hintText: '2–18 digits',
                    ),
                    validator: (v) {
                      final s = v?.trim() ?? '';
                      if (!RegExp(r'^\d{2,18}$').hasMatch(s)) {
                        return 'Enter 2 to 18 numeric digits.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  DropdownButtonFormField<String>(
                    value: validRole,
                    dropdownColor: AppColors.cardBackground,
                    decoration: const InputDecoration(labelText: 'Role *'),
                    items: roles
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
                    onChanged: state.isSubmitting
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
            height: 54,
            child: ElevatedButton(
              onPressed: state.isSubmitting ? null : () => _submit(form),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                disabledBackgroundColor: AppColors.primaryDark,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
              ),
              child: state.isSubmitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: AppColors.textPrimary,
                      ),
                    )
                  : const Text(
                      'Submit Application',
                      style: AppTextStyles.labelLarge,
                    ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}
