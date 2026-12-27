import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/organizer_scrim_entity.dart';
import '../controller/organizer_scrim_controller.dart';
import 'scrim_ui_helpers.dart';

class _SlotFormRow {
  _SlotFormRow({
    this.id,
    String label = 'Evening Slot',
    this.startTime = '20:00',
    this.endTime = '22:00',
    String capacity = '',
    this.isActive = true,
  })  : labelCtrl = TextEditingController(text: label),
        capCtrl = TextEditingController(text: capacity);

  final int? id;
  final TextEditingController labelCtrl;
  String startTime; // HH:MM (24h)
  String endTime; // HH:MM (24h)
  final TextEditingController capCtrl;
  bool isActive;

  void dispose() {
    labelCtrl.dispose();
    capCtrl.dispose();
  }
}

Future<ScrimActionResult?> showCreateScrimSeriesSheet(
  BuildContext context, {
  required WidgetRef ref,
}) =>
    _openSeriesSheet(context, ref: ref);

Future<ScrimActionResult?> showEditScrimSeriesSheet(
  BuildContext context, {
  required WidgetRef ref,
  required OrgScrimSeriesEntity series,
}) =>
    _openSeriesSheet(context, ref: ref, existingSeries: series);

Future<ScrimActionResult?> _openSeriesSheet(
  BuildContext context, {
  required WidgetRef ref,
  OrgScrimSeriesEntity? existingSeries,
}) async {
  final meta =
      await ref.read(organizerScrimControllerProvider.notifier).fetchMeta();
  if (!context.mounted) return null;
  if (meta == null || meta.games.isEmpty) {
    return const ScrimActionResult(
      ok: false,
      message: 'Could not load active games. Please try again.',
    );
  }

  return showModalBottomSheet<ScrimActionResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.94,
      child: _ScrimSeriesFormBody(meta: meta, existingSeries: existingSeries),
    ),
  );
}

class _ScrimSeriesFormBody extends ConsumerStatefulWidget {
  const _ScrimSeriesFormBody({
    required this.meta,
    this.existingSeries,
  });

  final OrgScrimMetaEntity meta;
  final OrgScrimSeriesEntity? existingSeries;

  bool get isEdit => existingSeries != null;

  @override
  ConsumerState<_ScrimSeriesFormBody> createState() =>
      _ScrimSeriesFormBodyState();
}

class _ScrimSeriesFormBodyState extends ConsumerState<_ScrimSeriesFormBody> {
  final _formKey = GlobalKey<FormState>();
  final _scrollCtrl = ScrollController();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _whatsappCtrl;
  late final TextEditingController _matchesCtrl;
  late final TextEditingController _maxTeamsCtrl;
  late final TextEditingController _maxPlayersCtrl;
  late final TextEditingController _opensHoursCtrl;
  late final TextEditingController _closesMinsCtrl;
  late final List<_SlotFormRow> _slots;

  late int _gameId;
  late String _mode;
  int? _pointsSystemId;
  late final Set<String> _days;
  String? _startDate;
  String? _endDate;
  late bool _autoConfirm;
  bool _activateNow = true;

  bool _submitting = false;
  String? _generalError;
  Map<String, String> _serverErrors = const {};
  String? _daysError;
  String? _dateRangeError;
  String? _slotsError;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingSeries;

    if (existing != null) {
      _nameCtrl = TextEditingController(text: existing.name);
      _descCtrl = TextEditingController(text: existing.description ?? '');
      _whatsappCtrl =
          TextEditingController(text: existing.whatsappNumber ?? '');
      _matchesCtrl =
          TextEditingController(text: existing.matchesPerSession.toString());
      _maxTeamsCtrl =
          TextEditingController(text: existing.maxTeamsPerSlot.toString());
      _maxPlayersCtrl =
          TextEditingController(text: existing.maxPlayersPerTeam.toString());
      _opensHoursCtrl = TextEditingController(
        text: existing.bookingOpensHoursBefore?.toString() ?? '',
      );
      _closesMinsCtrl = TextEditingController(
        text: existing.bookingClosesMinutesBefore?.toString() ?? '',
      );
      _pointsSystemId = existing.pointSystemId;

      final validGame = widget.meta.games.any((g) => g.id == existing.gameId);
      _gameId = validGame ? existing.gameId! : widget.meta.games.first.id;
      _mode = widget.meta.modes.contains(existing.mode)
          ? existing.mode
          : widget.meta.modes.first;
      _days = existing.daysOfWeek.map((e) => e.toLowerCase()).toSet();
      _startDate = existing.startDate;
      _endDate = existing.endDate;
      _autoConfirm = existing.autoConfirm;
      _slots = existing.slots.isNotEmpty
          ? existing.slots
              .map(
                (sl) => _SlotFormRow(
                  id: sl.id,
                  label: sl.label,
                  startTime: ScrimFormatters.normalizeHHMM(sl.startTime),
                  endTime: ScrimFormatters.normalizeHHMM(sl.endTime),
                  capacity: sl.capacity?.toString() ?? '',
                  isActive: sl.isActive,
                ),
              )
              .toList()
          : [_SlotFormRow()];
    } else {
      _nameCtrl = TextEditingController();
      _descCtrl = TextEditingController();
      _whatsappCtrl = TextEditingController();
      _matchesCtrl = TextEditingController(text: '3');
      _maxTeamsCtrl = TextEditingController(text: '20');
      _maxPlayersCtrl = TextEditingController(text: '4');
      _opensHoursCtrl = TextEditingController(text: '24');
      _closesMinsCtrl = TextEditingController(text: '15');
      _pointsSystemId = null;
      _gameId = widget.meta.games.first.id;
      _mode = widget.meta.modes.contains('squad')
          ? 'squad'
          : widget.meta.modes.first;
      _days = {'mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'};
      _autoConfirm = true;
      _slots = [_SlotFormRow()];
    }
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _whatsappCtrl.dispose();
    _matchesCtrl.dispose();
    _maxTeamsCtrl.dispose();
    _maxPlayersCtrl.dispose();
    _opensHoursCtrl.dispose();
    _closesMinsCtrl.dispose();
    for (final s in _slots) {
      s.dispose();
    }
    super.dispose();
  }

  void _clearServerError(String key) {
    if (_serverErrors.containsKey(key)) {
      setState(() {
        _serverErrors = Map.of(_serverErrors)..remove(key);
      });
    }
  }

  String? _slotServerError(int index, String field) =>
      _serverErrors['slots.$index.$field'];

  TimeOfDay _toTimeOfDay(String hhmm) {
    final parts = hhmm.split(':');
    final h = (parts.isNotEmpty ? int.tryParse(parts[0]) : null) ?? 20;
    final m = (parts.length > 1 ? int.tryParse(parts[1]) : null) ?? 0;
    return TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
  }

  Future<void> _pickSlotTime(int index, {required bool isStart}) async {
    final slot = _slots[index];
    final current = _toTimeOfDay(isStart ? slot.startTime : slot.endTime);
    final picked = await showTimePicker(
      context: context,
      initialTime: current,
    );
    if (picked == null || !mounted) return;
    final formatted =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    setState(() {
      if (isStart) {
        slot.startTime = formatted;
        _clearServerError('slots.$index.start_time');
      } else {
        slot.endTime = formatted;
        _clearServerError('slots.$index.end_time');
      }
      _slotsError = null;
    });
  }

  Future<void> _pickDate({required bool isStart}) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final existingStr = isStart ? _startDate : _endDate;
    final initial = existingStr != null
        ? (DateTime.tryParse(existingStr) ?? today)
        : (isStart ? today : (DateTime.tryParse(_startDate ?? '') ?? today));

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: today.subtract(const Duration(days: 365)),
      lastDate: today.add(const Duration(days: 730)),
    );
    if (picked == null || !mounted) return;
    final iso = ScrimFormatters.formatIsoDate(picked);
    setState(() {
      if (isStart) {
        _startDate = iso;
        _clearServerError('start_date');
      } else {
        _endDate = iso;
        _clearServerError('end_date');
      }
      _dateRangeError = null;
    });
  }

  void _onModeSelected(String mode) {
    setState(() {
      _mode = mode;
      _clearServerError('mode');
      // Smart default squad size when creating a new series
      if (!widget.isEdit) {
        final suggested = switch (mode.toLowerCase()) {
          'solo' => '1',
          'duo' => '2',
          _ => '4',
        };
        _maxPlayersCtrl.text = suggested;
      }
    });
  }

  void _applyDayPreset(Set<String> preset) {
    setState(() {
      _days
        ..clear()
        ..addAll(preset);
      _daysError = null;
      _clearServerError('days_of_week');
    });
  }

  bool _validateClient() {
    bool ok = _formKey.currentState?.validate() ?? false;
    String? daysErr;
    String? dateErr;
    String? slotsErr;

    if (_days.isEmpty) {
      daysErr = 'Select at least one day of the week.';
      ok = false;
    }

    if (_startDate != null && _endDate != null) {
      final s = DateTime.tryParse(_startDate!);
      final e = DateTime.tryParse(_endDate!);
      if (s != null && e != null && e.isBefore(s)) {
        dateErr = 'End date must be on or after the start date.';
        ok = false;
      }
    }

    if (_slots.isEmpty) {
      slotsErr = 'Add at least one lobby.';
      ok = false;
    } else if (_slots.every((s) => !s.isActive)) {
      slotsErr = 'Keep at least one lobby active.';
      ok = false;
    } else {
      for (var i = 0; i < _slots.length; i++) {
        final s = _slots[i];
        final startMin = ScrimFormatters.parseMinutes(s.startTime);
        final endMin = ScrimFormatters.parseMinutes(s.endTime);
        if (startMin == null || endMin == null) {
          slotsErr = 'Lobby ${i + 1}: Choose valid start and end times.';
          ok = false;
          break;
        }
        if (startMin == endMin) {
          slotsErr = 'Lobby ${i + 1}: Start and end time cannot be the same.';
          ok = false;
          break;
        }
      }
    }

    setState(() {
      _daysError = daysErr;
      _dateRangeError = dateErr;
      _slotsError = slotsErr;
      if (!ok) {
        _generalError = 'Please fix the highlighted fields before saving.';
      }
    });
    return ok;
  }

  void _scrollToTop() {
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        0,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _generalError = null;
      _serverErrors = const {};
      _daysError = null;
      _dateRangeError = null;
      _slotsError = null;
    });

    if (!_validateClient()) {
      _scrollToTop();
      return;
    }

    final payload = <String, dynamic>{
      'name': _nameCtrl.text.trim(),
      'description': _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
      'whatsapp_number': _whatsappCtrl.text.trim().isEmpty
          ? null
          : _whatsappCtrl.text.trim(),
      'game_id': _gameId,
      'mode': _mode,
      'days_of_week': _days.toList(),
      // Explicitly send null so Laravel clears dates when removed in Edit mode
      'start_date': _startDate,
      'end_date': _endDate,
      'points_system_id': _pointsSystemId,
      if (_opensHoursCtrl.text.trim().isNotEmpty)
        'booking_opens_hours_before': int.tryParse(_opensHoursCtrl.text.trim()),
      if (_closesMinsCtrl.text.trim().isNotEmpty)
        'booking_closes_minutes_before':
            int.tryParse(_closesMinsCtrl.text.trim()),
      'matches_per_session': int.tryParse(_matchesCtrl.text.trim()) ?? 3,
      'max_teams_per_slot': int.tryParse(_maxTeamsCtrl.text.trim()) ?? 20,
      'max_players_per_team': int.tryParse(_maxPlayersCtrl.text.trim()) ?? 4,
      'auto_confirm_bookings': _autoConfirm,
      if (!widget.isEdit) 'activate': _activateNow,
      'slots': _slots
          .map(
            (s) => <String, dynamic>{
              if (s.id != null) 'id': s.id,
              if (s.labelCtrl.text.trim().isNotEmpty)
                'label': s.labelCtrl.text.trim(),
              'start_time': ScrimFormatters.normalizeHHMM(s.startTime),
              'end_time': ScrimFormatters.normalizeHHMM(s.endTime),
              if (int.tryParse(s.capCtrl.text.trim()) != null)
                'capacity': int.parse(s.capCtrl.text.trim()),
              'is_active': s.isActive,
            },
          )
          .toList(),
    };

    setState(() => _submitting = true);
    final notifier = ref.read(organizerScrimControllerProvider.notifier);
    final res = widget.isEdit
        ? await notifier.updateSeries(widget.existingSeries!.id, payload)
        : await notifier.createSeries(payload);

    if (!mounted) return;
    if (res.ok) {
      Navigator.of(context).pop(res);
    } else {
      setState(() {
        _submitting = false;
        _generalError = res.message;
        _serverErrors = res.fieldErrors;
        _daysError = res.fieldErrors['days_of_week'];
        _slotsError = res.fieldErrors['slots'];
      });
      _scrollToTop();
    }
  }

  List<String> _unmappedServerErrors() {
    const known = {
      'name',
      'description',
      'whatsapp_number',
      'game_id',
      'mode',
      'days_of_week',
      'start_date',
      'end_date',
      'points_system_id',
      'booking_opens_hours_before',
      'booking_closes_minutes_before',
      'matches_per_session',
      'max_teams_per_slot',
      'max_players_per_team',
      'slots',
    };
    return _serverErrors.entries
        .where(
          (e) =>
              !known.contains(e.key) && !e.key.startsWith('slots.'),
        )
        .map((e) => e.value)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;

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
                  child: Icon(
                    widget.isEdit ? Icons.edit_rounded : Icons.bolt_rounded,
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
                        widget.isEdit ? 'Edit Scrim Series' : 'New Scrim Series',
                        style:
                            AppTextStyles.headlineMedium.copyWith(fontSize: 20),
                      ),
                      Text(
                        widget.isEdit
                            ? 'Update schedule, rules, and time slots'
                            : 'Configure recurring lobbies with automated slots',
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
                controller: _scrollCtrl,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.lg,
                ),
                children: [
                  if (_generalError != null) ...[
                    ScrimErrorBanner(
                      message: _generalError!,
                      details: _unmappedServerErrors(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],

                  // ── 1. Basic Details ──
                  ScrimFormSectionCard(
                    icon: Icons.sports_esports_rounded,
                    title: 'Basic Details',
                    subtitle: 'Series identity, game, and team format',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _nameCtrl,
                          maxLength: 120,
                          enabled: !_submitting,
                          textCapitalization: TextCapitalization.words,
                          style: AppTextStyles.titleMedium,
                          onChanged: (_) => _clearServerError('name'),
                          decoration: InputDecoration(
                            labelText: 'Series Name *',
                            hintText: 'e.g. Daily BGMI Night Scrims',
                            errorText: _serverErrors['name'],
                          ),
                          validator: (v) {
                            final text = (v ?? '').trim();
                            if (text.isEmpty) return 'Series name is required.';
                            if (text.length < 3) {
                              return 'Enter at least 3 characters.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        DropdownButtonFormField<int>(
                          initialValue: _gameId,
                          dropdownColor: AppColors.cardBackground,
                          decoration: InputDecoration(
                            labelText: 'Game *',
                            prefixIcon: const Icon(
                              Icons.gamepad_outlined,
                              size: 18,
                              color: AppColors.textSecondary,
                            ),
                            errorText: _serverErrors['game_id'],
                          ),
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
                          onChanged: _submitting
                              ? null
                              : (v) {
                                  if (v != null) {
                                    setState(() {
                                      _gameId = v;
                                      _clearServerError('game_id');
                                    });
                                  }
                                },
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Mode *',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs + 2),
                        Row(
                          children: widget.meta.modes.map((m) {
                            final selected = _mode == m;
                            final icon = switch (m.toLowerCase()) {
                              'solo' => Icons.person_rounded,
                              'duo' => Icons.people_rounded,
                              _ => Icons.groups_rounded,
                            };
                            return Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(
                                  right: m == widget.meta.modes.last ? 0 : 8,
                                ),
                                child: GestureDetector(
                                  onTap: _submitting
                                      ? null
                                      : () => _onModeSelected(m),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? AppColors.primary
                                              .withValues(alpha: 0.16)
                                          : AppColors.inputFill,
                                      borderRadius:
                                          BorderRadius.circular(AppRadius.md),
                                      border: Border.all(
                                        color: selected
                                            ? AppColors.primary
                                            : AppColors.inputBorder,
                                        width: selected ? 1.5 : 1,
                                      ),
                                    ),
                                    child: Column(
                                      children: [
                                        Icon(
                                          icon,
                                          size: 20,
                                          color: selected
                                              ? AppColors.primary
                                              : AppColors.textSecondary,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          m.toUpperCase(),
                                          style:
                                              AppTextStyles.bodySmall.copyWith(
                                            color: selected
                                                ? AppColors.primary
                                                : AppColors.textPrimary,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        if (_serverErrors['mode'] != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            _serverErrors['mode']!,
                            style: AppTextStyles.bodySmall
                                .copyWith(color: AppColors.error),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          controller: _whatsappCtrl,
                          keyboardType: TextInputType.phone,
                          maxLength: 20,
                          enabled: !_submitting,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.textPrimary,
                          ),
                          onChanged: (_) =>
                              _clearServerError('whatsapp_number'),
                          decoration: InputDecoration(
                            labelText: 'WhatsApp Contact Number (optional)',
                            hintText: 'e.g. +919876543210',
                            counterText: '',
                            errorText: _serverErrors['whatsapp_number'],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          controller: _descCtrl,
                          maxLines: 3,
                          maxLength: 2000,
                          enabled: !_submitting,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.textPrimary,
                          ),
                          onChanged: (_) => _clearServerError('description'),
                          decoration: InputDecoration(
                            labelText: 'Description / Rules (optional)',
                            hintText:
                                'Entry rules, emulator policy, scoring format, Discord link...',
                            alignLabelWithHint: true,
                            errorText: _serverErrors['description'],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ── 2. Schedule & Active Days ──
                  ScrimFormSectionCard(
                    icon: Icons.calendar_month_rounded,
                    title: 'Schedule & Active Days',
                    subtitle: 'Choose recurring days and optional date range',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _PickerTile(
                                label: 'Start Date',
                                value: _startDate != null
                                    ? ScrimFormatters.formatShortDate(
                                        _startDate,
                                      )
                                    : 'Anytime',
                                icon: Icons.event_rounded,
                                hasValue: _startDate != null,
                                errorText: _serverErrors['start_date'],
                                onTap: _submitting
                                    ? null
                                    : () => _pickDate(isStart: true),
                                onClear: _submitting || _startDate == null
                                    ? null
                                    : () => setState(() {
                                          _startDate = null;
                                          _dateRangeError = null;
                                        }),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: _PickerTile(
                                label: 'End Date',
                                value: _endDate != null
                                    ? ScrimFormatters.formatShortDate(_endDate)
                                    : 'Ongoing',
                                icon: Icons.event_available_rounded,
                                hasValue: _endDate != null,
                                errorText: _serverErrors['end_date'],
                                onTap: _submitting
                                    ? null
                                    : () => _pickDate(isStart: false),
                                onClear: _submitting || _endDate == null
                                    ? null
                                    : () => setState(() {
                                          _endDate = null;
                                          _dateRangeError = null;
                                        }),
                              ),
                            ),
                          ],
                        ),
                        if (_dateRangeError != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            _dateRangeError!,
                            style: AppTextStyles.bodySmall
                                .copyWith(color: AppColors.error),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: [
                            Text(
                              'Days of Week *',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Spacer(),
                            _PresetLink(
                              label: 'All',
                              onTap: _submitting
                                  ? null
                                  : () => _applyDayPreset(
                                        widget.meta.daysOfWeek
                                            .map((e) => e.toLowerCase())
                                            .toSet(),
                                      ),
                            ),
                            const SizedBox(width: 8),
                            _PresetLink(
                              label: 'Mon–Fri',
                              onTap: _submitting
                                  ? null
                                  : () => _applyDayPreset(
                                        {'mon', 'tue', 'wed', 'thu', 'fri'},
                                      ),
                            ),
                            const SizedBox(width: 8),
                            _PresetLink(
                              label: 'Sat–Sun',
                              onTap: _submitting
                                  ? null
                                  : () => _applyDayPreset({'sat', 'sun'}),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          children: widget.meta.daysOfWeek.map((day) {
                            final d = day.toLowerCase();
                            final selected = _days.contains(d);
                            return Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(
                                  right: day == widget.meta.daysOfWeek.last
                                      ? 0
                                      : 5,
                                ),
                                child: GestureDetector(
                                  onTap: _submitting
                                      ? null
                                      : () => setState(() {
                                            if (selected) {
                                              _days.remove(d);
                                            } else {
                                              _days.add(d);
                                            }
                                            _daysError = null;
                                            _clearServerError('days_of_week');
                                          }),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 160),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? AppColors.primary
                                              .withValues(alpha: 0.2)
                                          : AppColors.inputFill,
                                      borderRadius:
                                          BorderRadius.circular(AppRadius.sm),
                                      border: Border.all(
                                        color: selected
                                            ? AppColors.primary
                                            : AppColors.inputBorder,
                                      ),
                                    ),
                                    child: Text(
                                      d.length >= 3
                                          ? d.substring(0, 3).toUpperCase()
                                          : d.toUpperCase(),
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: selected
                                            ? AppColors.primary
                                            : AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        if (_daysError != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            _daysError!,
                            style: AppTextStyles.bodySmall
                                .copyWith(color: AppColors.error),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // ── 3. Lobby & Booking Rules ──
                  ScrimFormSectionCard(
                    icon: Icons.tune_rounded,
                    title: 'Lobby & Booking Rules',
                    subtitle: 'Default capacity, match count, and approval flow',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _matchesCtrl,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                enabled: !_submitting,
                                style: AppTextStyles.titleMedium,
                                onChanged: (_) =>
                                    _clearServerError('matches_per_session'),
                                decoration: InputDecoration(
                                  labelText: 'Matches',
                                  helperText: '1–8 / slot',
                                  errorText:
                                      _serverErrors['matches_per_session'],
                                ),
                                validator: (v) {
                                  final n = int.tryParse(v?.trim() ?? '');
                                  if (n == null || n < 1 || n > 8) {
                                    return '1–8';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: TextFormField(
                                controller: _maxTeamsCtrl,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                enabled: !_submitting,
                                style: AppTextStyles.titleMedium,
                                onChanged: (_) {
                                  _clearServerError('max_teams_per_slot');
                                  setState(() {});
                                },
                                decoration: InputDecoration(
                                  labelText: 'Max Teams',
                                  helperText: '2–128',
                                  errorText:
                                      _serverErrors['max_teams_per_slot'],
                                ),
                                validator: (v) {
                                  final n = int.tryParse(v?.trim() ?? '');
                                  if (n == null || n < 2 || n > 128) {
                                    return '2–128';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: TextFormField(
                                controller: _maxPlayersCtrl,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                enabled: !_submitting,
                                style: AppTextStyles.titleMedium,
                                onChanged: (_) =>
                                    _clearServerError('max_players_per_team'),
                                decoration: InputDecoration(
                                  labelText: 'Squad Size',
                                  helperText: '1–10',
                                  errorText:
                                      _serverErrors['max_players_per_team'],
                                ),
                                validator: (v) {
                                  final n = int.tryParse(v?.trim() ?? '');
                                  if (n == null || n < 1 || n > 10) {
                                    return '1–10';
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _opensHoursCtrl,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                enabled: !_submitting,
                                style: AppTextStyles.titleMedium,
                                onChanged: (_) => _clearServerError(
                                  'booking_opens_hours_before',
                                ),
                                decoration: InputDecoration(
                                  labelText: 'Opens Before (hrs)',
                                  helperText: '0–168 hrs',
                                  errorText: _serverErrors[
                                      'booking_opens_hours_before'],
                                ),
                                validator: (v) {
                                  final raw = (v ?? '').trim();
                                  if (raw.isEmpty) return null;
                                  final n = int.tryParse(raw);
                                  if (n == null || n < 0 || n > 168) {
                                    return '0–168';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: TextFormField(
                                controller: _closesMinsCtrl,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                enabled: !_submitting,
                                style: AppTextStyles.titleMedium,
                                onChanged: (_) => _clearServerError(
                                  'booking_closes_minutes_before',
                                ),
                                decoration: InputDecoration(
                                  labelText: 'Closes Before (min)',
                                  helperText: '0–1440 min',
                                  errorText: _serverErrors[
                                      'booking_closes_minutes_before'],
                                ),
                                validator: (v) {
                                  final raw = (v ?? '').trim();
                                  if (raw.isEmpty) return null;
                                  final n = int.tryParse(raw);
                                  if (n == null || n < 0 || n > 1440) {
                                    return '0–1440';
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),
                        Builder(
                          builder: (_) {
                            final stateSystems = ref
                                .watch(organizerScrimControllerProvider)
                                .pointSystems;
                            final systems = stateSystems.isNotEmpty
                                ? stateSystems
                                : widget.meta.pointSystems;
                            if (systems.isEmpty) return const SizedBox.shrink();

                            final validIds = systems
                                .map((s) {
                                  final v = s['id'];
                                  return v is int
                                      ? v
                                      : (v is num
                                          ? v.toInt()
                                          : int.tryParse('$v'));
                                })
                                .whereType<int>()
                                .toSet();
                            final safeValue = validIds.contains(_pointsSystemId)
                                ? _pointsSystemId
                                : null;

                            return Padding(
                              padding:
                                  const EdgeInsets.only(top: AppSpacing.md),
                              child: DropdownButtonFormField<int?>(
                                initialValue: safeValue,
                                dropdownColor: AppColors.cardBackground,
                                decoration: InputDecoration(
                                  labelText: 'Default Point System',
                                  prefixIcon: const Icon(
                                    Icons.calculate_rounded,
                                    size: 18,
                                    color: AppColors.textSecondary,
                                  ),
                                  errorText: _serverErrors['points_system_id'],
                                ),
                                items: [
                                  DropdownMenuItem<int?>(
                                    value: null,
                                    child: Text(
                                      'Global Default',
                                      style: AppTextStyles.bodyMedium.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                  ...systems.map((sys) {
                                    final rawId = sys['id'];
                                    final id = rawId is int
                                        ? rawId
                                        : (rawId is num
                                            ? rawId.toInt()
                                            : int.tryParse('$rawId') ?? 0);
                                    return DropdownMenuItem<int?>(
                                      value: id,
                                      child: Text(
                                        (sys['name'] as String?) ??
                                            'System #$id',
                                        style:
                                            AppTextStyles.bodyMedium.copyWith(
                                          color: AppColors.textPrimary,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    );
                                  }),
                                ],
                                onChanged: _submitting
                                    ? null
                                    : (v) => setState(() {
                                          _pointsSystemId = v;
                                          _clearServerError('points_system_id');
                                        }),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _ToggleTile(
                          value: _autoConfirm,
                          title: 'Auto-confirm bookings',
                          subtitle: _autoConfirm
                              ? 'Teams get confirmed instantly while slots remain.'
                              : 'Bookings stay pending for your manual approval.',
                          enabled: !_submitting,
                          onChanged: (v) => setState(() => _autoConfirm = v),
                        ),
                        if (!widget.isEdit) ...[
                          const SizedBox(height: AppSpacing.sm),
                          _ToggleTile(
                            value: _activateNow,
                            title: 'Activate immediately',
                            subtitle: _activateNow
                                ? 'Publish series and open upcoming slots right away.'
                                : 'Save as draft so you can review before publishing.',
                            enabled: !_submitting,
                            onChanged: (v) => setState(() => _activateNow = v),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // ── 4. Time Slots ──
                  ScrimFormSectionCard(
                    icon: Icons.schedule_rounded,
                    title: 'Time Slots (${_slots.length})',
                    subtitle: 'Define daily session windows & optional capacity',
                    trailing: TextButton.icon(
                      onPressed: _submitting
                          ? null
                          : () => setState(() {
                                _slots.add(
                                  _SlotFormRow(
                                    label: 'Slot ${_slots.length + 1}',
                                  ),
                                );
                                _slotsError = null;
                              }),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        backgroundColor:
                            AppColors.primary.withValues(alpha: 0.14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.full),
                        ),
                      ),
                      icon: const Icon(
                        Icons.add_rounded,
                        size: 16,
                        color: AppColors.primary,
                      ),
                      label: const Text(
                        'Add',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_slotsError != null) ...[
                          ScrimErrorBanner(message: _slotsError!),
                          const SizedBox(height: AppSpacing.sm),
                        ],
                        ...List.generate(_slots.length, (i) {
                          final s = _slots[i];
                          final defaultCap = _maxTeamsCtrl.text.trim().isEmpty
                              ? '20'
                              : _maxTeamsCtrl.text.trim();
                          final startErr = _slotServerError(i, 'start_time');
                          final endErr = _slotServerError(i, 'end_time');
                          final capErr = _slotServerError(i, 'capacity');
                          final labelErr = _slotServerError(i, 'label');

                          return Container(
                            margin: EdgeInsets.only(
                              bottom:
                                  i == _slots.length - 1 ? 0 : AppSpacing.sm,
                            ),
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              border: Border.all(
                                color: s.isActive
                                    ? AppColors.cardBorder
                                    : AppColors.divider,
                              ),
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
                                        color: s.isActive
                                            ? AppColors.primary
                                                .withValues(alpha: 0.16)
                                            : AppColors.divider,
                                        borderRadius:
                                            BorderRadius.circular(AppRadius.sm),
                                      ),
                                      child: Text(
                                        'SLOT ${i + 1}',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          color: s.isActive
                                              ? AppColors.primary
                                              : AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                    const Spacer(),
                                    if (widget.isEdit)
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            s.isActive ? 'Active' : 'Paused',
                                            style: AppTextStyles.bodySmall
                                                .copyWith(
                                              color: s.isActive
                                                  ? AppColors.success
                                                  : AppColors.textSecondary,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          Switch(
                                            value: s.isActive,
                                            activeThumbColor: AppColors.success,
                                            onChanged: _submitting
                                                ? null
                                                : (v) => setState(
                                                      () => s.isActive = v,
                                                    ),
                                          ),
                                        ],
                                      ),
                                    if (_slots.length > 1)
                                      IconButton(
                                        onPressed: _submitting
                                            ? null
                                            : () => setState(() {
                                                  final removed =
                                                      _slots.removeAt(i);
                                                  removed.dispose();
                                                }),
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          color: AppColors.error,
                                          size: 20,
                                        ),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                TextFormField(
                                  controller: s.labelCtrl,
                                  enabled: !_submitting,
                                  maxLength: 80,
                                  style: AppTextStyles.titleMedium,
                                  onChanged: (_) =>
                                      _clearServerError('slots.$i.label'),
                                  decoration: InputDecoration(
                                    labelText: 'Slot Label *',
                                    hintText: 'e.g. Evening Lobby',
                                    counterText: '',
                                    errorText: labelErr,
                                  ),
                                  validator: (v) =>
                                      (v == null || v.trim().isEmpty)
                                          ? 'Label is required.'
                                          : null,
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: _PickerTile(
                                        label: 'Start Time *',
                                        value: ScrimFormatters.formatTime12h(
                                          s.startTime,
                                        ),
                                        icon: Icons.access_time_rounded,
                                        hasValue: true,
                                        errorText: startErr,
                                        onTap: _submitting
                                            ? null
                                            : () => _pickSlotTime(
                                                  i,
                                                  isStart: true,
                                                ),
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Expanded(
                                      child: _PickerTile(
                                        label: 'End Time *',
                                        value: ScrimFormatters.formatTime12h(
                                          s.endTime,
                                        ),
                                        icon: Icons.access_time_filled_rounded,
                                        hasValue: true,
                                        errorText: endErr,
                                        onTap: _submitting
                                            ? null
                                            : () => _pickSlotTime(
                                                  i,
                                                  isStart: false,
                                                ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                TextFormField(
                                  controller: s.capCtrl,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  enabled: !_submitting,
                                  style: AppTextStyles.titleMedium,
                                  onChanged: (_) =>
                                      _clearServerError('slots.$i.capacity'),
                                  decoration: InputDecoration(
                                    labelText: 'Capacity Override (optional)',
                                    hintText: 'Default: $defaultCap teams',
                                    errorText: capErr,
                                  ),
                                  validator: (v) {
                                    final raw = v?.trim() ?? '';
                                    if (raw.isEmpty) return null;
                                    final n = int.tryParse(raw);
                                    if (n == null || n < 2 || n > 128) {
                                      return 'Enter 2–128 teams.';
                                    }
                                    return null;
                                  },
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Sticky Bottom Action Bar ──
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
            child: Row(
              children: [
                OutlinedButton(
                  onPressed:
                      _submitting ? null : () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(96, 52),
                    side: const BorderSide(color: AppColors.cardBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                  ),
                  child: const Text('Cancel', style: AppTextStyles.bodyMedium),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: SizedBox(
                    height: 52,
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
                                strokeWidth: 2.2,
                                color: AppColors.textPrimary,
                              ),
                            )
                          : Icon(
                              widget.isEdit
                                  ? Icons.save_rounded
                                  : Icons.rocket_launch_rounded,
                              size: 18,
                            ),
                      label: Text(
                        widget.isEdit ? 'Save Changes' : 'Create Scrim Series',
                        style: AppTextStyles.labelLarge,
                      ),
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

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.hasValue,
    this.errorText,
    this.onTap,
    this.onClear,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool hasValue;
  final String? errorText;
  final VoidCallback? onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final hasError = errorText != null && errorText!.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.inputFill,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: hasError ? AppColors.error : AppColors.inputBorder,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: hasValue ? AppColors.primary : AppColors.textSecondary,
                ),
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
                          color: hasValue
                              ? AppColors.textPrimary
                              : AppColors.textSecondary,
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
        ),
        if (hasError) ...[
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(
              errorText!,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.error,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _ToggleTile extends StatelessWidget {
  const _ToggleTile({
    required this.value,
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.onChanged,
  });

  final bool value;
  final String title;
  final String subtitle;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: value
              ? AppColors.primary.withValues(alpha: 0.35)
              : AppColors.cardBorder,
        ),
      ),
      child: SwitchListTile(
        value: value,
        onChanged: enabled ? onChanged : null,
        activeThumbColor: AppColors.primary,
        title: Text(
          title,
          style: AppTextStyles.titleMedium.copyWith(fontSize: 15),
        ),
        subtitle: Text(subtitle, style: AppTextStyles.bodySmall),
      ),
    );
  }
}

class _PresetLink extends StatelessWidget {
  const _PresetLink({required this.label, this.onTap});
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: AppColors.inputFill,
          borderRadius: BorderRadius.circular(AppRadius.full),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.accent,
            fontWeight: FontWeight.w700,
            fontSize: 10,
          ),
        ),
      ),
    );
  }
}
