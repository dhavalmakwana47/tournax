import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/player_squad_entity.dart';
import '../controller/player_squad_controller.dart';

Future<void> showGameProfileFormSheet(
  BuildContext context, {
  required List<SquadGameOptionEntity> games,
  required List<SquadRoleOptionEntity> roles,
  SquadGameProfileEntity? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.cardBackground,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (_) => _GameProfileFormBody(
      games: games,
      roles: roles,
      existing: existing,
    ),
  );
}

class _GameProfileFormBody extends ConsumerStatefulWidget {
  const _GameProfileFormBody({
    required this.games,
    required this.roles,
    this.existing,
  });

  final List<SquadGameOptionEntity> games;
  final List<SquadRoleOptionEntity> roles;
  final SquadGameProfileEntity? existing;

  @override
  ConsumerState<_GameProfileFormBody> createState() =>
      _GameProfileFormBodyState();
}

class _GameProfileFormBodyState extends ConsumerState<_GameProfileFormBody> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _ignCtrl;
  late final TextEditingController _uidCtrl;
  int? _gameId;
  late String _role;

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
    _ignCtrl = TextEditingController(text: e?.inGameName ?? '');
    _uidCtrl = TextEditingController(text: e?.gameUid ?? '');
    _gameId =
        e?.gameId ?? (widget.games.isNotEmpty ? widget.games.first.id : null);
    _role = e?.preferredRole ?? _roles.first.value;
  }

  @override
  void dispose() {
    _ignCtrl.dispose();
    _uidCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_gameId == null) return;

    final error = await ref
        .read(playerSquadControllerProvider.notifier)
        .upsertGameProfile({
      'game_id': _gameId,
      'in_game_name': _ignCtrl.text.trim(),
      'game_uid': _uidCtrl.text.trim(),
      'preferred_role': _role,
    });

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
    final validRole =
        _roles.any((r) => r.value == _role) ? _role : _roles.first.value;

    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;
    final bottomPad =
        (bottomInset > bottomSafe ? bottomInset : bottomSafe) + AppSpacing.lg;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        bottomPad,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.existing != null ? 'Edit Game UID' : 'Save Game UID',
              style: AppTextStyles.headlineMedium.copyWith(fontSize: 20),
            ),
            const SizedBox(height: AppSpacing.xs),
            const Text(
              'Auto-fills your IGN, UID, and role when applying to tournaments.',
              style: AppTextStyles.bodySmall,
            ),
            const SizedBox(height: AppSpacing.md),
            if (widget.games.isNotEmpty) ...[
              DropdownButtonFormField<int>(
                value: widget.games.any((g) => g.id == _gameId)
                    ? _gameId
                    : widget.games.first.id,
                dropdownColor: AppColors.cardBackground,
                decoration: const InputDecoration(labelText: 'Game *'),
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
                onChanged: isMutating || widget.existing != null
                    ? null
                    : (val) => setState(() => _gameId = val),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            TextFormField(
              controller: _ignCtrl,
              maxLength: 20,
              enabled: !isMutating,
              style: AppTextStyles.titleMedium,
              decoration: const InputDecoration(
                labelText: 'In-Game Name (IGN) *',
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Enter your IGN.' : null,
            ),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              controller: _uidCtrl,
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
                  return 'Enter 2 to 18 numeric digits.';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<String>(
              value: validRole,
              dropdownColor: AppColors.cardBackground,
              decoration: const InputDecoration(labelText: 'Preferred Role'),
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
                      if (val != null) setState(() => _role = val);
                    },
            ),
            const SizedBox(height: AppSpacing.lg),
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
                    : const Text('Save UID Profile', style: AppTextStyles.labelLarge),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
