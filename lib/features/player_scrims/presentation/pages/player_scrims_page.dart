import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/player_scrim_entity.dart';
import '../controller/player_scrim_controller.dart';

class PlayerScrimsPage extends ConsumerStatefulWidget {
  const PlayerScrimsPage({super.key});

  @override
  ConsumerState<PlayerScrimsPage> createState() => _PlayerScrimsPageState();
}

class _PlayerScrimsPageState extends ConsumerState<PlayerScrimsPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(playerScrimControllerProvider.notifier).fetchAll(),
    );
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
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;
    try {
      final overview =
          await ref.read(playerSquadRepositoryProvider).getSquadsOverview();
      if (!mounted) return;
      if (overview.teams.isEmpty) {
        _snack(
          'You need a tournament team first before booking a scrim.',
          isError: true,
        );
        return;
      }

      await showModalBottomSheet<void>(
        context: context,
        backgroundColor: AppColors.cardBackground,
        shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
        ),
        builder: (ctx) => Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            bottomSafe + AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Book ${session.seriesName ?? 'Scrim'}',
                style: AppTextStyles.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'Select which team will play this session:',
                style: AppTextStyles.bodySmall,
              ),
              const SizedBox(height: AppSpacing.md),
              ...overview.teams.map(
                (t) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.groups_rounded,
                    color: AppColors.primary,
                  ),
                  title: Text(t.name, style: AppTextStyles.titleMedium),
                  subtitle: Text(
                    '${t.memberCount} member(s)',
                    style: AppTextStyles.bodySmall,
                  ),
                  onTap: () async {
                    Navigator.of(ctx).pop();
                    final (ok, msg) = await ref
                        .read(playerScrimControllerProvider.notifier)
                        .book(sessionId: session.id, teamId: t.id);
                    if (!mounted) return;
                    _snack(msg, isError: !ok);
                  },
                ),
              ),
            ],
          ),
        ),
      );
    } catch (_) {
      if (mounted) _snack('Could not load your teams.', isError: true);
    }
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
                      label: 'Bookings (${state.bookings.length})',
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

  Widget _buildSessions(PlayerScrimState state) {
    if (state.sessions.isEmpty) {
      return const _EmptyList('No open scrim sessions right now.');
    }
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: state.sessions.length,
      itemBuilder: (_, i) {
        final s = state.sessions[i];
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
                      s.seriesName ?? 'Scrim Session',
                      style: AppTextStyles.titleMedium,
                    ),
                  ),
                  _Tag(
                    label: s.isFull ? 'FULL' : '${s.spotsLeft} LEFT',
                    color: s.isFull ? AppColors.error : AppColors.success,
                  ),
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
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: s.isFull || state.isMutating
                      ? null
                      : () => _showBookSheet(s),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                  ),
                  child: Text(
                    s.isFull ? 'Session Full' : 'Book Slot',
                    style: AppTextStyles.labelLarge,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBookings(PlayerScrimState state) {
    if (state.bookings.isEmpty) {
      return const _EmptyList('You have no scrim bookings yet.');
    }
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: state.bookings.length,
      itemBuilder: (_, i) {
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
                  if (!isCancelled)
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
                    child: Text(s.name, style: AppTextStyles.titleMedium),
                  ),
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
        );
      },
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
