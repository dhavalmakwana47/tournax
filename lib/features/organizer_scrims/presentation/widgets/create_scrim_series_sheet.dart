import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/organizer_scrim_entity.dart';
import '../controller/organizer_scrim_controller.dart';

class _SlotRow {
  _SlotRow({
    String label = 'Evening Slot',
    String startTime = '20:00',
    String endTime = '22:00',
    String capacity = '',
  })  : labelCtrl = TextEditingController(text: label),
        startCtrl = TextEditingController(text: startTime),
        endCtrl = TextEditingController(text: endTime),
        capCtrl = TextEditingController(text: capacity);

  final TextEditingController labelCtrl;
  final TextEditingController startCtrl;
  final TextEditingController endCtrl;
  final TextEditingController capCtrl;

  void dispose() {
    labelCtrl.dispose();
    startCtrl.dispose();
    endCtrl.dispose();
    capCtrl.dispose();
  }
}

Future<(bool ok, String message)?> showCreateScrimSeriesSheet(
  BuildContext context, {
  required WidgetRef ref,
}) async {
  final meta =
      await ref.read(organizerScrimControllerProvider.notifier).fetchMeta();
  if (!context.mounted) return null;
  if (meta == null || meta.games.isEmpty) {
    return (false, 'Could not load active games. Please try again.');
  }

  return showModalBottomSheet<(bool, String)>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.92,
      child: _CreateScrimSeriesBody(meta: meta),
    ),
  );
}

class _CreateScrimSeriesBody extends ConsumerStatefulWidget {
  const _CreateScrimSeriesBody({required this.meta});
  final OrgScrimMetaEntity meta;

  @override
  ConsumerState<_CreateScrimSeriesBody> createState() =>
      _CreateScrimSeriesBodyState();
}

class _CreateScrimSeriesBodyState
    extends ConsumerState<_CreateScrimSeriesBody> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _matchesCtrl = TextEditingController(text: '3');
  final _maxTeamsCtrl = TextEditingController(text: '20');
  final _maxPlayersCtrl = TextEditingController(text: '4');
  final List<_SlotRow> _slots = [_SlotRow()];

  late int _gameId;
  String _mode = 'squad';
  final Set<String> _days = {'mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'};
  bool _autoConfirm = true;
  bool _activateNow = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _gameId = widget.meta.games.first.id;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _matchesCtrl.dispose();
    _maxTeamsCtrl.dispose();
    _maxPlayersCtrl.dispose();
    for (final s in _slots) {
      s.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _errorMessage = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_days.isEmpty) {
      setState(() => _errorMessage = 'Select at least one day of the week.');
      return;
    }

    final payload = <String, dynamic>{
      'name': _nameCtrl.text.trim(),
      if (_descCtrl.text.trim().isNotEmpty)
        'description': _descCtrl.text.trim(),
      'game_id': _gameId,
      'mode': _mode,
      'days_of_week': _days.toList(),
      'matches_per_session': int.tryParse(_matchesCtrl.text.trim()) ?? 3,
      'max_teams_per_slot': int.tryParse(_maxTeamsCtrl.text.trim()) ?? 20,
      'max_players_per_team': int.tryParse(_maxPlayersCtrl.text.trim()) ?? 4,
      'auto_confirm_bookings': _autoConfirm,
      'activate': _activateNow,
      'slots': _slots
          .map(
            (s) => {
              if (s.labelCtrl.text.trim().isNotEmpty)
                'label': s.labelCtrl.text.trim(),
              'start_time': s.startCtrl.text.trim(),
              'end_time': s.endCtrl.text.trim(),
              if (int.tryParse(s.capCtrl.text.trim()) != null)
                'capacity': int.parse(s.capCtrl.text.trim()),
            },
          )
          .toList(),
    };

    final res = await ref
        .read(organizerScrimControllerProvider.notifier)
        .createSeries(payload);
    if (!mounted) return;
    if (res.$1) {
      Navigator.of(context).pop(res);
    } else {
      // Keep the sheet open so user doesn't lose input and can fix validation errors
      setState(() => _errorMessage = res.$2);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMutating = ref.watch(
      organizerScrimControllerProvider.select((s) => s.isMutating),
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
                Text(
                  'New Scrim Series',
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
                  bottomPad,
                ),
                children: [
                  TextFormField(
                    controller: _nameCtrl,
                    maxLength: 120,
                    enabled: !isMutating,
                    style: AppTextStyles.titleMedium,
                    decoration: const InputDecoration(
                      labelText: 'Series Name *',
                      hintText: 'e.g. Daily BGMI Night Scrims',
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required.' : null,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  DropdownButtonFormField<int>(
                    value: _gameId,
                    dropdownColor: AppColors.cardBackground,
                    decoration: const InputDecoration(labelText: 'Game *'),
                    items: widget.meta.games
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
                        : (v) {
                            if (v != null) setState(() => _gameId = v);
                          },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  DropdownButtonFormField<String>(
                    value: _mode,
                    dropdownColor: AppColors.cardBackground,
                    decoration: const InputDecoration(labelText: 'Mode *'),
                    items: widget.meta.modes
                        .map(
                          (m) => DropdownMenuItem(
                            value: m,
                            child: Text(
                              m.toUpperCase(),
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: isMutating
                        ? null
                        : (v) {
                            if (v != null) setState(() => _mode = v);
                          },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Text('Days of Week *', style: AppTextStyles.titleMedium),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: widget.meta.daysOfWeek.map((day) {
                      final selected = _days.contains(day);
                      return FilterChip(
                        label: Text(day.toUpperCase()),
                        selected: selected,
                        selectedColor:
                            AppColors.primary.withValues(alpha: 0.22),
                        checkmarkColor: AppColors.primary,
                        onSelected: isMutating
                            ? null
                            : (val) => setState(() {
                                  if (val) {
                                    _days.add(day);
                                  } else {
                                    _days.remove(day);
                                  }
                                }),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _matchesCtrl,
                          keyboardType: TextInputType.number,
                          enabled: !isMutating,
                          style: AppTextStyles.titleMedium,
                          decoration: const InputDecoration(
                            labelText: 'Matches/Slot',
                          ),
                          validator: (v) {
                            final n = int.tryParse(v?.trim() ?? '');
                            if (n == null || n < 1 || n > 8) return '1–8';
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: TextFormField(
                          controller: _maxTeamsCtrl,
                          keyboardType: TextInputType.number,
                          enabled: !isMutating,
                          style: AppTextStyles.titleMedium,
                          decoration: const InputDecoration(
                            labelText: 'Max Teams',
                          ),
                          validator: (v) {
                            final n = int.tryParse(v?.trim() ?? '');
                            if (n == null || n < 2 || n > 128) return '2–128';
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: TextFormField(
                          controller: _maxPlayersCtrl,
                          keyboardType: TextInputType.number,
                          enabled: !isMutating,
                          style: AppTextStyles.titleMedium,
                          decoration: const InputDecoration(
                            labelText: 'Squad Size',
                          ),
                          validator: (v) {
                            final n = int.tryParse(v?.trim() ?? '');
                            if (n == null || n < 1 || n > 10) return '1–10';
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextFormField(
                    controller: _descCtrl,
                    maxLines: 2,
                    enabled: !isMutating,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textPrimary,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Description / Rules (optional)',
                    ),
                  ),
                  SwitchListTile(
                    value: _autoConfirm,
                    onChanged: isMutating
                        ? null
                        : (v) => setState(() => _autoConfirm = v),
                    activeColor: AppColors.primary,
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Auto-confirm bookings',
                      style: AppTextStyles.titleMedium,
                    ),
                  ),
                  SwitchListTile(
                    value: _activateNow,
                    onChanged: isMutating
                        ? null
                        : (v) => setState(() => _activateNow = v),
                    activeColor: AppColors.primary,
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Activate immediately',
                      style: AppTextStyles.titleMedium,
                    ),
                  ),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Time Slots',
                          style: AppTextStyles.titleMedium,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: isMutating
                            ? null
                            : () => setState(
                                  () => _slots.add(
                                    _SlotRow(
                                      label: 'Slot ${_slots.length + 1}',
                                    ),
                                  ),
                                ),
                        icon: const Icon(
                          Icons.add_rounded,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        label: const Text('Add Slot', style: AppTextStyles.link),
                      ),
                    ],
                  ),
                  ...List.generate(_slots.length, (i) {
                    final s = _slots[i];
                    return Container(
                      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.cardBackground,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: s.labelCtrl,
                                  enabled: !isMutating,
                                  style: AppTextStyles.titleMedium,
                                  decoration: const InputDecoration(
                                    labelText: 'Slot Label',
                                  ),
                                ),
                              ),
                              if (_slots.length > 1)
                                IconButton(
                                  onPressed: () => setState(() {
                                    final removed = _slots.removeAt(i);
                                    removed.dispose();
                                  }),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: AppColors.error,
                                    size: 20,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: s.startCtrl,
                                  enabled: !isMutating,
                                  style: AppTextStyles.titleMedium,
                                  decoration: const InputDecoration(
                                    labelText: 'Start (HH:MM)',
                                  ),
                                  validator: (v) =>
                                      RegExp(r'^\d{2}:\d{2}$').hasMatch(
                                    v?.trim() ?? '',
                                  )
                                          ? null
                                          : 'HH:MM',
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: TextFormField(
                                  controller: s.endCtrl,
                                  enabled: !isMutating,
                                  style: AppTextStyles.titleMedium,
                                  decoration: const InputDecoration(
                                    labelText: 'End (HH:MM)',
                                  ),
                                  validator: (v) =>
                                      RegExp(r'^\d{2}:\d{2}$').hasMatch(
                                    v?.trim() ?? '',
                                  )
                                          ? null
                                          : 'HH:MM',
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: TextFormField(
                                  controller: s.capCtrl,
                                  keyboardType: TextInputType.number,
                                  enabled: !isMutating,
                                  style: AppTextStyles.titleMedium,
                                  decoration: const InputDecoration(
                                    labelText: 'Capacity',
                                  ),
                                  validator: (v) {
                                    final raw = v?.trim() ?? '';
                                    if (raw.isEmpty) return null;
                                    final n = int.tryParse(raw);
                                    if (n == null || n < 2 || n > 128) {
                                      return '2–128';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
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
                  ],
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: isMutating ? null : _submit,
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
                              'Create Scrim Series',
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
