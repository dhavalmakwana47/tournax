import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/player_scrim_entity.dart';
import '../controller/player_scrim_controller.dart';
import '../widgets/player_scrim_sheets.dart';
import '../widgets/scrim_booking_sheet.dart';
import 'player_scrim_series_detail_page.dart';

class PlayerScrimsPage extends ConsumerStatefulWidget {
  const PlayerScrimsPage({super.key});

  @override
  ConsumerState<PlayerScrimsPage> createState() => _PlayerScrimsPageState();
}

class _PlayerScrimsPageState extends ConsumerState<PlayerScrimsPage> {
  final _sessionsScrollCtrl = ScrollController();
  final _bookingsScrollCtrl = ScrollController();
  final _searchCtrl = TextEditingController();
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _sessionsScrollCtrl.addListener(_onSessionsScroll);
    _bookingsScrollCtrl.addListener(_onBookingsScroll);
    Future.microtask(
      () => ref.read(playerScrimControllerProvider.notifier).fetchAll(),
    );
  }

  void _onSessionsScroll() {
    if (_sessionsScrollCtrl.hasClients &&
        _sessionsScrollCtrl.position.pixels >=
            _sessionsScrollCtrl.position.maxScrollExtent - 200) {
      ref.read(playerScrimControllerProvider.notifier).loadMoreSessions();
    }
  }

  void _onBookingsScroll() {
    if (_bookingsScrollCtrl.hasClients &&
        _bookingsScrollCtrl.position.pixels >=
            _bookingsScrollCtrl.position.maxScrollExtent - 200) {
      ref.read(playerScrimControllerProvider.notifier).loadMoreBookings();
    }
  }

  void _onSearchChanged(String val) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      ref.read(playerScrimControllerProvider.notifier).updateSearch(val);
    });
  }

  Future<void> _pickDate(String? current) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final initial = current != null ? (DateTime.tryParse(current) ?? today) : today;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(today) ? today : initial,
      firstDate: today,
      lastDate: today.add(const Duration(days: 90)),
    );
    if (picked == null || !mounted) return;
    ref
        .read(playerScrimControllerProvider.notifier)
        .selectDate(PlayerScrimFormatters.isoDate(picked));
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    _sessionsScrollCtrl.dispose();
    _bookingsScrollCtrl.dispose();
    super.dispose();
  }

  void _snack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textPrimary),
        ),
        backgroundColor: isError ? AppColors.error : AppColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _openSeriesDetail(int seriesId, {String? name}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlayerScrimSeriesDetailPage(
          seriesId: seriesId,
          initialName: name,
        ),
      ),
    );
  }

  Future<void> _showBookSheet(ScrimSessionEntity session) async {
    final result = await showScrimBookingSheet(
      context,
      ref: ref,
      session: session,
    );
    if (!mounted || result == null) return;
    _snack(result.$2, isError: !result.$1);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(playerScrimControllerProvider);
    final notifier = ref.read(playerScrimControllerProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const Text('Scrims', style: AppTextStyles.titleMedium),
        actions: [
          IconButton(
            onPressed: () => showPlayerScrimLookupSheet(context, ref: ref),
            tooltip: 'Track booking by code',
            icon: const Icon(Icons.qr_code_scanner_rounded,
                color: AppColors.primary),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Container(
              color: AppColors.surface,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                AppSpacing.sm + 2,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _TabPill(
                      label: 'Slots (${state.sessions.length})',
                      selected: state.selectedTab == 0,
                      onTap: () => notifier.selectTab(0),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs + 2),
                  Expanded(
                    child: _TabPill(
                      label:
                          'Bookings (${state.bookingCounts.all > 0 ? state.bookingCounts.all : state.bookings.length})',
                      selected: state.selectedTab == 1,
                      onTap: () => notifier.selectTab(1),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs + 2),
                  Expanded(
                    child: _TabPill(
                      label: 'Series (${state.series.length})',
                      selected: state.selectedTab == 2,
                      onTap: () => notifier.selectTab(2),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => notifier.fetchAll(refresh: true),
                color: AppColors.primary,
                backgroundColor: AppColors.cardBackground,
                child: _buildBody(state),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(PlayerScrimState state) {
    if (state.isLoading &&
        state.series.isEmpty &&
        state.sessions.isEmpty &&
        state.bookings.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (state.errorMessage != null && state.series.isEmpty) {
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
                state.errorMessage!,
                style: AppTextStyles.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.lg),
              ElevatedButton(
                onPressed: () => ref
                    .read(playerScrimControllerProvider.notifier)
                    .fetchAll(refresh: true),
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

    return switch (state.selectedTab) {
      0 => _buildSlotsTab(state),
      1 => _buildBookingsTab(state),
      _ => _buildSeriesTab(state),
    };
  }

  Widget _buildSearchAndGames(PlayerScrimState state, {bool showDates = false}) {
    final notifier = ref.read(playerScrimControllerProvider.notifier);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final days = List.generate(4, (i) => today.add(Duration(days: i)));

    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.sm + 4,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _searchCtrl,
            onChanged: _onSearchChanged,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textPrimary,
              fontSize: 13,
            ),
            decoration: InputDecoration(
              hintText: 'Search scrim series...',
              isDense: true,
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 18,
                color: AppColors.textSecondary,
              ),
              suffixIcon: state.searchQuery.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        _searchCtrl.clear();
                        notifier.updateSearch('');
                      },
                      icon: const Icon(Icons.close_rounded, size: 17),
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 9,
              ),
            ),
          ),
          if (state.games.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterChip(
                    label: 'All Games',
                    selected: state.selectedGameId == null,
                    onTap: () => notifier.selectGame(null),
                  ),
                  ...state.games.map(
                    (g) => Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: _FilterChip(
                        label: g.name,
                        selected: state.selectedGameId == g.id,
                        onTap: () => notifier.selectGame(g.id),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (showDates) ...[
            const SizedBox(height: AppSpacing.sm),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: _FilterChip(
                      label: 'All Upcoming',
                      selected: state.selectedDate == null,
                      onTap: () => notifier.selectDate(null),
                    ),
                  ),
                  ...List.generate(days.length, (i) {
                    final d = days[i];
                    final iso = PlayerScrimFormatters.isoDate(d);
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: _FilterChip(
                        label: PlayerScrimFormatters.chipDate(iso),
                        selected: state.selectedDate == iso,
                        onTap: () => notifier.selectDate(iso),
                      ),
                    );
                  }),
                  if (state.selectedDate != null &&
                      !days.any(
                        (d) =>
                            PlayerScrimFormatters.isoDate(d) ==
                            state.selectedDate,
                      ))
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: _FilterChip(
                        label: PlayerScrimFormatters.chipDate(
                          state.selectedDate!,
                        ),
                        selected: true,
                        onTap: () => _pickDate(state.selectedDate),
                      ),
                    ),
                  IconButton(
                    onPressed: () => _pickDate(state.selectedDate),
                    tooltip: 'Pick a date',
                    visualDensity: VisualDensity.compact,
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.cardBackground,
                      side: const BorderSide(color: AppColors.divider),
                    ),
                    icon: const Icon(
                      Icons.calendar_month_rounded,
                      size: 17,
                      color: AppColors.primary,
                    ),
                  ),
                  if (state.selectedSeriesId != null) ...[
                    const SizedBox(width: 6),
                    InputChip(
                      label: Text(
                        state.series
                                .where((x) => x.id == state.selectedSeriesId)
                                .firstOrNull
                                ?.name ??
                            'Series',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onDeleted: () => notifier.filterBySeries(null),
                      deleteIconColor: AppColors.primary,
                      backgroundColor:
                          AppColors.primary.withValues(alpha: 0.14),
                      side: BorderSide(
                        color: AppColors.primary.withValues(alpha: 0.4),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSlotsTab(PlayerScrimState state) {
    final header = _buildSearchAndGames(state, showDates: true);
    final notifier = ref.read(playerScrimControllerProvider.notifier);

    if (state.sessions.isEmpty) {
      return Column(
        children: [
          header,
          Expanded(
            child: _EmptyStateBox(
              icon: Icons.event_busy_rounded,
              message: state.selectedDate != null
                  ? 'No open scrim slots on this date.'
                  : 'No open scrim slots match your filters.',
              actionLabel:
                  state.selectedDate != null ? 'View All Upcoming' : 'Reset Filters',
              onAction: () {
                if (state.selectedDate != null) {
                  notifier.selectDate(null);
                } else {
                  _searchCtrl.clear();
                  notifier.clearFilters();
                }
              },
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        header,
        Expanded(
          child: ListView.builder(
            controller: _sessionsScrollCtrl,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount:
                state.sessions.length + (state.isLoadingMoreSessions ? 1 : 0),
            itemBuilder: (_, i) {
              if (i >= state.sessions.length) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                );
              }
              final s = state.sessions[i];
              final myBooking = s.myBooking;
              final hasBooked = myBooking != null;
              final canBook = s.isBookable &&
                  !s.isFull &&
                  !hasBooked &&
                  !state.isMutating;
              final tagLabel = hasBooked
                  ? myBooking.status.toUpperCase()
                  : (s.isFull
                      ? 'FULL'
                      : (s.isBookable ? '${s.spotsLeft} LEFT' : 'OPENS SOON'));
              final tagColor = hasBooked
                  ? (myBooking.status == 'confirmed'
                      ? AppColors.success
                      : AppColors.warning)
                  : (s.isFull
                      ? AppColors.error
                      : (s.isBookable ? AppColors.success : AppColors.warning));
              final timeStr = PlayerScrimFormatters.timeRange(
                s.slotStartTime ?? s.startsAt,
                s.slotEndTime ?? s.endsAt,
              );
              final capColor = s.fillRatio >= 1
                  ? AppColors.error
                  : (s.fillRatio >= 0.75
                      ? AppColors.warning
                      : AppColors.success);

              return Container(
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.cardBackground,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(
                    color: hasBooked
                        ? tagColor.withValues(alpha: 0.45)
                        : AppColors.cardBorder,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: s.seriesId == null
                                ? null
                                : () => _openSeriesDetail(
                                      s.seriesId!,
                                      name: s.seriesName,
                                    ),
                            child: Text(
                              s.seriesName ?? 'Scrim Slot',
                              style: AppTextStyles.titleMedium.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        PlayerScrimPill(
                          label: tagLabel,
                          color: tagColor,
                          showDot: !s.isFull && s.isBookable,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (s.slotLabel != null)
                          PlayerScrimChip(
                            icon: Icons.layers_outlined,
                            label: s.slotLabel!,
                            color: AppColors.primary,
                          ),
                        if (timeStr.isNotEmpty)
                          PlayerScrimChip(
                            icon: Icons.access_time_rounded,
                            label: timeStr,
                            color: AppColors.accent,
                          ),
                        if (s.sessionDate != null)
                          PlayerScrimChip(
                            icon: Icons.calendar_today_rounded,
                            label:
                                PlayerScrimFormatters.chipDate(s.sessionDate!),
                          ),
                        if (s.gameName != null)
                          PlayerScrimChip(
                            icon: Icons.sports_esports_outlined,
                            label: s.gameName!,
                          ),
                        if (s.bookingClosesAt != null && s.isBookable)
                          PlayerScrimChip(
                            icon: Icons.timer_off_outlined,
                            label:
                                'Closes ${PlayerScrimFormatters.dateTimeShort(s.bookingClosesAt)}',
                            color: AppColors.warning,
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Text(
                          '${s.confirmedCount}/${s.capacity > 0 ? s.capacity : '∞'} Confirmed',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        if (s.capacity > 0)
                          Text(
                            '${(s.fillRatio * 100).round()}% full',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: capColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.full),
                      child: LinearProgressIndicator(
                        value: s.capacity > 0 ? s.fillRatio : 0,
                        minHeight: 6,
                        backgroundColor: AppColors.surface,
                        valueColor: AlwaysStoppedAnimation<Color>(capColor),
                      ),
                    ),
                    if (hasBooked) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Booked: ${myBooking.teamName ?? 'Your squad'} • ${myBooking.referenceCode}',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: tagColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm + 2),
                    Row(
                      children: [
                        if (s.seriesId != null) ...[
                          OutlinedButton(
                            onPressed: () => _openSeriesDetail(
                              s.seriesId!,
                              name: s.seriesName,
                            ),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(
                                color: AppColors.cardBorder,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(AppRadius.full),
                              ),
                            ),
                            child: const Text('Details'),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                          child: ElevatedButton(
                            onPressed: canBook ? () => _showBookSheet(s) : null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(AppRadius.full),
                              ),
                            ),
                            child: Text(
                              hasBooked
                                  ? 'Already ${myBooking.status == 'confirmed' ? 'Confirmed' : 'Booked'}'
                                  : (s.isFull
                                      ? 'Slot Full'
                                      : (s.isBookable
                                          ? 'Book Slot'
                                          : 'Booking Opens Soon')),
                              style: AppTextStyles.labelLarge,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildBookingsTab(PlayerScrimState state) {
    final notifier = ref.read(playerScrimControllerProvider.notifier);
    final c = state.bookingCounts;
    final filterBar = Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.sm + 4,
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _FilterChip(
              label: 'All (${c.all})',
              selected: state.selectedBookingStatus == 'all',
              onTap: () => notifier.selectBookingStatus('all'),
            ),
            const SizedBox(width: 6),
            _FilterChip(
              label: 'Pending (${c.pending})',
              selected: state.selectedBookingStatus == 'pending',
              onTap: () => notifier.selectBookingStatus('pending'),
            ),
            const SizedBox(width: 6),
            _FilterChip(
              label: 'Confirmed (${c.confirmed})',
              selected: state.selectedBookingStatus == 'confirmed',
              onTap: () => notifier.selectBookingStatus('confirmed'),
            ),
            const SizedBox(width: 6),
            _FilterChip(
              label: 'Waitlisted (${c.waitlisted})',
              selected: state.selectedBookingStatus == 'waitlisted',
              onTap: () => notifier.selectBookingStatus('waitlisted'),
            ),
            const SizedBox(width: 6),
            _FilterChip(
              label: 'Rejected (${c.rejected})',
              selected: state.selectedBookingStatus == 'rejected',
              onTap: () => notifier.selectBookingStatus('rejected'),
            ),
            const SizedBox(width: 6),
            _FilterChip(
              label: 'Cancelled (${c.cancelled})',
              selected: state.selectedBookingStatus == 'cancelled',
              onTap: () => notifier.selectBookingStatus('cancelled'),
            ),
          ],
        ),
      ),
    );

    if (state.bookings.isEmpty) {
      return Column(
        children: [
          filterBar,
          Expanded(
            child: _EmptyStateBox(
              icon: Icons.confirmation_number_outlined,
              message: state.selectedBookingStatus == 'all'
                  ? 'You have no scrim bookings yet.'
                  : 'No ${state.selectedBookingStatus} bookings found.',
              actionLabel: 'Browse Open Slots',
              onAction: () => notifier.selectTab(0),
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        filterBar,
        Expanded(
          child: ListView.builder(
            controller: _bookingsScrollCtrl,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount:
                state.bookings.length + (state.isLoadingMoreBookings ? 1 : 0),
            itemBuilder: (_, i) {
              if (i >= state.bookings.length) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                );
              }
              final b = state.bookings[i];
              final isConfirmed = b.status == 'confirmed';
              final isCancelled =
                  b.status == 'cancelled' || b.status == 'rejected';
              final color = isConfirmed
                  ? AppColors.success
                  : (isCancelled ? AppColors.error : AppColors.warning);
              final timeStr = PlayerScrimFormatters.timeRange(
                b.slotStartTime ?? b.startsAt,
                b.slotEndTime ?? b.endsAt,
              );

              return Container(
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.cardBackground,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(
                    color: isConfirmed
                        ? AppColors.success.withValues(alpha: 0.35)
                        : AppColors.cardBorder,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (b.slot != null) ...[
                          Container(
                            width: 38,
                            height: 38,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                              border: Border.all(
                                color: AppColors.primary.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Text(
                              '#${b.slot}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                b.seriesName ?? 'Scrim Booking',
                                style: AppTextStyles.titleMedium.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (b.teamName != null)
                                Text(
                                  [
                                    b.teamName!,
                                    if (b.teamShortName != null &&
                                        b.teamShortName!.isNotEmpty)
                                      '[${b.teamShortName!.toUpperCase()}]',
                                  ].join(' '),
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        PlayerScrimPill(
                          label: b.status.toUpperCase(),
                          color: color,
                          showDot: isConfirmed,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (b.slotLabel != null)
                          PlayerScrimChip(
                            icon: Icons.layers_outlined,
                            label: b.slotLabel!,
                            color: AppColors.primary,
                          ),
                        if (timeStr.isNotEmpty)
                          PlayerScrimChip(
                            icon: Icons.access_time_rounded,
                            label: timeStr,
                            color: AppColors.accent,
                          ),
                        if (b.sessionDate != null)
                          PlayerScrimChip(
                            icon: Icons.calendar_today_rounded,
                            label:
                                PlayerScrimFormatters.chipDate(b.sessionDate!),
                          ),
                        GestureDetector(
                          onTap: () {
                            Clipboard.setData(
                              ClipboardData(text: b.referenceCode),
                            );
                            _snack('Reference code copied');
                          },
                          child: PlayerScrimChip(
                            icon: Icons.copy_rounded,
                            label: b.referenceCode,
                          ),
                        ),
                      ],
                    ),
                    if (b.rejectionReason != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        child: Text(
                          'Reason: ${b.rejectionReason}',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.error,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm + 2),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        if ((b.hasPublishedRoom || b.hasMatches) &&
                            b.sessionId != null)
                          OutlinedButton.icon(
                            onPressed: () => showPlayerScrimRoomSheet(
                              context,
                              ref: ref,
                              sessionId: b.sessionId!,
                              seriesName: b.seriesName,
                              slotLabel: b.slotLabel,
                            ),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(
                                color: (b.hasPublishedRoom
                                        ? AppColors.success
                                        : AppColors.accent)
                                    .withValues(alpha: 0.55),
                              ),
                            ),
                            icon: Icon(
                              b.hasPublishedRoom
                                  ? Icons.vpn_key_rounded
                                  : Icons.upload_file_rounded,
                              size: 16,
                              color: b.hasPublishedRoom
                                  ? AppColors.success
                                  : AppColors.accent,
                            ),
                            label: Text(
                              b.hasPublishedRoom
                                  ? 'Room & Proofs'
                                  : 'Matches / Proof',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        if (b.hasStandings && b.sessionId != null)
                          OutlinedButton.icon(
                            onPressed: () => showPlayerScrimStandingsSheet(
                              context,
                              ref: ref,
                              sessionId: b.sessionId!,
                              title:
                                  '${b.slotLabel ?? b.seriesName ?? 'Slot'} Standings',
                            ),
                            icon: const Icon(
                              Icons.leaderboard_rounded,
                              size: 16,
                              color: AppColors.primary,
                            ),
                            label: const Text(
                              'Standings',
                              style: AppTextStyles.bodySmall,
                            ),
                          ),
                        if (b.seriesId != null)
                          TextButton(
                            onPressed: () => _openSeriesDetail(
                              b.seriesId!,
                              name: b.seriesName,
                            ),
                            child: const Text('Series Info'),
                          ),
                        if (!isConfirmed && !isCancelled)
                          TextButton(
                            onPressed: state.isMutating
                                ? null
                                : () async {
                                    final (ok, msg) = await ref
                                        .read(
                                          playerScrimControllerProvider.notifier,
                                        )
                                        .cancelBooking(b.id);
                                    if (!mounted) return;
                                    _snack(msg, isError: !ok);
                                  },
                            child: Text(
                              'Cancel',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.error,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSeriesTab(PlayerScrimState state) {
    final header = _buildSearchAndGames(state, showDates: false);
    final notifier = ref.read(playerScrimControllerProvider.notifier);

    if (state.series.isEmpty) {
      return Column(
        children: [
          header,
          Expanded(
            child: _EmptyStateBox(
              icon: Icons.bolt_rounded,
              message: 'No active scrim series match your filters.',
              actionLabel: 'Reset Filters',
              onAction: () {
                _searchCtrl.clear();
                notifier.clearFilters();
              },
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        header,
        Expanded(
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: state.series.length,
            itemBuilder: (_, i) {
              final s = state.series[i];
              return Container(
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.cardBackground,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  child: InkWell(
                    onTap: () => _openSeriesDetail(s.id, name: s.name),
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  s.name,
                                  style: AppTextStyles.titleMedium.copyWith(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              if (s.openSessionsCount > 0) ...[
                                PlayerScrimPill(
                                  label: '${s.openSessionsCount} OPEN',
                                  color: AppColors.primary,
                                  showDot: true,
                                ),
                                const SizedBox(width: 6),
                              ],
                              if (s.autoConfirm)
                                const PlayerScrimPill(
                                  label: 'AUTO',
                                  color: AppColors.success,
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              if (s.gameName != null)
                                PlayerScrimChip(
                                  icon: Icons.sports_esports_outlined,
                                  label: s.gameName!,
                                ),
                              if (s.mode != null)
                                PlayerScrimChip(
                                  icon: Icons.groups_outlined,
                                  label: s.mode!.toUpperCase(),
                                  color: AppColors.accent,
                                ),
                              PlayerScrimChip(
                                icon: Icons.calendar_today_rounded,
                                label: PlayerScrimFormatters.daysSummary(
                                  s.daysOfWeek,
                                ),
                              ),
                              if (s.organizerName != null)
                                PlayerScrimChip(
                                  icon: Icons.verified_outlined,
                                  label: s.organizerName!,
                                ),
                            ],
                          ),
                          if (s.slots.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.sm),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: s.slots.map((sl) {
                                final tr = PlayerScrimFormatters.timeRange(
                                  sl.startTime,
                                  sl.endTime,
                                );
                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius:
                                        BorderRadius.circular(AppRadius.sm),
                                    border:
                                        Border.all(color: AppColors.divider),
                                  ),
                                  child: Text(
                                    '${sl.label}${tr.isNotEmpty ? ' • $tr' : ''} (${sl.capacity})',
                                    style: AppTextStyles.bodySmall.copyWith(
                                      color: AppColors.textPrimary,
                                      fontSize: 11,
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.sm + 2),
                          Row(
                            children: [
                              Text(
                                '${s.matchesPerSession} matches/slot',
                                style: AppTextStyles.bodySmall,
                              ),
                              const Spacer(),
                              TextButton.icon(
                                onPressed: () =>
                                    notifier.filterBySeries(s.id),
                                icon: const Icon(
                                  Icons.flash_on_rounded,
                                  size: 15,
                                  color: AppColors.primary,
                                ),
                                label: const Text('Open Slots'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.18)
              : AppColors.cardBackground,
          borderRadius: BorderRadius.circular(AppRadius.full),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.cardBorder,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(
            color: selected ? AppColors.primary : AppColors.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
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
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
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

class _EmptyStateBox extends StatelessWidget {
  const _EmptyStateBox({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.xl),
      children: [
        const SizedBox(height: AppSpacing.xl),
        Container(
          padding: const EdgeInsets.all(AppSpacing.xl),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            children: [
              Icon(icon, size: 38, color: AppColors.primary),
              const SizedBox(height: AppSpacing.md),
              Text(
                message,
                style: AppTextStyles.bodyMedium,
                textAlign: TextAlign.center,
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: AppSpacing.md),
                ElevatedButton(
                  onPressed: onAction,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.textPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                  ),
                  child: Text(actionLabel!),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
