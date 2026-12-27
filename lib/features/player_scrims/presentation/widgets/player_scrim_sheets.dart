import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/player_scrim_entity.dart';
import '../controller/player_scrim_controller.dart';

void _showSnack(BuildContext context, String msg, {bool isError = false}) {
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

// ============================================================================
// SHARED UI PIECES
// ============================================================================

class PlayerScrimPill extends StatelessWidget {
  const PlayerScrimPill({
    super.key,
    required this.label,
    required this.color,
    this.showDot = false,
  });

  final String label;
  final Color color;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: color.withValues(alpha: 0.38)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: color,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}

class PlayerScrimChip extends StatelessWidget {
  const PlayerScrimChip({
    super.key,
    required this.icon,
    required this.label,
    this.color,
  });

  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: c.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: c),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmall.copyWith(
                color: c,
                fontWeight: FontWeight.w700,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PlayerScrimStandingsTable extends StatelessWidget {
  const PlayerScrimStandingsTable({super.key, required this.rows});

  final List<ScrimStandingRowEntity> rows;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (rows.length >= 3) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: _PodiumTile(
                  row: rows[1],
                  color: const Color(0xFFC0C0C0),
                  height: 82,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _PodiumTile(
                  row: rows[0],
                  color: const Color(0xFFFFD700),
                  height: 98,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _PodiumTile(
                  row: rows[2],
                  color: const Color(0xFFCD7F32),
                  height: 74,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        Container(
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                child: Row(
                  children: [
                    SizedBox(
                      width: 30,
                      child: Text('#', style: AppTextStyles.bodySmall),
                    ),
                    Expanded(
                      child: Text('TEAM', style: AppTextStyles.bodySmall),
                    ),
                    SizedBox(
                      width: 28,
                      child: Text(
                        'M',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodySmall,
                      ),
                    ),
                    SizedBox(
                      width: 28,
                      child: Text(
                        'W',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodySmall,
                      ),
                    ),
                    SizedBox(
                      width: 32,
                      child: Text(
                        'K',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodySmall,
                      ),
                    ),
                    SizedBox(
                      width: 42,
                      child: Text(
                        'PTS',
                        textAlign: TextAlign.right,
                        style: AppTextStyles.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(color: AppColors.divider, height: 1),
              ...rows.asMap().entries.map((entry) {
                final idx = entry.key;
                final r = entry.value;
                final rank = r.rank > 0 ? r.rank : idx + 1;
                final rankColor = switch (rank) {
                  1 => const Color(0xFFFFD700),
                  2 => const Color(0xFFC0C0C0),
                  3 => const Color(0xFFCD7F32),
                  _ => AppColors.textSecondary,
                };
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 30,
                            child: Text(
                              '#$rank',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: rankColor,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  r.teamName ?? 'Team',
                                  style: AppTextStyles.bodyMedium.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (r.placementPoints > 0 || r.killPoints > 0)
                                  Text(
                                    'POS ${r.placementPoints} • KP ${r.killPoints}',
                                    style: AppTextStyles.bodySmall.copyWith(
                                      fontSize: 10,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          SizedBox(
                            width: 28,
                            child: Text(
                              '${r.matches}',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.bodySmall,
                            ),
                          ),
                          SizedBox(
                            width: 28,
                            child: Text(
                              '${r.wins}',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 32,
                            child: Text(
                              '${r.kills}',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 42,
                            child: Text(
                              '${r.points}',
                              textAlign: TextAlign.right,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (idx < rows.length - 1)
                      const Divider(color: AppColors.divider, height: 1),
                  ],
                );
              }),
            ],
          ),
        ),
      ],
    );
  }
}

class _PodiumTile extends StatelessWidget {
  const _PodiumTile({
    required this.row,
    required this.color,
    required this.height,
  });

  final ScrimStandingRowEntity row;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: color.withValues(alpha: 0.5), width: 1.2),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '#${row.rank}',
            style: TextStyle(
              fontSize: row.rank == 1 ? 15 : 13,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            row.teamName ?? 'Team',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${row.points} pts',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.only(top: 10),
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: AppColors.cardBorder,
          borderRadius: BorderRadius.circular(AppRadius.full),
        ),
      ),
    );
  }
}

// ============================================================================
// 1. SLOT STANDINGS SHEET
// ============================================================================

Future<void> showPlayerScrimStandingsSheet(
  BuildContext context, {
  required WidgetRef ref,
  required int sessionId,
  String title = 'Lobby Standings',
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.85,
      child: _SlotStandingsBody(sessionId: sessionId, title: title),
    ),
  );
}

class _SlotStandingsBody extends ConsumerStatefulWidget {
  const _SlotStandingsBody({required this.sessionId, required this.title});

  final int sessionId;
  final String title;

  @override
  ConsumerState<_SlotStandingsBody> createState() => _SlotStandingsBodyState();
}

class _SlotStandingsBodyState extends ConsumerState<_SlotStandingsBody> {
  List<ScrimStandingRowEntity> _rows = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rows = await ref
          .read(playerScrimControllerProvider.notifier)
          .fetchStandings(widget.sessionId);
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load lobby standings.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;
    return Column(
      children: [
        const _SheetHandle(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 10),
          child: Row(
            children: [
              const Icon(Icons.leaderboard_rounded, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.title,
                  style: AppTextStyles.titleMedium,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded, size: 20),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
        ),
        const Divider(color: AppColors.divider, height: 1),
        Expanded(
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                )
              : _error != null
                  ? Center(
                      child: Text(
                        _error!,
                        style: AppTextStyles.bodyMedium
                            .copyWith(color: AppColors.error),
                      ),
                    )
                  : _rows.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(AppSpacing.xl),
                            child: Text(
                              'No standings published for this lobby yet.',
                              style: AppTextStyles.bodyMedium,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : ListView(
                          padding: EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            AppSpacing.md,
                            AppSpacing.md,
                            bottomSafe + AppSpacing.lg,
                          ),
                          children: [PlayerScrimStandingsTable(rows: _rows)],
                        ),
        ),
      ],
    );
  }
}

// ============================================================================
// 2. ROOM CREDENTIALS & MATCH PROOF ENTRY SHEET
// ============================================================================

Future<void> showPlayerScrimRoomSheet(
  BuildContext context, {
  required WidgetRef ref,
  required int sessionId,
  String? seriesName,
  String? slotLabel,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.85,
      child: _RoomSheetBody(
        sessionId: sessionId,
        seriesName: seriesName,
        slotLabel: slotLabel,
      ),
    ),
  );
}

class _RoomSheetBody extends ConsumerStatefulWidget {
  const _RoomSheetBody({
    required this.sessionId,
    this.seriesName,
    this.slotLabel,
  });

  final int sessionId;
  final String? seriesName;
  final String? slotLabel;

  @override
  ConsumerState<_RoomSheetBody> createState() => _RoomSheetBodyState();
}

class _RoomSheetBodyState extends ConsumerState<_RoomSheetBody> {
  ScrimRoomResponseEntity? _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await ref
          .read(playerScrimControllerProvider.notifier)
          .fetchRoom(widget.sessionId);
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Room credentials are only available to confirmed teams.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;
    final roomData = _data;

    return Column(
      children: [
        const _SheetHandle(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 10),
          child: Row(
            children: [
              const Icon(Icons.vpn_key_rounded, color: AppColors.success),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Room Credentials & Matches',
                      style: AppTextStyles.titleMedium,
                    ),
                    if (widget.seriesName != null || widget.slotLabel != null)
                      Text(
                        [
                          if (widget.seriesName != null) widget.seriesName!,
                          if (widget.slotLabel != null) widget.slotLabel!,
                        ].join(' • '),
                        style: AppTextStyles.bodySmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded, size: 20),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
        ),
        const Divider(color: AppColors.divider, height: 1),
        Expanded(
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                )
              : _error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        child: Text(
                          _error!,
                          style: AppTextStyles.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : (roomData == null || roomData.matches.isEmpty)
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(AppSpacing.xl),
                            child: Text(
                              'No matches or room credentials published yet.',
                              style: AppTextStyles.bodyMedium,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : ListView(
                          padding: EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            AppSpacing.md,
                            AppSpacing.md,
                            bottomSafe + AppSpacing.lg,
                          ),
                          children: [
                            if (roomData.slot != null ||
                                roomData.teamName != null)
                              Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.primary
                                      .withValues(alpha: 0.12),
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.md),
                                  border: Border.all(
                                    color: AppColors.primary
                                        .withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    if (roomData.slot != null)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary,
                                          borderRadius: BorderRadius.circular(
                                            AppRadius.sm,
                                          ),
                                        ),
                                        child: Text(
                                          'SLOT #${roomData.slot}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w900,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        roomData.teamName ?? 'Your Squad',
                                        style:
                                            AppTextStyles.titleMedium.copyWith(
                                          fontSize: 15,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ...roomData.matches.map((m) {
                              final title =
                                  m.name ?? 'Match #${m.matchNumber ?? m.id}';
                              final copyAll = [
                                '🎮 ${widget.seriesName ?? 'TournaX Scrims'}',
                                'Match: $title${m.map != null ? ' (${m.map})' : ''}',
                                if (roomData.slot != null)
                                  'Slot: #${roomData.slot}',
                                if (m.roomId != null) 'Room ID: ${m.roomId}',
                                if (m.roomPassword != null)
                                  'Password: ${m.roomPassword}',
                              ].join('\n');

                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: AppColors.cardBackground,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.md),
                                  border: Border.all(
                                    color: m.roomPublished
                                        ? AppColors.success
                                            .withValues(alpha: 0.45)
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
                                            title,
                                            style: AppTextStyles.titleMedium
                                                .copyWith(fontSize: 15),
                                          ),
                                        ),
                                        PlayerScrimPill(
                                          label: m.roomPublished
                                              ? 'ROOM LIVE'
                                              : 'WAITING',
                                          color: m.roomPublished
                                              ? AppColors.success
                                              : AppColors.textSecondary,
                                          showDot: m.roomPublished,
                                        ),
                                      ],
                                    ),
                                    if (m.status != null ||
                                        m.map != null ||
                                        m.scheduledAt != null ||
                                        m.roomPublishedAt != null) ...[
                                      const SizedBox(height: 6),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 6,
                                        children: [
                                          if (m.status != null &&
                                              m.status!.isNotEmpty)
                                            PlayerScrimChip(
                                              icon: Icons.flag_outlined,
                                              label: m.status!.toUpperCase(),
                                              color: m.status!.toLowerCase() ==
                                                      'live'
                                                  ? AppColors.liveStatus
                                                  : (m.status!.toLowerCase() ==
                                                          'completed'
                                                      ? AppColors.success
                                                      : AppColors
                                                          .upcomingStatus),
                                            ),
                                          if (m.map != null &&
                                              m.map!.isNotEmpty)
                                            PlayerScrimChip(
                                              icon: Icons.map_outlined,
                                              label: m.map!,
                                              color: AppColors.accent,
                                            ),
                                          if (m.scheduledAt != null)
                                            PlayerScrimChip(
                                              icon: Icons.schedule_rounded,
                                              label: PlayerScrimFormatters
                                                  .dateTimeShort(m.scheduledAt),
                                            ),
                                          if (m.roomPublishedAt != null)
                                            PlayerScrimChip(
                                              icon: Icons.campaign_rounded,
                                              label:
                                                  'Sent ${PlayerScrimFormatters.dateTimeShort(m.roomPublishedAt)}',
                                              color: AppColors.success,
                                            ),
                                        ],
                                      ),
                                    ],
                                    const SizedBox(height: 10),
                                    if (m.roomPublished &&
                                        (m.roomId != null ||
                                            m.roomPassword != null)) ...[
                                      Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: AppColors.surface,
                                          borderRadius: BorderRadius.circular(
                                            AppRadius.sm,
                                          ),
                                          border: Border.all(
                                            color: AppColors.divider,
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Wrap(
                                              spacing: 8,
                                              runSpacing: 6,
                                              children: [
                                                if (m.roomId != null)
                                                  ActionChip(
                                                    label: Text(
                                                      'ID: ${m.roomId}',
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                    avatar: const Icon(
                                                      Icons.copy_rounded,
                                                      size: 14,
                                                      color: AppColors.primary,
                                                    ),
                                                    onPressed: () {
                                                      Clipboard.setData(
                                                        ClipboardData(
                                                          text: m.roomId!,
                                                        ),
                                                      );
                                                      _showSnack(
                                                        context,
                                                        'Room ID copied',
                                                      );
                                                    },
                                                  ),
                                                if (m.roomPassword != null)
                                                  ActionChip(
                                                    label: Text(
                                                      'Pass: ${m.roomPassword}',
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                    avatar: const Icon(
                                                      Icons.copy_rounded,
                                                      size: 14,
                                                      color: AppColors.accent,
                                                    ),
                                                    onPressed: () {
                                                      Clipboard.setData(
                                                        ClipboardData(
                                                          text: m.roomPassword!,
                                                        ),
                                                      );
                                                      _showSnack(
                                                        context,
                                                        'Password copied',
                                                      );
                                                    },
                                                  ),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            Align(
                                              alignment: Alignment.centerRight,
                                              child: TextButton.icon(
                                                onPressed: () {
                                                  Clipboard.setData(
                                                    ClipboardData(
                                                      text: copyAll,
                                                    ),
                                                  );
                                                  _showSnack(
                                                    context,
                                                    'Room message copied for squad!',
                                                  );
                                                },
                                                icon: const Icon(
                                                  Icons.copy_all_rounded,
                                                  size: 16,
                                                  color: AppColors.primary,
                                                ),
                                                label: const Text('Copy All'),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ] else
                                      const Text(
                                        'Room credentials not published yet. Check back closer to match start.',
                                        style: AppTextStyles.bodySmall,
                                      ),
                                    if (roomData.teamId != null) ...[
                                      const SizedBox(height: 10),
                                      OutlinedButton.icon(
                                        onPressed: () =>
                                            showPlayerScrimProofSheet(
                                          context,
                                          match: m,
                                          teamId: roomData.teamId!,
                                          teamName:
                                              roomData.teamName ?? 'Your Squad',
                                        ),
                                        style: OutlinedButton.styleFrom(
                                          side: BorderSide(
                                            color: AppColors.accent
                                                .withValues(alpha: 0.55),
                                          ),
                                        ),
                                        icon: const Icon(
                                          Icons.upload_file_rounded,
                                          size: 16,
                                          color: AppColors.accent,
                                        ),
                                        label: Text(
                                          'Submit Proof / Dispute',
                                          style:
                                              AppTextStyles.bodySmall.copyWith(
                                            color: AppColors.accent,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
        ),
      ],
    );
  }
}

// ============================================================================
// 3. SUBMIT MATCH PROOF / DISPUTE SHEET
// ============================================================================

Future<void> showPlayerScrimProofSheet(
  BuildContext context, {
  required ScrimRoomMatchEntity match,
  required int teamId,
  required String teamName,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.88,
      child: _ProofSheetBody(
        match: match,
        teamId: teamId,
        teamName: teamName,
      ),
    ),
  );
}

class _ProofSheetBody extends ConsumerStatefulWidget {
  const _ProofSheetBody({
    required this.match,
    required this.teamId,
    required this.teamName,
  });

  final ScrimRoomMatchEntity match;
  final int teamId;
  final String teamName;

  @override
  ConsumerState<_ProofSheetBody> createState() => _ProofSheetBodyState();
}

class _ProofSheetBodyState extends ConsumerState<_ProofSheetBody> {
  final _picker = ImagePicker();
  final _rankCtrl = TextEditingController();
  final _killsCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();
  final List<XFile> _images = [];
  String _type = 'proof';
  String? _error;

  @override
  void dispose() {
    _rankCtrl.dispose();
    _killsCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    if (_images.length >= 4) return;
    final picked = await _picker.pickMultiImage(imageQuality: 70, maxWidth: 1600);
    if (picked.isEmpty || !mounted) return;
    setState(() {
      final remaining = 4 - _images.length;
      _images.addAll(picked.take(remaining));
    });
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (_images.isEmpty) {
      setState(() => _error = 'Please attach at least 1 scoreboard screenshot.');
      return;
    }
    if (_type == 'dispute' && _reasonCtrl.text.trim().isEmpty) {
      setState(
        () => _error = 'Please explain what is wrong with the score/kills.',
      );
      return;
    }

    final (ok, msg) = await ref
        .read(playerScrimControllerProvider.notifier)
        .submitMatchProof(
          matchId: widget.match.id,
          teamId: widget.teamId,
          type: _type,
          claimedRank: int.tryParse(_rankCtrl.text.trim()),
          claimedKills: int.tryParse(_killsCtrl.text.trim()),
          reason: _reasonCtrl.text.trim(),
          imagePaths: _images.map((e) => e.path).toList(),
        );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      _showSnack(context, msg);
    } else {
      setState(() => _error = msg);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = ref.watch(
      playerScrimControllerProvider.select((s) => s.isMutating),
    );
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;
    final matchTitle =
        widget.match.name ?? 'Match #${widget.match.matchNumber ?? widget.match.id}';

    return Column(
      children: [
        const _SheetHandle(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 10),
          child: Row(
            children: [
              const Icon(Icons.upload_file_rounded, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Submit Proof • $matchTitle',
                      style: AppTextStyles.titleMedium,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(widget.teamName, style: AppTextStyles.bodySmall),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
        ),
        const Divider(color: AppColors.divider, height: 1),
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              (bottomInset > bottomSafe ? bottomInset : bottomSafe) +
                  AppSpacing.xl,
            ),
            children: [
              if (_error != null) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    _error!,
                    style: AppTextStyles.bodySmall
                        .copyWith(color: AppColors.error),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Scoreboard Proof')),
                      selected: _type == 'proof',
                      onSelected: (_) => setState(() => _type = 'proof'),
                      selectedColor: AppColors.primary.withValues(alpha: 0.22),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Score Dispute')),
                      selected: _type == 'dispute',
                      onSelected: (_) => setState(() => _type = 'dispute'),
                      selectedColor: AppColors.warning.withValues(alpha: 0.22),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _rankCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Claimed Rank',
                        hintText: 'e.g. 1',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _killsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Claimed Kills',
                        hintText: 'e.g. 12',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _reasonCtrl,
                maxLines: 3,
                maxLength: 1000,
                decoration: InputDecoration(
                  labelText: _type == 'dispute'
                      ? 'Dispute Reason *'
                      : 'Note for Organizer (optional)',
                  hintText: 'Describe anything the organizer should check...',
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton.icon(
                onPressed: _images.length >= 4 ? null : _pickImages,
                icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
                label: Text(
                  'Attach Screenshots (${_images.length}/4 • max 500KB each)',
                ),
              ),
              if (_images.isNotEmpty) ...[
                const SizedBox(height: 10),
                SizedBox(
                  height: 90,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _images.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) => Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          child: Image.file(
                            File(_images[i].path),
                            width: 110,
                            height: 90,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          top: 2,
                          right: 2,
                          child: GestureDetector(
                            onTap: () => setState(() => _images.removeAt(i)),
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: const BoxDecoration(
                                color: Colors.black87,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.close_rounded,
                                size: 14,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: busy ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.textPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                  ),
                  icon: busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_rounded, size: 18),
                  label: Text(
                    busy ? 'Uploading...' : 'Submit to Organizer',
                    style: AppTextStyles.labelLarge,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// 4. CROSS-SERIES BOOKING LOOKUP SHEET
// ============================================================================

Future<void> showPlayerScrimLookupSheet(
  BuildContext context, {
  required WidgetRef ref,
}) async {
  final seriesList = ref.read(playerScrimControllerProvider).series;
  int? selectedSeriesId; // null = All Series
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

        final booking = result?['booking'] is Map
            ? Map<String, dynamic>.from(result!['booking'] as Map)
            : null;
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
                'Enter your SX-XXXXXX reference code to search across all series.',
                style: AppTextStyles.bodySmall,
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<int?>(
                initialValue: selectedSeriesId,
                dropdownColor: AppColors.cardBackground,
                decoration: const InputDecoration(
                  labelText: 'Scrim Series (optional)',
                ),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('All Active Series'),
                  ),
                  ...seriesList.map(
                    (s) => DropdownMenuItem<int?>(
                      value: s.id,
                      child: Text(
                        s.name,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
                onChanged: (v) => setSheetState(() => selectedSeriesId = v),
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
                  style:
                      AppTextStyles.bodySmall.copyWith(color: AppColors.error),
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
                            if (booking['series_name'] != null)
                              Text(
                                '${booking['series_name']}',
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.accent,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            Text(
                              '${booking['team_name'] ?? 'Squad'}',
                              style: AppTextStyles.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                PlayerScrimPill(
                                  label: (booking['status'] ?? '')
                                      .toString()
                                      .toUpperCase(),
                                  color: AppColors.primary,
                                ),
                                if (booking['slot'] != null)
                                  PlayerScrimPill(
                                    label: 'SLOT #${booking['slot']}',
                                    color: AppColors.success,
                                  ),
                                PlayerScrimChip(
                                  icon: Icons.tag_rounded,
                                  label: '${booking['reference_code']}',
                                ),
                              ],
                            ),
                            if (booking['session_date'] != null ||
                                booking['session_label'] != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                [
                                  if (booking['session_date'] != null)
                                    PlayerScrimFormatters.chipDate(
                                      booking['session_date'].toString(),
                                    ),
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
