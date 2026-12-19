import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/player_scrim_entity.dart';
import '../controller/player_scrim_controller.dart';
import '../widgets/scrim_booking_sheet.dart';

class PlayerScrimsPage extends ConsumerStatefulWidget {
  const PlayerScrimsPage({super.key});

  @override
  ConsumerState<PlayerScrimsPage> createState() => _PlayerScrimsPageState();
}

class _PlayerScrimsPageState extends ConsumerState<PlayerScrimsPage> {
  final _sessionsScrollCtrl = ScrollController();
  final _bookingsScrollCtrl = ScrollController();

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
    if (_sessionsScrollCtrl.position.pixels >=
        _sessionsScrollCtrl.position.maxScrollExtent - 200) {
      ref.read(playerScrimControllerProvider.notifier).loadMoreSessions();
    }
  }

  void _onBookingsScroll() {
    if (_bookingsScrollCtrl.position.pixels >=
        _bookingsScrollCtrl.position.maxScrollExtent - 200) {
      ref.read(playerScrimControllerProvider.notifier).loadMoreBookings();
    }
  }

  String _fmtDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _pickDate(String? current) async {
    final now = DateTime.now();
    final initial = current != null
        ? (DateTime.tryParse(current) ?? now)
        : now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(now) ? now : initial,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 90)),
    );
    if (picked == null || !mounted) return;
    ref
        .read(playerScrimControllerProvider.notifier)
        .selectDate(_fmtDate(picked));
  }

  @override
  void dispose() {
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

  Future<void> _showBookSheet(ScrimSessionEntity session) async {
    final result = await showScrimBookingSheet(
      context,
      ref: ref,
      session: session,
    );
    if (!mounted || result == null) return;
    final (ok, msg) = result;
    _snack(msg, isError: !ok);
  }

  Future<void> _showStandingsSheet(int sessionId) async {
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          bottomSafe + AppSpacing.lg,
        ),
        child: FutureBuilder<List<ScrimStandingRowEntity>>(
          future: ref
              .read(playerScrimControllerProvider.notifier)
              .fetchStandings(sessionId),
          builder: (_, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const SizedBox(
                height: 160,
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              );
            }
            final rows = snap.data ?? const [];
            if (rows.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: Text(
                  'No standings published yet.',
                  style: AppTextStyles.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              );
            }
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Session Standings',
                  style: AppTextStyles.titleMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 360),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: rows.length,
                    separatorBuilder: (_, __) =>
                        const Divider(color: AppColors.divider, height: 1),
                    itemBuilder: (_, i) {
                      final r = rows[i];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Text(
                          '#${r.rank}',
                          style: AppTextStyles.titleMedium.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                        title: Text(
                          r.teamName ?? 'Team',
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          '${r.kills} kills • ${r.wins} wins',
                          style: AppTextStyles.bodySmall,
                        ),
                        trailing: Text(
                          '${r.points} pts',
                          style: AppTextStyles.titleMedium,
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _showRoomSheet(int sessionId) async {
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          bottomSafe + AppSpacing.lg,
        ),
        child: FutureBuilder<List<ScrimRoomMatchEntity>>(
          future: ref
              .read(playerScrimControllerProvider.notifier)
              .fetchRoom(sessionId),
          builder: (_, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const SizedBox(
                height: 160,
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              );
            }
            if (snap.hasError) {
              return const Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: Text(
                  'Room credentials are only available to confirmed teams.',
                  style: AppTextStyles.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              );
            }
            final rooms = snap.data ?? const [];
            if (rooms.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: Text(
                  'No room credentials published yet.',
                  style: AppTextStyles.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              );
            }
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Scrim Room Credentials',
                  style: AppTextStyles.titleMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                ...rooms.map(
                  (m) => Container(
                    margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          m.name ?? 'Match #${m.matchNumber ?? m.id}',
                          style: AppTextStyles.titleMedium,
                        ),
                        const SizedBox(height: 6),
                        if (m.roomPublished &&
                            (m.roomId != null || m.roomPassword != null))
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              if (m.roomId != null)
                                ActionChip(
                                  label: Text('ID: ${m.roomId}'),
                                  avatar: const Icon(
                                    Icons.copy_rounded,
                                    size: 14,
                                    color: AppColors.primary,
                                  ),
                                  onPressed: () {
                                    Clipboard.setData(
                                      ClipboardData(text: m.roomId!),
                                    );
                                    _snack('Room ID copied');
                                  },
                                ),
                              if (m.roomPassword != null)
                                ActionChip(
                                  label: Text('Pass: ${m.roomPassword}'),
                                  avatar: const Icon(
                                    Icons.copy_rounded,
                                    size: 14,
                                    color: AppColors.primary,
                                  ),
                                  onPressed: () {
                                    Clipboard.setData(
                                      ClipboardData(text: m.roomPassword!),
                                    );
                                    _snack('Password copied');
                                  },
                                ),
                            ],
                          )
                        else
                          const Text(
                            'Room not published yet.',
                            style: AppTextStyles.bodySmall,
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _showLookupSheet() async {
    final seriesList = ref.read(playerScrimControllerProvider).series;
    if (seriesList.isEmpty) {
      _snack('No scrim series loaded yet.', isError: true);
      return;
    }

    int selectedSeriesId = seriesList.first.id;
    final codeCtrl = TextEditingController();
    Map<String, dynamic>? result;
    String? error;
    bool loading = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final bottomInset = MediaQuery.viewInsetsOf(ctx).bottom;
          final bottomSafe = MediaQuery.viewPaddingOf(ctx).bottom;
          final bottomPad =
              (bottomInset > bottomSafe ? bottomInset : bottomSafe) +
                  AppSpacing.lg;

          final booking = result?['booking'] as Map<String, dynamic>?;
          final found = result?['found'] == true && booking != null;

          return Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              bottomPad,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Track Scrim Booking',
                  style: AppTextStyles.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                const Text(
                  'Enter the SX-XXXXXX reference code to check status.',
                  style: AppTextStyles.bodySmall,
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<int>(
                  value: selectedSeriesId,
                  dropdownColor: AppColors.cardBackground,
                  decoration: const InputDecoration(labelText: 'Scrim Series'),
                  items: seriesList
                      .map(
                        (s) => DropdownMenuItem(
                          value: s.id,
                          child: Text(
                            s.name,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.textPrimary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setSheetState(() => selectedSeriesId = v);
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: codeCtrl,
                  textCapitalization: TextCapitalization.characters,
                  style: AppTextStyles.titleMedium,
                  decoration: const InputDecoration(
                    hintText: 'e.g. SX-AB12CD',
                    prefixIcon: Icon(
                      Icons.confirmation_number_outlined,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                ElevatedButton(
                  onPressed: loading
                      ? null
                      : () async {
                          final code = codeCtrl.text.trim();
                          if (code.length < 4) {
                            setSheetState(
                              () => error = 'Enter a valid reference code.',
                            );
                            return;
                          }
                          setSheetState(() {
                            loading = true;
                            error = null;
                            result = null;
                          });
                          try {
                            final data = await ref
                                .read(playerScrimControllerProvider.notifier)
                                .lookupBooking(
                                  seriesId: selectedSeriesId,
                                  referenceCode: code,
                                );
                            setSheetState(() {
                              result = data;
                              loading = false;
                            });
                          } catch (_) {
                            setSheetState(() {
                              error = 'Lookup failed. Please try again.';
                              loading = false;
                            });
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                  ),
                  child: loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.textPrimary,
                          ),
                        )
                      : const Text(
                          'Check Status',
                          style: AppTextStyles.labelLarge,
                        ),
                ),
                if (error != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    error!,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.error,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
                if (result != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: found
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${booking['team_name'] ?? 'Squad'}',
                                style: AppTextStyles.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${booking['reference_code']} • ${(booking['status'] ?? '').toString().toUpperCase()}',
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (booking['session_date'] != null ||
                                  booking['session_label'] != null) ...[
                                const SizedBox(height: 2),
                                Text(
                                  [
                                    if (booking['session_date'] != null)
                                      booking['session_date'].toString(),
                                    if (booking['session_label'] != null)
                                      booking['session_label'].toString(),
                                  ].join(' • '),
                                  style: AppTextStyles.bodySmall,
                                ),
                              ],
                              if (booking['rejection_reason'] != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  'Reason: ${booking['rejection_reason']}',
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.error,
                                  ),
                                ),
                              ],
                            ],
                          )
                        : Text(
                            'No booking found for "${result?['query'] ?? ''}".',
                            style: AppTextStyles.bodySmall,
                            textAlign: TextAlign.center,
                          ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
    codeCtrl.dispose();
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
            onPressed: _showLookupSheet,
            tooltip: 'Track booking by code',
            icon: const Icon(
              Icons.search_rounded,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Container(
              color: AppColors.surface,
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Expanded(
                    child: _TabPill(
                      label: 'Sessions (${state.sessions.length})',
                      selected: state.selectedTab == 0,
                      onTap: () => notifier.selectTab(0),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs + 2),
                  Expanded(
                    child: _TabPill(
                      label: 'Bookings (${state.bookingCounts.all > 0 ? state.bookingCounts.all : state.bookings.length})',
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
              const Icon(Icons.error_outline_rounded,
                  color: AppColors.error, size: 48),
              const SizedBox(height: AppSpacing.md),
              Text(state.errorMessage!,
                  style: AppTextStyles.bodyMedium, textAlign: TextAlign.center),
              const SizedBox(height: AppSpacing.lg),
              ElevatedButton(
                onPressed: () =>
                    ref.read(playerScrimControllerProvider.notifier).fetchAll(
                          refresh: true,
                        ),
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary),
                child: const Text('Retry', style: AppTextStyles.labelLarge),
              ),
            ],
          ),
        ),
      );
    }

    return switch (state.selectedTab) {
      0 => _buildSessions(state),
      1 => _buildBookings(state),
      _ => _buildSeries(state),
    };
  }

  Widget _buildDateStrip(PlayerScrimState state) {
    final notifier = ref.read(playerScrimControllerProvider.notifier);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final days = List.generate(4, (i) => today.add(Duration(days: i)));
    final labels = ['Today', 'Tomorrow'];
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];

    return Container(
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
            ...List.generate(days.length, (i) {
              final d = days[i];
              final iso = _fmtDate(d);
              final label =
                  i < labels.length ? labels[i] : '${d.day} ${months[d.month - 1]}';
              return Padding(
                padding: const EdgeInsets.only(right: AppSpacing.xs + 2),
                child: _DateChip(
                  label: label,
                  selected: state.selectedDate == iso,
                  onTap: () => notifier.selectDate(iso),
                ),
              );
            }),
            if (state.selectedDate != null &&
                !days.any((d) => _fmtDate(d) == state.selectedDate))
              Padding(
                padding: const EdgeInsets.only(right: AppSpacing.xs + 2),
                child: _DateChip(
                  label: state.selectedDate!,
                  selected: true,
                  onTap: () => _pickDate(state.selectedDate),
                ),
              ),
            IconButton(
              onPressed: () => _pickDate(state.selectedDate),
              tooltip: 'Pick a date',
              style: IconButton.styleFrom(
                backgroundColor: AppColors.cardBackground,
                side: const BorderSide(color: AppColors.divider),
              ),
              icon: const Icon(
                Icons.calendar_month_rounded,
                size: 18,
                color: AppColors.primary,
              ),
            ),
            if (state.selectedSeriesId != null) ...[
              const SizedBox(width: AppSpacing.xs + 2),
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
                backgroundColor: AppColors.primary.withValues(alpha: 0.14),
                side: BorderSide(
                  color: AppColors.primary.withValues(alpha: 0.4),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSessions(PlayerScrimState state) {
    final header = _buildDateStrip(state);
    if (state.sessions.isEmpty) {
      return Column(
        children: [
          header,
          const Expanded(
            child: _EmptyList('No scrim sessions found for this date.'),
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
                      : (s.isBookable
                          ? AppColors.success
                          : AppColors.warning));

              return Container(
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.cardBackground,
                  borderRadius: BorderRadius.circular(AppRadius.md),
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
                          child: Text(
                            s.seriesName ?? 'Scrim Session',
                            style: AppTextStyles.titleMedium,
                          ),
                        ),
                        _Tag(label: tagLabel, color: tagColor),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [
                        if (s.gameName != null) s.gameName!,
                        if (s.sessionDate != null) s.sessionDate!,
                        if (s.slotLabel != null) s.slotLabel!,
                      ].join(' • '),
                      style: AppTextStyles.bodySmall,
                    ),
                    if (hasBooked) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Booked: ${myBooking.teamName ?? 'Your squad'} • ${myBooking.referenceCode}',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: tagColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    SizedBox(
                      width: double.infinity,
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
                                  ? 'Session Full'
                                  : (s.isBookable
                                      ? 'Book Slot'
                                      : 'Booking Opens Soon')),
                          style: AppTextStyles.labelLarge,
                        ),
                      ),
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

  Widget _buildBookings(PlayerScrimState state) {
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
            _DateChip(
              label: 'All (${c.all})',
              selected: state.selectedBookingStatus == 'all',
              onTap: () => notifier.selectBookingStatus('all'),
            ),
            const SizedBox(width: AppSpacing.xs + 2),
            _DateChip(
              label: 'Pending (${c.pending})',
              selected: state.selectedBookingStatus == 'pending',
              onTap: () => notifier.selectBookingStatus('pending'),
            ),
            const SizedBox(width: AppSpacing.xs + 2),
            _DateChip(
              label: 'Confirmed (${c.confirmed})',
              selected: state.selectedBookingStatus == 'confirmed',
              onTap: () => notifier.selectBookingStatus('confirmed'),
            ),
            const SizedBox(width: AppSpacing.xs + 2),
            _DateChip(
              label: 'Rejected (${c.rejected})',
              selected: state.selectedBookingStatus == 'rejected',
              onTap: () => notifier.selectBookingStatus('rejected'),
            ),
            const SizedBox(width: AppSpacing.xs + 2),
            _DateChip(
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
            child: _EmptyList(
              state.selectedBookingStatus == 'all'
                  ? 'You have no scrim bookings yet.'
                  : 'No ${state.selectedBookingStatus} bookings found.',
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
      itemCount: state.bookings.length + (state.isLoadingMoreBookings ? 1 : 0),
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
        final isCancelled = b.status == 'cancelled' || b.status == 'rejected';
        final color = isConfirmed
            ? AppColors.success
            : (isCancelled ? AppColors.error : AppColors.warning);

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
                  Expanded(
                    child: Text(
                      b.seriesName ?? 'Scrim Booking',
                      style: AppTextStyles.titleMedium,
                    ),
                  ),
                  _Tag(label: b.status.toUpperCase(), color: color),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                [
                  if (b.teamName != null) b.teamName!,
                  if (b.sessionDate != null) b.sessionDate!,
                  if (b.slotLabel != null) b.slotLabel!,
                ].join(' • '),
                style: AppTextStyles.bodySmall,
              ),
              const SizedBox(height: 6),
              GestureDetector(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: b.referenceCode));
                  _snack('Reference code copied');
                },
                child: Text(
                  'Ref: ${b.referenceCode}',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (b.rejectionReason != null) ...[
                const SizedBox(height: 4),
                Text(
                  'Reason: ${b.rejectionReason}',
                  style:
                      AppTextStyles.bodySmall.copyWith(color: AppColors.error),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  if (b.hasPublishedRoom && b.sessionId != null)
                    OutlinedButton.icon(
                      onPressed: () => _showRoomSheet(b.sessionId!),
                      icon: const Icon(Icons.vpn_key_rounded,
                          size: 16, color: AppColors.success),
                      label: const Text('Room Info',
                          style: AppTextStyles.bodySmall),
                    ),
                  if (b.hasStandings && b.sessionId != null)
                    OutlinedButton.icon(
                      onPressed: () => _showStandingsSheet(b.sessionId!),
                      icon: const Icon(Icons.leaderboard_rounded,
                          size: 16, color: AppColors.primary),
                      label: const Text('Standings',
                          style: AppTextStyles.bodySmall),
                    ),
                  if (!isConfirmed && !isCancelled)
                    TextButton(
                      onPressed: state.isMutating
                          ? null
                          : () async {
                              final (ok, msg) = await ref
                                  .read(playerScrimControllerProvider.notifier)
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

  Widget _buildSeries(PlayerScrimState state) {
    if (state.series.isEmpty) {
      return const _EmptyList('No active scrim series right now.');
    }
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: state.series.length,
      itemBuilder: (_, i) {
        final s = state.series[i];
        return GestureDetector(
          onTap: () => ref
              .read(playerScrimControllerProvider.notifier)
              .filterBySeries(s.id),
          child: Container(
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
                  Expanded(
                    child: Text(s.name, style: AppTextStyles.titleMedium),
                  ),
                  if (s.openSessionsCount > 0) ...[
                    _Tag(
                      label: '${s.openSessionsCount} OPEN',
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                  ],
                  if (s.autoConfirm)
                    const _Tag(label: 'AUTO-CONFIRM', color: AppColors.success),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                [
                  if (s.gameName != null) s.gameName!,
                  if (s.mode != null) s.mode!.toUpperCase(),
                  '${s.matchesPerSession} matches/session',
                ].join(' • '),
                style: AppTextStyles.bodySmall,
              ),
              if (s.slots.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: s.slots
                      .map(
                        (sl) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                            border: Border.all(color: AppColors.divider),
                          ),
                          child: Text(
                            '${sl.label} (${sl.capacity} teams)',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textPrimary,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
            ],
          ),
          ),
        );
      },
    );
  }
}

class _DateChip extends StatelessWidget {
  const _DateChip({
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.18)
              : AppColors.cardBackground,
          borderRadius: BorderRadius.circular(AppRadius.full),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.cardBorder,
            width: selected ? 1.5 : 1,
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

class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

class _EmptyList extends StatelessWidget {
  const _EmptyList(this.message);
  final String message;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.xl),
      children: [
        const SizedBox(height: AppSpacing.xxl),
        Text(
          message,
          style: AppTextStyles.bodyMedium,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
