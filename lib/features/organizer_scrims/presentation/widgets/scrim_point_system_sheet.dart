import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../controller/organizer_scrim_controller.dart';
import 'scrim_ui_helpers.dart';

class _RuleRow {
  _RuleRow({required this.placement, required double points})
      : pointsCtrl = TextEditingController(
          text: points == points.roundToDouble()
              ? points.toInt().toString()
              : points.toString(),
        );

  int placement;
  final TextEditingController pointsCtrl;

  void dispose() => pointsCtrl.dispose();
}

Future<ScrimActionResult?> showScrimPointSystemSheet(
  BuildContext context, {
  required int seriesId,
  int? sessionId,
  int? currentPointSystemId,
  String? contextLabel,
}) {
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
      child: _ScrimPointSystemBody(
        seriesId: seriesId,
        sessionId: sessionId,
        currentPointSystemId: currentPointSystemId,
        contextLabel: contextLabel,
      ),
    ),
  );
}

class _ScrimPointSystemBody extends ConsumerStatefulWidget {
  const _ScrimPointSystemBody({
    required this.seriesId,
    this.sessionId,
    this.currentPointSystemId,
    this.contextLabel,
  });

  final int seriesId;
  final int? sessionId;
  final int? currentPointSystemId;
  final String? contextLabel;

  bool get isSlotScope => sessionId != null;

  @override
  ConsumerState<_ScrimPointSystemBody> createState() =>
      _ScrimPointSystemBodyState();
}

class _ScrimPointSystemBodyState extends ConsumerState<_ScrimPointSystemBody> {
  final _formKey = GlobalKey<FormState>();
  final _scrollCtrl = ScrollController();
  final _nameCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  final _killPointCtrl = TextEditingController(text: '1');
  final _descCtrl = TextEditingController();
  final List<_RuleRow> _rules = [];

  int? _selectedId;
  bool _selectedIsCustom = false;
  String _assignTo = 'series';
  bool _submitting = false;
  String? _generalError;
  Map<String, String> _serverErrors = const {};

  @override
  void initState() {
    super.initState();
    _assignTo = widget.isSlotScope ? 'session' : 'series';

    final systems = ref.read(organizerScrimControllerProvider).pointSystems;
    final initial = widget.currentPointSystemId != null
        ? systems
            .where((s) => _toInt(s['id']) == widget.currentPointSystemId)
            .firstOrNull
        : null;

    if (initial != null) {
      _populateFromMap(initial);
    } else if (systems.isNotEmpty) {
      final firstCustom = systems.where(_isCustomForSeries).firstOrNull;
      _populateFromMap(firstCustom ?? systems.first);
    } else {
      _applyPreset('bgmi_15');
    }
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _nameCtrl.dispose();
    _codeCtrl.dispose();
    _killPointCtrl.dispose();
    _descCtrl.dispose();
    for (final r in _rules) {
      r.dispose();
    }
    super.dispose();
  }

  int _toInt(dynamic v, [int fallback = 0]) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v.trim()) ?? fallback;
    return fallback;
  }

  double _toDouble(dynamic v, [double fallback = 0.0]) {
    if (v is double) return v;
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v.trim()) ?? fallback;
    return fallback;
  }

  bool _isCustomForSeries(Map<String, dynamic> sys) =>
      sys['is_custom'] == true &&
      _toInt(sys['scrim_series_id']) == widget.seriesId;

  void _clearRules() {
    for (final r in _rules) {
      r.dispose();
    }
    _rules.clear();
  }

  void _populateFromMap(Map<String, dynamic> sys) {
    _selectedId = _toInt(sys['id']) > 0 ? _toInt(sys['id']) : null;
    _selectedIsCustom = _isCustomForSeries(sys);
    _nameCtrl.text = (sys['name'] as String?) ?? '';
    _codeCtrl.text = (sys['code'] as String?) ?? '';
    final kp = _toDouble(sys['kill_point'], 1.0);
    _killPointCtrl.text =
        kp == kp.roundToDouble() ? kp.toInt().toString() : kp.toString();
    _descCtrl.text = (sys['description'] as String?) ?? '';

    _clearRules();
    final rawRules = sys['rules'];
    if (rawRules is List && rawRules.isNotEmpty) {
      final parsed = rawRules
          .whereType<Map>()
          .map(
            (r) => _RuleRow(
              placement: _toInt(r['placement'], 1),
              points: _toDouble(r['placement_points']),
            ),
          )
          .toList()
        ..sort((a, b) => a.placement.compareTo(b.placement));
      _rules.addAll(parsed);
    } else {
      _applyPresetRulesOnly('bgmi_15');
    }
  }

  void _applyPresetRulesOnly(String type) {
    _clearRules();
    final pts = type == 'pmgc_10'
        ? const [
            10.0, 6.0, 5.0, 4.0, 3.0, 2.0, 1.0, 1.0,
            0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
          ]
        : const [
            15.0, 12.0, 10.0, 8.0, 6.0, 4.0, 2.0, 1.0,
            1.0, 1.0, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0,
          ];
    for (var i = 0; i < pts.length; i++) {
      _rules.add(_RuleRow(placement: i + 1, points: pts[i]));
    }
  }

  void _applyPreset(String type) {
    setState(() {
      _selectedId = null;
      _selectedIsCustom = false;
      _serverErrors = const {};
      _generalError = null;
      if (type == 'pmgc_10') {
        _nameCtrl.text = 'PMGC 10-Point Custom';
        _codeCtrl.text = '';
        _killPointCtrl.text = '1';
        _descCtrl.text = 'Standard PMGC 10-point placement rules';
      } else if (type == 'flat_5') {
        _nameCtrl.text = 'Quick 5-Point Scrims';
        _codeCtrl.text = '';
        _killPointCtrl.text = '1';
        _descCtrl.text = 'Fast lobby scoring for casual scrims';
        _clearRules();
        const pts = [5.0, 3.0, 2.0, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0];
        for (var i = 0; i < pts.length; i++) {
          _rules.add(_RuleRow(placement: i + 1, points: pts[i]));
        }
        return;
      } else {
        _nameCtrl.text = 'BGMI 15-Point Custom';
        _codeCtrl.text = '';
        _killPointCtrl.text = '1';
        _descCtrl.text = 'Standard BGMI 15-point placement rules';
      }
      _applyPresetRulesOnly(type);
    });
  }

  void _addRank() {
    setState(() {
      final next = _rules.isEmpty ? 1 : _rules.last.placement + 1;
      _rules.add(_RuleRow(placement: next, points: 0));
    });
  }

  void _removeRank(int index) {
    setState(() {
      final removed = _rules.removeAt(index);
      removed.dispose();
      for (var i = 0; i < _rules.length; i++) {
        _rules[i].placement = i + 1;
      }
    });
  }

  void _scrollToTop() {
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _assignSelectedToSlot(int? pointSystemId) async {
    if (!widget.isSlotScope) return;
    setState(() {
      _submitting = true;
      _generalError = null;
    });
    final res = await ref
        .read(organizerScrimControllerProvider.notifier)
        .assignSessionPointSystem(
          widget.seriesId,
          widget.sessionId!,
          pointSystemId: pointSystemId,
        );
    if (!mounted) return;
    if (res.ok) {
      Navigator.of(context).pop(res);
    } else {
      setState(() {
        _submitting = false;
        _generalError = res.message;
      });
      _scrollToTop();
    }
  }

  Future<void> _submit({bool asNew = false}) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _generalError = null;
      _serverErrors = const {};
    });

    if (!(_formKey.currentState?.validate() ?? false)) {
      _scrollToTop();
      return;
    }

    if (_rules.isEmpty) {
      setState(() => _generalError = 'Add at least one placement rule.');
      _scrollToTop();
      return;
    }

    final rulesPayload = <Map<String, dynamic>>[];
    for (final r in _rules) {
      final pts = double.tryParse(r.pointsCtrl.text.trim());
      if (pts == null || pts < 0) {
        setState(
          () => _generalError =
              'Rank #${r.placement}: Points must be a number ≥ 0.',
        );
        _scrollToTop();
        return;
      }
      rulesPayload.add({
        'placement': r.placement,
        'placement_points': pts,
      });
    }

    final killPoint = double.parse(_killPointCtrl.text.trim());
    final notifier = ref.read(organizerScrimControllerProvider.notifier);

    setState(() => _submitting = true);

    final shouldUpdate =
        !asNew && _selectedIsCustom && _selectedId != null;

    final res = shouldUpdate
        ? await notifier.updateScrimPointSystem(
            widget.seriesId,
            pointSystemId: _selectedId!,
            name: _nameCtrl.text,
            code: _codeCtrl.text,
            killPoint: killPoint,
            description: _descCtrl.text,
            rules: rulesPayload,
          )
        : await notifier.createScrimPointSystem(
            widget.seriesId,
            name: _nameCtrl.text,
            code: _codeCtrl.text,
            killPoint: killPoint,
            description: _descCtrl.text,
            rules: rulesPayload,
            assignTo: _assignTo,
            sessionId: widget.sessionId,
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
      _scrollToTop();
    }
  }

  Color _rankColor(int rank) => switch (rank) {
        1 => const Color(0xFFFFD700),
        2 => const Color(0xFFC0C0C0),
        3 => const Color(0xFFCD7F32),
        _ => AppColors.textSecondary,
      };

  @override
  Widget build(BuildContext context) {
    final systems = ref.watch(
      organizerScrimControllerProvider.select((s) => s.pointSystems),
    );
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
                  child: const Icon(
                    Icons.calculate_rounded,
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
                        'Point System',
                        style:
                            AppTextStyles.headlineMedium.copyWith(fontSize: 20),
                      ),
                      Text(
                        widget.contextLabel ??
                            (widget.isSlotScope
                                ? 'Assign or create scoring rules for this slot'
                                : 'Default scoring rules for this scrim series'),
                        style: AppTextStyles.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (widget.isSlotScope && widget.currentPointSystemId != null)
                  IconButton(
                    onPressed: _submitting
                        ? null
                        : () => _assignSelectedToSlot(null),
                    tooltip: 'Reset to series default',
                    icon: const Icon(
                      Icons.restart_alt_rounded,
                      color: AppColors.warning,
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
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  if (_generalError != null) ...[
                    ScrimErrorBanner(
                      message: _generalError!,
                      details: _serverErrors.values.toList(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],

                  // ── Available Global & Custom Templates ──
                  if (systems.isNotEmpty)
                    ScrimFormSectionCard(
                      icon: Icons.layers_outlined,
                      title: 'Available Point Systems',
                      subtitle: widget.isSlotScope
                          ? 'Pick one to assign to this slot, or customize below'
                          : 'Global templates save as a custom copy for this series',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: systems.map((sys) {
                                final id = _toInt(sys['id']);
                                final isCustom = _isCustomForSeries(sys);
                                final selected = _selectedId == id;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: GestureDetector(
                                    onTap: _submitting
                                        ? null
                                        : () => setState(() {
                                              _populateFromMap(sys);
                                              _generalError = null;
                                              _serverErrors = const {};
                                            }),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? AppColors.primary
                                                .withValues(alpha: 0.16)
                                            : AppColors.surface,
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.full,
                                        ),
                                        border: Border.all(
                                          color: selected
                                              ? AppColors.primary
                                              : AppColors.cardBorder,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            (sys['name'] as String?) ??
                                                'System #$id',
                                            style: AppTextStyles.bodySmall
                                                .copyWith(
                                              color: selected
                                                  ? AppColors.primary
                                                  : AppColors.textPrimary,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            isCustom ? 'CUSTOM' : 'GLOBAL',
                                            style: TextStyle(
                                              fontSize: 9,
                                              fontWeight: FontWeight.w800,
                                              color: isCustom
                                                  ? AppColors.success
                                                  : AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                          if (widget.isSlotScope && _selectedId != null) ...[
                            const SizedBox(height: AppSpacing.sm + 2),
                            OutlinedButton.icon(
                              onPressed: _submitting
                                  ? null
                                  : () => _assignSelectedToSlot(_selectedId),
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(
                                  color:
                                      AppColors.success.withValues(alpha: 0.6),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.full),
                                ),
                              ),
                              icon: const Icon(
                                Icons.check_circle_outline_rounded,
                                size: 16,
                                color: AppColors.success,
                              ),
                              label: Text(
                                'Use Selected System for This Slot',
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.success,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                  // ── Quick Presets ──
                  ScrimFormSectionCard(
                    icon: Icons.flash_on_rounded,
                    title: 'Quick Presets',
                    subtitle: 'Load standard scoring rules to start fast',
                    child: Row(
                      children: [
                        Expanded(
                          child: _PresetButton(
                            label: 'BGMI 15-Pt',
                            onTap: _submitting
                                ? null
                                : () => _applyPreset('bgmi_15'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _PresetButton(
                            label: 'PMGC 10-Pt',
                            onTap: _submitting
                                ? null
                                : () => _applyPreset('pmgc_10'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _PresetButton(
                            label: 'Fast 5-Pt',
                            onTap: _submitting
                                ? null
                                : () => _applyPreset('flat_5'),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ── Scoring Details ──
                  ScrimFormSectionCard(
                    icon: Icons.tune_rounded,
                    title: 'Scoring Details',
                    subtitle: _selectedIsCustom
                        ? 'Editing your custom series point system'
                        : 'Saves as a new custom point system for this scrim',
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _nameCtrl,
                          enabled: !_submitting,
                          maxLength: 100,
                          style: AppTextStyles.titleMedium,
                          decoration: InputDecoration(
                            labelText: 'System Name *',
                            hintText: 'e.g. Night Scrims 15-Pt',
                            counterText: '',
                            errorText: _serverErrors['name'],
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Name is required.'
                              : null,
                        ),
                        const SizedBox(height: AppSpacing.sm + 2),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _codeCtrl,
                                enabled: !_submitting,
                                maxLength: 50,
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(
                                    RegExp(r'[a-zA-Z0-9_\-]'),
                                  ),
                                ],
                                style: AppTextStyles.titleMedium,
                                decoration: InputDecoration(
                                  labelText: 'Code (optional)',
                                  hintText: 'auto if empty',
                                  counterText: '',
                                  errorText: _serverErrors['code'],
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: TextFormField(
                                controller: _killPointCtrl,
                                enabled: !_submitting,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(
                                    RegExp(r'^\d*\.?\d*'),
                                  ),
                                ],
                                style: AppTextStyles.titleMedium,
                                decoration: InputDecoration(
                                  labelText: 'Pts / Kill *',
                                  errorText: _serverErrors['kill_point'],
                                ),
                                validator: (v) {
                                  final n = double.tryParse(v?.trim() ?? '');
                                  if (n == null || n < 0 || n > 100) {
                                    return '0–100';
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm + 2),
                        TextFormField(
                          controller: _descCtrl,
                          enabled: !_submitting,
                          maxLines: 2,
                          maxLength: 500,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.textPrimary,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Description (optional)',
                            counterText: '',
                            errorText: _serverErrors['description'],
                          ),
                        ),
                        if (widget.isSlotScope && !_selectedIsCustom) ...[
                          const SizedBox(height: AppSpacing.sm + 2),
                          Wrap(
                            spacing: 6,
                            children: [
                              for (final opt in const [
                                ('session', 'This Slot Only'),
                                ('both', 'Slot + Series Default'),
                                ('series', 'Series Default'),
                              ])
                                ChoiceChip(
                                  label: Text(opt.$2),
                                  selected: _assignTo == opt.$1,
                                  selectedColor:
                                      AppColors.primary.withValues(alpha: 0.2),
                                  onSelected: _submitting
                                      ? null
                                      : (_) =>
                                          setState(() => _assignTo = opt.$1),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),

                  // ── Placement Rules ──
                  ScrimFormSectionCard(
                    icon: Icons.format_list_numbered_rounded,
                    title: 'Placement Points (${_rules.length})',
                    subtitle: 'Points awarded by final match placement',
                    trailing: TextButton.icon(
                      onPressed: _submitting ? null : _addRank,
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
                        'Rank',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    child: Column(
                      children: List.generate(_rules.length, (i) {
                        final r = _rules[i];
                        final rc = _rankColor(r.placement);
                        return Padding(
                          padding: EdgeInsets.only(
                            bottom: i == _rules.length - 1 ? 0 : 8,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: rc.withValues(alpha: 0.14),
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.sm),
                                  border: Border.all(
                                    color: rc.withValues(alpha: 0.4),
                                  ),
                                ),
                                child: Text(
                                  '#${r.placement}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: rc,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: TextFormField(
                                  controller: r.pointsCtrl,
                                  enabled: !_submitting,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(
                                      RegExp(r'^\d*\.?\d*'),
                                    ),
                                  ],
                                  style: AppTextStyles.titleMedium,
                                  decoration: InputDecoration(
                                    labelText: 'Rank #${r.placement} Points',
                                    isDense: true,
                                  ),
                                ),
                              ),
                              if (_rules.length > 1)
                                IconButton(
                                  onPressed: _submitting
                                      ? null
                                      : () => _removeRank(i),
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: AppColors.error,
                                  ),
                                ),
                            ],
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Sticky Bottom Bar ──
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
                if (_selectedIsCustom) ...[
                  OutlinedButton(
                    onPressed: _submitting ? null : () => _submit(asNew: true),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 50),
                      side: const BorderSide(color: AppColors.cardBorder),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.full),
                      ),
                    ),
                    child: const Text(
                      'Save New',
                      style: AppTextStyles.bodySmall,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Expanded(
                  child: SizedBox(
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: _submitting ? null : () => _submit(),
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
                      label: Text(
                        _selectedIsCustom
                            ? 'Update Point System'
                            : 'Save Custom Point System',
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

class _PresetButton extends StatelessWidget {
  const _PresetButton({required this.label, this.onTap});
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
