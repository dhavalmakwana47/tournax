import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/api/api_constants.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/portal_ui.dart';

class _CalendarEvent {
  const _CalendarEvent({
    required this.id,
    required this.name,
    required this.badgeLabel,
    required this.map,
    required this.status,
    required this.isLive,
    required this.isCompleted,
    required this.isScrim,
    this.dateKey,
    required this.timeLabel,
    required this.scheduledLabel,
    required this.stage,
    required this.round,
    required this.group,
    this.eventName,
    this.gameName,
    this.teamName,
    this.teamSlot,
    this.placement,
    this.kills,
    this.totalPoints,
  });

  final int id;
  final String name;
  final String badgeLabel;
  final String map;
  final String status;
  final bool isLive;
  final bool isCompleted;
  final bool isScrim;
  final String? dateKey;
  final String timeLabel;
  final String scheduledLabel;
  final String stage;
  final String round;
  final String group;
  final String? eventName;
  final String? gameName;
  final String? teamName;
  final int? teamSlot;
  final int? placement;
  final int? kills;
  final int? totalPoints;

  factory _CalendarEvent.fromJson(Map<String, dynamic> json) {
    final h = json['hierarchy'] is Map
        ? Map<String, dynamic>.from(json['hierarchy'] as Map)
        : const <String, dynamic>{};
    final team = json['team'] is Map
        ? Map<String, dynamic>.from(json['team'] as Map)
        : null;
    final tour = json['tournament'] is Map
        ? Map<String, dynamic>.from(json['tournament'] as Map)
        : null;
    final score = json['scorecard'] is Map
        ? Map<String, dynamic>.from(json['scorecard'] as Map)
        : null;

    int? toInt(dynamic v) {
      if (v is int) return v;
      if (v is num) return v.toInt();
      if (v is String) return int.tryParse(v);
      return null;
    }

    return _CalendarEvent(
      id: toInt(json['id']) ?? 0,
      name: (json['name'] ?? 'Match').toString(),
      badgeLabel: (json['badgeLabel'] ?? 'M').toString(),
      map: (json['map'] ?? 'TBD').toString(),
      status: (json['status'] ?? 'scheduled').toString().toLowerCase(),
      isLive: json['isLive'] == true,
      isCompleted: json['isCompleted'] == true,
      isScrim: json['isScrim'] == true,
      dateKey: json['dateKey']?.toString(),
      timeLabel: (json['timeLabel'] ?? 'TBD').toString(),
      scheduledLabel: (json['scheduledLabel'] ?? 'Schedule TBD').toString(),
      stage: (h['stage'] ?? '').toString(),
      round: (h['round'] ?? '').toString(),
      group: (h['group'] ?? '').toString(),
      eventName: tour?['name']?.toString(),
      gameName: tour?['game']?.toString(),
      teamName: team?['name']?.toString(),
      teamSlot: toInt(team?['slot']),
      placement: toInt(score?['placement']),
      kills: toInt(score?['kills']),
      totalPoints: toInt(score?['totalPoints']),
    );
  }
}

class PlayerCalendarPage extends ConsumerStatefulWidget {
  const PlayerCalendarPage({super.key});

  @override
  ConsumerState<PlayerCalendarPage> createState() => _PlayerCalendarPageState();
}

class _PlayerCalendarPageState extends ConsumerState<PlayerCalendarPage> {
  static const _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  static const _weekdays = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

  late DateTime _focusedMonth;
  String? _selectedDateKey;
  bool _loading = true;
  bool _loadingMoreTbd = false;
  String? _error;

  int _totalCount = 0;
  int _liveCount = 0;
  int _upcomingCount = 0;
  int _tbdCount = 0;
  int _tbdPage = 1;
  int _tbdLastPage = 1;
  List<_CalendarEvent> _events = const [];
  List<_CalendarEvent> _tbdMatches = const [];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _focusedMonth = DateTime(now.year, now.month);
    Future.microtask(() => _fetch());
  }

  String _formatMonth(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}';

  String _formatDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String get _todayKey => _formatDate(DateTime.now());

  Future<void> _fetch({bool appendTbd = false}) async {
    setState(() {
      if (appendTbd) {
        _loadingMoreTbd = true;
      } else {
        _loading = true;
        _error = null;
      }
    });

    try {
      final res = await ref.read(apiClientProvider).post(
        ApiConstants.playerCalendar,
        data: {
          'month': _formatMonth(_focusedMonth),
          if (_selectedDateKey != null) 'date': _selectedDateKey,
          'tbd_page': appendTbd ? _tbdPage + 1 : 1,
        },
      );
      final data = res['data'] is Map
          ? Map<String, dynamic>.from(res['data'] as Map)
          : const <String, dynamic>{};
      final summary = data['summary'] is Map
          ? Map<String, dynamic>.from(data['summary'] as Map)
          : const <String, dynamic>{};
      final tbdPag = data['tbdPagination'] is Map
          ? Map<String, dynamic>.from(data['tbdPagination'] as Map)
          : const <String, dynamic>{};

      int toInt(dynamic v, [int fb = 0]) =>
          v is int ? v : (v is num ? v.toInt() : fb);

      final parsedEvents = (data['events'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => _CalendarEvent.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      final parsedTbd = (data['tbdMatches'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => _CalendarEvent.fromJson(Map<String, dynamic>.from(e)))
          .toList();

      if (!mounted) return;
      setState(() {
        _totalCount = toInt(summary['totalCount']);
        _liveCount = toInt(summary['liveCount']);
        _upcomingCount = toInt(summary['upcomingCount']);
        _tbdCount = toInt(summary['tbdCount']);
        _events = appendTbd ? _events : parsedEvents;
        _tbdMatches =
            appendTbd ? [..._tbdMatches, ...parsedTbd] : parsedTbd;
        _tbdPage = toInt(tbdPag['current_page'], 1);
        _tbdLastPage = toInt(tbdPag['last_page'], 1);
        _loading = false;
        _loadingMoreTbd = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadingMoreTbd = false;
        if (!appendTbd) _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadingMoreTbd = false;
        if (!appendTbd) _error = 'Failed to load match calendar.';
      });
    }
  }

  void _shiftMonth(int delta) {
    setState(() {
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + delta);
      _selectedDateKey = null;
    });
    _fetch();
  }

  void _goToday() {
    final now = DateTime.now();
    setState(() {
      _focusedMonth = DateTime(now.year, now.month);
      _selectedDateKey = _formatDate(now);
    });
    _fetch();
  }

  @override
  Widget build(BuildContext context) {
    final monthEvents = _selectedDateKey != null
        ? _events.where((e) => e.dateKey == _selectedDateKey).toList()
        : _events
            .where((e) =>
                (e.dateKey ?? '').startsWith(_formatMonth(_focusedMonth)))
            .toList();

    final eventsByDate = <String, List<_CalendarEvent>>{};
    for (final e in _events) {
      final k = e.dateKey;
      if (k != null) (eventsByDate[k] ??= []).add(e);
    }

    final hPad = PortalBreakpoints.horizontalPadding(context);
    final isWide = PortalBreakpoints.useNavRail(context);

    final statsAndGrid = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _MiniStat('Total', '$_totalCount', AppColors.primary),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MiniStat('Live', '$_liveCount', AppColors.liveStatus),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MiniStat(
                'Upcoming',
                '$_upcomingCount',
                AppColors.upcomingStatus,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MiniStat('TBD', '$_tbdCount', AppColors.warning),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => _shiftMonth(-1),
                    icon: const Icon(
                      Icons.chevron_left_rounded,
                      color: AppColors.textPrimary,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                  Expanded(
                    child: Text(
                      '${_monthNames[_focusedMonth.month - 1]} ${_focusedMonth.year}',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.titleMedium,
                    ),
                  ),
                  IconButton(
                    onPressed: () => _shiftMonth(1),
                    icon: const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.textPrimary,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: _weekdays
                    .map(
                      (d) => Expanded(
                        child: Text(
                          d,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodySmall.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 6),
              _buildMonthGrid(eventsByDate),
              const Divider(color: AppColors.divider, height: 18),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _LegendItem(color: AppColors.liveStatus, label: 'Live'),
                  SizedBox(width: 14),
                  _LegendItem(color: AppColors.primary, label: 'Upcoming'),
                  SizedBox(width: 14),
                  _LegendItem(color: AppColors.success, label: 'Completed'),
                ],
              ),
            ],
          ),
        ),
      ],
    );

    final agendaSection = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                _selectedDateKey != null
                    ? 'Matches on $_selectedDateKey'
                    : '${_monthNames[_focusedMonth.month - 1]} Schedule (${monthEvents.length})',
                style: AppTextStyles.titleMedium,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (_selectedDateKey != null)
              TextButton(
                onPressed: () => setState(() => _selectedDateKey = null),
                child: const Text('Show Month', style: AppTextStyles.link),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs + 2),
        if (monthEvents.isEmpty)
          PortalStateView(
            compact: true,
            icon: Icons.event_available_outlined,
            title: _selectedDateKey != null
                ? 'No matches on this date'
                : 'No matches scheduled',
            message: _selectedDateKey != null
                ? 'Try selecting another highlighted day.'
                : 'No scheduled matches in ${_monthNames[_focusedMonth.month - 1]}.',
          )
        else
          ...monthEvents.map(
            (ev) => _CalendarEventCard(
              event: ev,
              onTap: () => context.pushNamed(
                AppRoutes.playerMatchDetail,
                extra: ev.id,
              ),
            ),
          ),
        if (_tbdMatches.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Unscheduled / TBD ($_tbdCount)',
            style: AppTextStyles.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          ..._tbdMatches.map(
            (ev) => _CalendarEventCard(
              event: ev,
              onTap: () => context.pushNamed(
                AppRoutes.playerMatchDetail,
                extra: ev.id,
              ),
            ),
          ),
          if (_tbdPage < _tbdLastPage)
            Center(
              child: TextButton(
                onPressed:
                    _loadingMoreTbd ? null : () => _fetch(appendTbd: true),
                child: _loadingMoreTbd
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary,
                        ),
                      )
                    : const Text('Load More TBD', style: AppTextStyles.link),
              ),
            ),
        ],
      ],
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Match Calendar'),
        actions: [
          TextButton(
            onPressed: _goToday,
            child: const Text('Today', style: AppTextStyles.link),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          onRefresh: () => _fetch(),
          color: AppColors.primary,
          backgroundColor: AppColors.cardBackground,
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                )
              : _error != null
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 40),
                        PortalStateView.error(
                          message: _error!,
                          onRetry: () => _fetch(),
                        ),
                      ],
                    )
                  : ResponsivePageBody(
                      maxWidth: 1080,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(
                          hPad,
                          AppSpacing.md,
                          hPad,
                          AppSpacing.xl,
                        ),
                        children: [
                          if (isWide)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(flex: 5, child: statsAndGrid),
                                const SizedBox(width: AppSpacing.lg),
                                Expanded(flex: 6, child: agendaSection),
                              ],
                            )
                          else ...[
                            statsAndGrid,
                            const SizedBox(height: AppSpacing.lg),
                            agendaSection,
                          ],
                        ],
                      ),
                    ),
        ),
      ),
    );
  }

  Widget _buildMonthGrid(Map<String, List<_CalendarEvent>> eventsByDate) {
    final firstOfMonth = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final startOffset = firstOfMonth.weekday % 7; // Sunday = 0
    final gridStart = firstOfMonth.subtract(Duration(days: startOffset));
    final today = _todayKey;

    return Column(
      children: List.generate(6, (week) {
        final days = List.generate(7, (dow) {
          return gridStart.add(Duration(days: week * 7 + dow));
        });
        // Skip trailing row completely outside current month
        if (week >= 4 && days.first.month != _focusedMonth.month) {
          return const SizedBox.shrink();
        }
        return Row(
          children: days.map((day) {
            final key = _formatDate(day);
            final inMonth = day.month == _focusedMonth.month;
            final isToday = key == today;
            final isSelected = key == _selectedDateKey;
            final dayEvents = eventsByDate[key] ?? const [];
            final hasLive = dayEvents.any((e) => e.isLive);
            final hasUpcoming =
                dayEvents.any((e) => !e.isLive && !e.isCompleted);
            final hasCompleted = dayEvents.any((e) => e.isCompleted);

            return Expanded(
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedDateKey = isSelected ? null : key;
                  });
                },
                child: Container(
                  height: 44,
                  margin: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primary
                        : (isToday
                            ? AppColors.primary.withValues(alpha: 0.14)
                            : Colors.transparent),
                    borderRadius: BorderRadius.circular(8),
                    border: isToday && !isSelected
                        ? Border.all(
                            color: AppColors.primary.withValues(alpha: 0.5),
                          )
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${day.day}',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: (isSelected || isToday)
                              ? FontWeight.w800
                              : FontWeight.w600,
                          color: isSelected
                              ? Colors.white
                              : (inMonth
                                  ? AppColors.textPrimary
                                  : AppColors.textSecondary
                                      .withValues(alpha: 0.45)),
                        ),
                      ),
                      const SizedBox(height: 2),
                      if (dayEvents.isNotEmpty)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (hasLive)
                              _dot(isSelected ? Colors.white : AppColors.liveStatus),
                            if (hasUpcoming)
                              _dot(isSelected ? Colors.white : AppColors.primary),
                            if (hasCompleted)
                              _dot(isSelected ? Colors.white : AppColors.success),
                          ],
                        )
                      else
                        const SizedBox(height: 5),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        );
      }),
    );
  }

  Widget _dot(Color color) => Container(
        width: 5,
        height: 5,
        margin: const EdgeInsets.symmetric(horizontal: 1),
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(fontSize: 11),
        ),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat(this.label, this.value, this.color);

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(fontSize: 10.5),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _CalendarEventCard extends StatelessWidget {
  const _CalendarEventCard({required this.event, required this.onTap});

  final _CalendarEvent event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final statusColor = event.isLive
        ? AppColors.liveStatus
        : (event.isCompleted ? AppColors.success : AppColors.upcomingStatus);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: event.isLive
                ? AppColors.liveStatus.withValues(alpha: 0.45)
                : AppColors.cardBorder,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: (event.isScrim ? AppColors.success : AppColors.primary)
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    event.isScrim ? 'SCRIM • ${event.badgeLabel}' : event.badgeLabel,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: event.isScrim ? AppColors.success : AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    event.name,
                    style: AppTextStyles.titleMedium.copyWith(fontSize: 14),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: Text(
                    event.status.toUpperCase(),
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              [
                if (event.eventName?.isNotEmpty == true) event.eventName!,
                if (event.round.isNotEmpty) event.round,
                if (event.group.isNotEmpty) event.group,
              ].join(' • '),
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textPrimary,
                fontSize: 12,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '${event.scheduledLabel} • Map: ${event.map}',
                  style: AppTextStyles.bodySmall.copyWith(fontSize: 11),
                ),
                if (event.teamSlot != null)
                  Text(
                    'Slot #${event.teamSlot}',
                    style: AppTextStyles.bodySmall.copyWith(
                      fontSize: 11,
                      color: AppColors.accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                if (event.totalPoints != null)
                  Text(
                    '#${event.placement ?? '-'} • ${event.kills ?? 0}K • ${event.totalPoints} PTS',
                    style: AppTextStyles.bodySmall.copyWith(
                      fontSize: 11,
                      color: AppColors.success,
                      fontWeight: FontWeight.w700,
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
