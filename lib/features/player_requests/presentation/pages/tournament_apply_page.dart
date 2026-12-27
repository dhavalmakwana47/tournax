import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/whatsapp_helper.dart';
import '../../../player_squads/presentation/widgets/registered_player_search_sheet.dart';
import '../../../player_squads/presentation/widgets/squad_participation_widgets.dart';
import '../../../profile/presentation/controller/profile_controller.dart';
import '../../domain/entities/participation_request_entity.dart';
import '../controller/participation_request_controller.dart';

class _RosterFieldRow {
  _RosterFieldRow({
    String name = '',
    String gameUid = '',
    this.role = 'fragger',
    this.userId,
    this.linkedLabel,
  })  : nameController = TextEditingController(text: name),
        uidController = TextEditingController(text: gameUid);

  final TextEditingController nameController;
  final TextEditingController uidController;
  String role;
  int? userId;
  String? linkedLabel;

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

  /// 0 = Preset, 1 = New Squad (matches Scrims booking flow)
  int _mode = 0;
  SavedLineupOptionEntity? _reviewingLineup;
  bool _reviewingNewSquad = false;
  String? _selectedLineupKey;
  String? _errorMessage;
  bool _saveAsPreset = false;

  static const _fallbackRoles = [
    PlayerRoleOptionEntity(value: 'igl', label: 'IGL'),
    PlayerRoleOptionEntity(value: 'fragger', label: 'Fragger'),
    PlayerRoleOptionEntity(value: 'support', label: 'Support'),
    PlayerRoleOptionEntity(value: 'sniper', label: 'Sniper'),
    PlayerRoleOptionEntity(value: 'scout', label: 'Scout'),
  ];

  List<PlayerRoleOptionEntity> _rolesFor(RegistrationFormEntity form) =>
      form.playerRoles.isNotEmpty ? form.playerRoles : _fallbackRoles;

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
        _captainNameCtrl.text = profile.name.length > 60
            ? profile.name.substring(0, 60)
            : profile.name;
      }
      if (_captainEmailCtrl.text.isEmpty) {
        _captainEmailCtrl.text = profile.email.length > 100
            ? profile.email.substring(0, 100)
            : profile.email;
      }
    }

    setState(() {
      _errorMessage = null;
      _reviewingLineup = null;
      _reviewingNewSquad = false;
      _mode = form.savedLineups.isNotEmpty ? 0 : 1;

      // Always keep Player 1 pre-seeded in New Squad from default Game UID
      if (_rosterRows.isEmpty) {
        final gp = form.defaultGameProfile;
        final roles = _rolesFor(form);
        final preferred = gp?.preferredRole?.toLowerCase();
        final defaultRole = (preferred != null &&
                roles.any((r) => r.value == preferred))
            ? preferred
            : roles.first.value;
        _rosterRows.add(
          _RosterFieldRow(
            name: gp?.inGameName ?? '',
            gameUid: gp?.gameUid ?? '',
            role: defaultRole,
          ),
        );
      }
    });
  }

  void _disposeRowsLater(List<_RosterFieldRow> oldRows) {
    if (oldRows.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final row in oldRows) {
        row.dispose();
      }
    });
  }

  String _resolvedCaptainName(SavedLineupOptionEntity lineup) {
    final profile = ref.read(profileControllerProvider).profile;
    final raw = (lineup.captainName?.trim().isNotEmpty == true)
        ? lineup.captainName!.trim()
        : (profile?.name.trim() ?? '');
    return raw.length > 60 ? raw.substring(0, 60) : raw;
  }

  String _resolvedCaptainEmail(SavedLineupOptionEntity lineup) {
    final profile = ref.read(profileControllerProvider).profile;
    final raw = (lineup.captainEmail?.trim().isNotEmpty == true)
        ? lineup.captainEmail!.trim()
        : (profile?.email.trim() ?? '');
    return raw.length > 100 ? raw.substring(0, 100) : raw;
  }

  List<String> _validatePresetForSubmit(
    RegistrationFormEntity form,
    SavedLineupOptionEntity lineup,
  ) {
    final issues = <String>[];
    final roles = _rolesFor(form);

    if (lineup.teamName.trim().length < 2) {
      issues.add('Team name must be at least 2 characters.');
    }

    if (lineup.players.isEmpty) {
      issues.add('Add at least 1 player to this preset before applying.');
    } else if (lineup.players.length > form.maxPlayersPerTeam) {
      issues.add(
        'This preset has ${lineup.players.length} players, exceeding the tournament limit of ${form.maxPlayersPerTeam}.',
      );
    }

    final capName = _resolvedCaptainName(lineup);
    if (capName.length < 2) {
      issues.add('Captain name is missing.');
    }

    final capEmail = _resolvedCaptainEmail(lineup);
    if (capEmail.isEmpty || !capEmail.contains('@') || !capEmail.contains('.')) {
      issues.add('A valid captain email is missing.');
    }

    final capPhone = lineup.captainPhone?.trim() ?? '';
    if (capPhone.isNotEmpty && !RegExp(r'^\d{1,20}$').hasMatch(capPhone)) {
      issues.add('Captain phone must contain digits only (up to 20 digits).');
    }

    final seenUserIds = <int>{};
    final seenIgns = <String>{};
    final seenUids = <String>{};
    for (var i = 0; i < lineup.players.length; i++) {
      final p = lineup.players[i];
      final ign = p.name.trim();
      final uid = p.gameUid?.trim() ?? '';
      final role = p.role.trim().toLowerCase();

      if (ign.isEmpty) {
        issues.add('Player ${i + 1} is missing an IGN.');
      } else if (!seenIgns.add(ign.toLowerCase())) {
        issues.add('Duplicate IGN "$ign" found for Player ${i + 1}.');
      }

      if (!RegExp(r'^\d{2,18}$').hasMatch(uid)) {
        issues.add('Player ${i + 1} needs a valid 2–18 digit Game UID.');
      } else if (!seenUids.add(uid)) {
        issues.add('Duplicate Game UID "$uid" found for Player ${i + 1}.');
      }

      if (p.userId != null && !seenUserIds.add(p.userId!)) {
        issues.add('Same TournaX player is linked more than once (Player ${i + 1}).');
      }

      if (!roles.any((r) => r.value == role)) {
        issues.add('Player ${i + 1} has an unsupported role ("${p.role}").');
      }
    }

    return issues;
  }

  void _applyLineup(
    SavedLineupOptionEntity lineup,
    RegistrationFormEntity form, {
    bool switchToForm = false,
    bool showFeedback = true,
  }) {
    final maxPlayers = form.maxPlayersPerTeam;
    final roles = _rolesFor(form);
    final oldRows = List<_RosterFieldRow>.from(_rosterRows);
    final newRows = <_RosterFieldRow>[];

    _teamNameCtrl.text = lineup.teamName;
    _shortNameCtrl.text = lineup.shortName ?? '';
    _countryCtrl.text = lineup.country ?? '';
    _captainNameCtrl.text = _resolvedCaptainName(lineup);
    _captainEmailCtrl.text = _resolvedCaptainEmail(lineup);
    _captainPhoneCtrl.text = lineup.captainPhone?.trim() ?? '';

    final slice = lineup.players.take(maxPlayers).toList();
    if (slice.isEmpty) {
      newRows.add(_RosterFieldRow(role: roles.first.value));
    } else {
      for (final p in slice) {
        final rawRole = p.role.trim().toLowerCase();
        newRows.add(
          _RosterFieldRow(
            name: p.name,
            gameUid: p.gameUid ?? '',
            role: roles.any((r) => r.value == rawRole)
                ? rawRole
                : roles.first.value,
            userId: p.userId,
            linkedLabel: p.username?.isNotEmpty == true
                ? '@${p.username}'
                : (p.userId != null ? 'Linked account' : null),
          ),
        );
      }
    }

    setState(() {
      _rosterRows
        ..clear()
        ..addAll(newRows);
      _selectedLineupKey = lineup.key;
      _errorMessage = null;
      if (switchToForm) {
        _mode = 1;
        _reviewingLineup = null;
        _reviewingNewSquad = false;
      }
    });
    _disposeRowsLater(oldRows);

    if (showFeedback && mounted) {
      final trimmed = lineup.players.length > maxPlayers;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            trimmed
                ? 'Loaded "${lineup.teamName}" (${slice.length}/$maxPlayers players — trimmed to tournament limit). You can edit before applying.'
                : 'Loaded "${lineup.teamName}" (${slice.length} player${slice.length == 1 ? '' : 's'}). Edit anything before applying.',
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textPrimary),
          ),
          backgroundColor: trimmed ? AppColors.warning : AppColors.success,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _addPlayerRow(RegistrationFormEntity form) {
    if (_rosterRows.length >= form.maxPlayersPerTeam) return;
    final defaultRole = _rolesFor(form).first.value;
    setState(() => _rosterRows.add(_RosterFieldRow(role: defaultRole)));
  }

  void _removePlayerRow(int index) {
    if (_rosterRows.length <= 1) return;
    final row = _rosterRows[index];
    setState(() => _rosterRows.removeAt(index));
    _disposeRowsLater([row]);
  }

  Future<void> _showPlayerSearchSheet(
    int rowIndex,
    RegistrationFormEntity form,
  ) async {
    final roles = _rolesFor(form);
    final selected = await showRegisteredPlayerSearchSheet(
      context,
      gameId: form.gameId,
      gameName: form.game,
      excludeUserIds: {
        for (var i = 0; i < _rosterRows.length; i++)
          if (i != rowIndex && _rosterRows[i].userId != null)
            _rosterRows[i].userId!,
      },
    );

    if (!mounted || selected == null) return;

    final row = _rosterRows[rowIndex];
    final profile = selected.profileForGame(form.gameId);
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
        row.nameController.text = cappedIgn;
      }
      if (profile?.gameUid != null && profile!.gameUid!.trim().isNotEmpty) {
        row.uidController.text = profile.gameUid!.trim();
      }
      final preferredRole = profile?.preferredRole?.toLowerCase();
      if (preferredRole != null &&
          roles.any((r) => r.value == preferredRole)) {
        row.role = preferredRole;
      }
    });
  }

  Future<void> _submitPreset(
    RegistrationFormEntity form,
    SavedLineupOptionEntity lineup,
  ) async {
    setState(() => _errorMessage = null);

    final issues = _validatePresetForSubmit(form, lineup);
    if (issues.isNotEmpty) {
      setState(() => _errorMessage = issues.first);
      return;
    }

    final capPhone = lineup.captainPhone?.trim() ?? '';
    final payload = <String, dynamic>{
      'tournament_id': widget.tournamentId,
      'team_name': lineup.teamName.trim(),
      if (lineup.shortName?.trim().isNotEmpty == true)
        'short_name': lineup.shortName!.trim().toUpperCase(),
      if (lineup.country?.trim().isNotEmpty == true)
        'country': lineup.country!.trim().toUpperCase(),
      'captain_name': _resolvedCaptainName(lineup),
      'captain_email': _resolvedCaptainEmail(lineup),
      if (capPhone.isNotEmpty) 'captain_phone': capPhone,
      'players': lineup.players
          .map(
            (p) => {
              if (p.userId != null) 'user_id': p.userId,
              'name': p.name.trim(),
              'game_uid': (p.gameUid ?? '').trim(),
              'role': p.role.trim().toLowerCase(),
            },
          )
          .toList(),
    };

    final created = await ref
        .read(participationRequestControllerProvider.notifier)
        .submitRequest(payload);

    if (!mounted) return;

    if (created != null) {
      await _showSuccessDialog(created, form);
    } else {
      final state = ref.read(participationRequestControllerProvider);
      final msg = state.fieldErrors.isNotEmpty
          ? state.fieldErrors.values.first
          : (state.formError ?? 'Failed to submit application.');
      setState(() => _errorMessage = msg);
    }
  }

  String? _findDuplicateRosterError() {
    final seenUserIds = <int>{};
    final seenIgns = <String>{};
    final seenUids = <String>{};
    for (var i = 0; i < _rosterRows.length; i++) {
      final uidLink = _rosterRows[i].userId;
      if (uidLink != null && !seenUserIds.add(uidLink)) {
        return 'The same TournaX player is linked more than once (Player ${i + 1}).';
      }
      final ign = _rosterRows[i].nameController.text.trim().toLowerCase();
      final uid = _rosterRows[i].uidController.text.trim();
      if (!seenIgns.add(ign)) {
        return 'Duplicate IGN found for Player ${i + 1}. Each player must have a unique IGN.';
      }
      if (!seenUids.add(uid)) {
        return 'Duplicate Game UID "$uid" found for Player ${i + 1}. Each player must have a unique UID.';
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

  Future<void> _submitNewSquad(RegistrationFormEntity form) async {
    setState(() => _errorMessage = null);

    // Re-check duplicates (Form fields were validated before entering Review)
    final dupError = _findDuplicateRosterError();
    if (dupError != null) {
      setState(() => _errorMessage = dupError);
      return;
    }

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
      if (_saveAsPreset) {
        final rawCapName = _captainNameCtrl.text.trim();
        final cappedCapName =
            rawCapName.length > 20 ? rawCapName.substring(0, 20) : rawCapName;
        try {
          await ref.read(playerSquadRemoteDatasourceProvider).createPreset({
            'name': _teamNameCtrl.text.trim(),
            if (_shortNameCtrl.text.trim().isNotEmpty)
              'short_name': _shortNameCtrl.text.trim().toUpperCase(),
            if (_countryCtrl.text.trim().isNotEmpty)
              'country': _countryCtrl.text.trim().toUpperCase(),
            if (cappedCapName.isNotEmpty) 'captain_name': cappedCapName,
            if (_captainEmailCtrl.text.trim().isNotEmpty)
              'captain_email': _captainEmailCtrl.text.trim(),
            if (_captainPhoneCtrl.text.trim().isNotEmpty)
              'captain_phone': _captainPhoneCtrl.text.trim(),
            if (form.gameId != null && form.gameId! > 0) 'game_id': form.gameId,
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
          });
        } catch (_) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Applied successfully, but could not save preset (limit or duplicate name).',
                ),
                backgroundColor: AppColors.warning,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        }
      }
      if (mounted) await _showSuccessDialog(created, form);
    } else {
      final state = ref.read(participationRequestControllerProvider);
      final msg = state.fieldErrors.isNotEmpty
          ? state.fieldErrors.values.first
          : (state.formError ?? 'Failed to submit application.');
      setState(() => _errorMessage = msg);
    }
  }

  Future<void> _showSuccessDialog(
    ParticipationRequestEntity created,
    RegistrationFormEntity form,
  ) async {
    final waMessage = WhatsAppHelper.buildSubmittedMessage(
      eventType: 'tournament',
      eventName: form.tournamentName,
      teamName: created.teamName,
      referenceCode: created.referenceCode,
    );
    final hasWa =
        form.whatsappNumber != null && form.whatsappNumber!.isNotEmpty;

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
            const SizedBox(height: AppSpacing.sm + 2),
            if (hasWa)
              WhatsAppSupportButton(
                height: 44,
                label: 'Inform Organizer on WhatsApp',
                onTap: () => WhatsAppHelper.openChat(
                  context,
                  whatsappDigits: form.whatsappNumber!,
                  message: waMessage,
                ),
              ),
            Center(
              child: TextButton.icon(
                onPressed: () =>
                    WhatsAppHelper.copyMessage(context, waMessage),
                icon: const Icon(
                  Icons.copy_all_rounded,
                  size: 15,
                  color: AppColors.accent,
                ),
                label: const Text(
                  'Copy WhatsApp Message',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.accent,
                  ),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              context.pop(true);
              context.pushNamed(AppRoutes.playerRequests);
            },
            child: const Text(
              'View Registrations',
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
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
              const SizedBox(height: AppSpacing.lg),
              if (form.whatsappNumber != null &&
                  form.whatsappNumber!.isNotEmpty) ...[
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 280),
                  child: WhatsAppSupportButton(
                    height: 42,
                    label: 'Contact Organizer on WhatsApp',
                    onTap: () => WhatsAppHelper.openChat(
                      context,
                      whatsappDigits: form.whatsappNumber!,
                      message: WhatsAppHelper.buildInquiryMessage(
                        eventType: 'tournament',
                        eventName: form.tournamentName,
                        slug: form.tournamentSlug,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm + 2),
              ],
              OutlinedButton.icon(
                onPressed: () => context.pop(),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.cardBorder),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                ),
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  size: 16,
                  color: AppColors.textPrimary,
                ),
                label: const Text(
                  'Go Back',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm + 2,
            AppSpacing.md,
            AppSpacing.xs,
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: AppColors.success.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.how_to_reg_rounded,
                  color: AppColors.success,
                  size: 18,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    '${form.summary.remainingSlots}/${form.summary.maxTeams} slots open • Max ${form.maxPlayersPerTeam} players/team',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (form.whatsappNumber != null && form.whatsappNumber!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              AppSpacing.xs,
            ),
            child: WhatsAppSupportButton(
              height: 40,
              label: 'Need help? Chat on WhatsApp',
              onTap: () => WhatsAppHelper.openChat(
                context,
                whatsappDigits: form.whatsappNumber!,
                message: WhatsAppHelper.buildInquiryMessage(
                  eventType: 'tournament',
                  eventName: form.tournamentName,
                  slug: form.tournamentSlug,
                ),
              ),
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
                  label: 'Preset (${form.savedLineups.length})',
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
                    _reviewingLineup = null;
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
              ? (_reviewingLineup != null
                  ? _buildPresetReview(
                      form,
                      _reviewingLineup!,
                      state.isSubmitting,
                    )
                  : _buildPresetsList(form, state.isSubmitting))
              : (_reviewingNewSquad
                  ? _buildNewSquadReview(form, state.isSubmitting)
                  : _buildNewSquadForm(form, state.isSubmitting)),
        ),
      ],
    );
  }

  Widget _buildPresetsList(RegistrationFormEntity form, bool isSubmitting) {
    final presets = form.savedLineups;
    if (presets.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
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
                'Apply directly using the New Squad tab, or save a preset under Squads.',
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
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.xl,
      ),
      itemCount: presets.length,
      itemBuilder: (_, i) {
        final lineup = presets[i];
        final issues = _validatePresetForSubmit(form, lineup);
        final needsAttention = issues.isNotEmpty;

        return InkWell(
          onTap: isSubmitting
              ? null
              : () => setState(() {
                    _errorMessage = null;
                    _reviewingLineup = lineup;
                  }),
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Container(
            margin: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: needsAttention
                    ? AppColors.warning.withValues(alpha: 0.45)
                    : (lineup.isDefault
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
                            lineup.shortName?.isNotEmpty == true
                                ? '${lineup.teamName} (${lineup.shortName})'
                                : lineup.teamName,
                            style: AppTextStyles.titleMedium,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            [
                              '${lineup.players.length} player(s)',
                              if (lineup.country?.isNotEmpty == true)
                                lineup.country!,
                              if (lineup.isDefault) 'Default',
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
                        onPressed: isSubmitting
                            ? null
                            : () => setState(() {
                                  _errorMessage = null;
                                  _reviewingLineup = lineup;
                                }),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: needsAttention
                              ? AppColors.surface
                              : AppColors.primary,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.full),
                          ),
                        ),
                        child: Text(
                          needsAttention ? 'Details' : 'Review',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: needsAttention
                                ? AppColors.textSecondary
                                : Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (lineup.players.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 5,
                    children: lineup.players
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
                if (needsAttention) ...[
                  const SizedBox(height: 6),
                  Text(
                    '${issues.first} Tap Details to edit.',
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
    RegistrationFormEntity form,
    SavedLineupOptionEntity lineup,
    bool isSubmitting,
  ) {
    final issues = _validatePresetForSubmit(form, lineup);
    final capName = _resolvedCaptainName(lineup);
    final capEmail = _resolvedCaptainEmail(lineup);

    return _buildSquadReview(
      form: form,
      isSubmitting: isSubmitting,
      backLabel: 'Back to Presets',
      onBack: () => setState(() {
        _reviewingLineup = null;
        _errorMessage = null;
      }),
      detailsTitle: 'Preset Details',
      detailsIcon: Icons.bookmark_rounded,
      detailRows: [
        SquadReviewInfoRow(label: 'Team Name', value: lineup.teamName),
        if (lineup.shortName?.isNotEmpty == true)
          SquadReviewInfoRow(label: 'Short Tag', value: lineup.shortName!),
        if (lineup.country?.isNotEmpty == true)
          SquadReviewInfoRow(label: 'Country', value: lineup.country!),
        SquadReviewInfoRow(
          label: 'Captain',
          value: capName.isNotEmpty ? capName : 'Missing',
        ),
        SquadReviewInfoRow(
          label: 'Email',
          value: capEmail.isNotEmpty ? capEmail : 'Missing',
        ),
        if (lineup.captainPhone?.isNotEmpty == true)
          SquadReviewInfoRow(label: 'Phone', value: lineup.captainPhone!),
      ],
      players: lineup.players
          .map(
            (pl) => SquadReviewPlayerItem(
              name: pl.name,
              gameUid: pl.gameUid?.trim() ?? '',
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
          'This preset has no players yet. Tap Edit Squad to add players.',
      issues: issues,
      onEdit: () => _applyLineup(lineup, form, switchToForm: true),
      onConfirm: () => _submitPreset(form, lineup),
    );
  }

  Widget _buildNewSquadReview(
    RegistrationFormEntity form,
    bool isSubmitting,
  ) {
    final teamName = _teamNameCtrl.text.trim();
    final shortTag = _shortNameCtrl.text.trim().toUpperCase();
    final country = _countryCtrl.text.trim().toUpperCase();
    final capName = _captainNameCtrl.text.trim();
    final capEmail = _captainEmailCtrl.text.trim();
    final capPhone = _captainPhoneCtrl.text.trim();

    return _buildSquadReview(
      form: form,
      isSubmitting: isSubmitting,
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
        SquadReviewInfoRow(label: 'Captain', value: capName),
        SquadReviewInfoRow(label: 'Email', value: capEmail),
        if (capPhone.isNotEmpty)
          SquadReviewInfoRow(label: 'Phone', value: capPhone),
        if (_saveAsPreset)
          const SquadReviewInfoRow(
            label: 'Save Preset',
            value: 'Yes — save after applying',
          ),
      ],
      players: _rosterRows
          .map(
            (r) => SquadReviewPlayerItem(
              name: r.nameController.text.trim(),
              gameUid: r.uidController.text.trim(),
              role: r.role,
              isLinked: r.userId != null,
              linkedLabel: r.linkedLabel,
            ),
          )
          .toList(),
      emptyPlayersMessage: 'No players added yet. Tap Edit Squad to add players.',
      issues: const [],
      onEdit: () => setState(() {
        _reviewingNewSquad = false;
        _errorMessage = null;
      }),
      onConfirm: () => _submitNewSquad(form),
    );
  }

  Widget _buildSquadReview({
    required RegistrationFormEntity form,
    required bool isSubmitting,
    required String backLabel,
    required VoidCallback onBack,
    required String detailsTitle,
    required IconData detailsIcon,
    required List<Widget> detailRows,
    required List<SquadReviewPlayerItem> players,
    required String emptyPlayersMessage,
    required List<String> issues,
    required VoidCallback onEdit,
    required VoidCallback onConfirm,
  }) {
    final blocked = issues.isNotEmpty;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.xl,
      ),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: isSubmitting ? null : onBack,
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

        // Tournament Details Card
        SquadReviewCard(
          title: 'Tournament Details',
          icon: Icons.emoji_events_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SquadReviewInfoRow(
                label: 'Tournament',
                value: form.tournamentName,
              ),
              if (form.game?.isNotEmpty == true)
                SquadReviewInfoRow(label: 'Game', value: form.game!),
              if (form.mode?.isNotEmpty == true)
                SquadReviewInfoRow(label: 'Mode', value: form.mode!),
              SquadReviewInfoRow(
                label: 'Slots Open',
                value:
                    '${form.summary.remainingSlots}/${form.summary.maxTeams}',
              ),
              SquadReviewInfoRow(
                label: 'Roster Limit',
                value: 'Max ${form.maxPlayersPerTeam} players/team',
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm + 2),

        // Squad / Preset Details Card
        SquadReviewCard(
          title: detailsTitle,
          icon: detailsIcon,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: detailRows,
          ),
        ),
        const SizedBox(height: AppSpacing.sm + 2),

        // Players Card
        SquadReviewPlayersCard(
          title:
              'Players to Register (${players.length}/${form.maxPlayersPerTeam})',
          players: players,
          emptyMessage: emptyPlayersMessage,
          highlightInvalidUid: true,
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
              '${issues.join('\n')}\nTap Edit Squad to update before submitting.',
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
                  onPressed: isSubmitting ? null : onEdit,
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
                  onPressed: (isSubmitting || blocked) ? null : onConfirm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    disabledBackgroundColor: AppColors.surface,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                  ),
                  icon: isSubmitting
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
                    isSubmitting ? 'Submitting...' : 'Confirm & Submit',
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

  Widget _buildNewSquadForm(RegistrationFormEntity form, bool isSubmitting) {
    final roles = _rolesFor(form);

    return Form(
      key: _formKey,
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.xs,
          AppSpacing.md,
          AppSpacing.xl,
        ),
        children: [
          if (form.savedLineups.isNotEmpty) ...[
            DropdownButtonFormField<String>(
              key: ValueKey('lineup-${_selectedLineupKey ?? 'none'}'),
              initialValue: _selectedLineupKey,
              dropdownColor: AppColors.cardBackground,
              decoration: const InputDecoration(
                labelText: 'Autofill from Saved Preset (optional)',
                hintText: 'Choose a preset to load & edit',
                prefixIcon: Icon(
                  Icons.bookmark_outline_rounded,
                  color: AppColors.textSecondary,
                ),
              ),
              items: form.savedLineups
                  .map(
                    (l) => DropdownMenuItem(
                      value: l.key,
                      child: Text(
                        l.shortName?.isNotEmpty == true
                            ? '${l.teamName} [${l.shortName}] • ${l.players.length}p'
                            : '${l.teamName} • ${l.players.length}p',
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: isSubmitting
                  ? null
                  : (key) {
                      final match = form.savedLineups
                          .where((l) => l.key == key)
                          .firstOrNull;
                      if (match != null) _applyLineup(match, form);
                    },
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          const Text('Team Details', style: AppTextStyles.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          TextFormField(
            controller: _teamNameCtrl,
            enabled: !isSubmitting,
            maxLength: 40,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
            decoration: const InputDecoration(
              labelText: 'Team Name *',
              hintText: 'e.g. Soul Esports',
              counterText: '',
            ),
            validator: (v) {
              if (v == null || v.trim().length < 2) {
                return 'Enter a team name (min 2 chars).';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.sm + 2),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _shortNameCtrl,
                  enabled: !isSubmitting,
                  maxLength: 6,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Short Tag',
                    hintText: 'e.g. SOUL',
                    counterText: '',
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm + 2),
              Expanded(
                child: TextFormField(
                  controller: _countryCtrl,
                  enabled: !isSubmitting,
                  maxLength: 3,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Country',
                    hintText: 'e.g. IND',
                    counterText: '',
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
            enabled: !isSubmitting,
            maxLength: 60,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
            decoration: const InputDecoration(
              labelText: 'Captain Name *',
              hintText: 'Full name',
              counterText: '',
            ),
            validator: (v) => (v == null || v.trim().length < 2)
                ? 'Enter captain name (min 2 chars).'
                : null,
          ),
          const SizedBox(height: AppSpacing.sm + 2),
          TextFormField(
            controller: _captainEmailCtrl,
            enabled: !isSubmitting,
            maxLength: 100,
            keyboardType: TextInputType.emailAddress,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
            decoration: const InputDecoration(
              labelText: 'Captain Email *',
              hintText: 'contact@team.com',
              counterText: '',
            ),
            validator: (v) {
              final s = v?.trim() ?? '';
              if (s.isEmpty || !s.contains('@') || !s.contains('.')) {
                return 'Enter a valid email.';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.sm + 2),
          TextFormField(
            controller: _captainPhoneCtrl,
            enabled: !isSubmitting,
            maxLength: 20,
            keyboardType: TextInputType.number,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
            decoration: const InputDecoration(
              labelText: 'Phone (optional)',
              hintText: 'Digits only',
              counterText: '',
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
                  onPressed: isSubmitting ? null : () => _addPlayerRow(form),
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
              key: ObjectKey(row),
              margin: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
              padding: const EdgeInsets.all(12),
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
                                  onTap: isSubmitting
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
                          onTap: isSubmitting
                              ? null
                              : () => _showPlayerSearchSheet(i, form),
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
                      if (_rosterRows.length > 1)
                        IconButton(
                          onPressed:
                              isSubmitting ? null : () => _removePlayerRow(i),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: AppColors.error,
                            size: 20,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs + 2),
                  TextFormField(
                    controller: row.nameController,
                    enabled: !isSubmitting,
                    maxLength: 20,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'In-Game Name (IGN) *',
                      counterText: '',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Enter IGN.'
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextFormField(
                    controller: row.uidController,
                    enabled: !isSubmitting,
                    maxLength: 18,
                    keyboardType: TextInputType.number,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Game UID *',
                      hintText: '2–18 digits',
                      counterText: '',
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
                    key: ValueKey('role-${row.hashCode}-$validRole'),
                    initialValue: validRole,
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
                    onChanged: isSubmitting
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
            onChanged: isSubmitting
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
            height: 54,
            child: ElevatedButton(
              onPressed: isSubmitting ? null : _reviewNewSquad,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                disabledBackgroundColor: AppColors.primaryDark,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
              ),
              child: const Text(
                'Review Application',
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
