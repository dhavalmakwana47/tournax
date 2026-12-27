import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/widgets/portal_ui.dart';
import '../../domain/entities/leaderboard_item_entity.dart';
import '../controller/leaderboard_controller.dart';

class LeaderboardPage extends ConsumerStatefulWidget {
  const LeaderboardPage({
    super.key,
    required this.args,
  });

  final LeaderboardArgs args;

  @override
  ConsumerState<LeaderboardPage> createState() => _LeaderboardPageState();
}

class _LeaderboardPageState extends ConsumerState<LeaderboardPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(leaderboardControllerProvider(widget.args).notifier).fetchStandings();
    });
  }

  String _getTitle() {
    switch (widget.args.type) {
      case LeaderboardType.group:
        return '${widget.args.name} Standings';
      case LeaderboardType.round:
        return '${widget.args.name} Standings';
      case LeaderboardType.stage:
        return '${widget.args.name} Standings';
      case LeaderboardType.tournament:
        return 'Tournament Leaderboard';
      case LeaderboardType.match:
        return '${widget.args.name} Standings';
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(leaderboardControllerProvider(widget.args));
    final role = ref.watch(userRoleProvider).maybeWhen(
          data: (r) => r?.toLowerCase() ?? '',
          orElse: () => '',
        );
    final isOrganizer = role.contains('organizer') || role.contains('organiser');

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Text(
          _getTitle(),
          style: AppTextStyles.titleMedium.copyWith(
            fontSize: 16.5,
            fontWeight: FontWeight.w800,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          if (isOrganizer)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: OutlinedButton.icon(
                onPressed: () {
                  context.pushNamed(
                    AppRoutes.leaderboardGenerator,
                    extra: LeaderboardGeneratorArgs(
                      tournament: widget.args.tournament,
                      args: widget.args,
                      items: state.items,
                    ),
                  );
                },
                icon: const Icon(
                  Icons.palette_outlined,
                  color: AppColors.primary,
                  size: 15,
                ),
                label: const Text(
                  'Graphic',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  side: BorderSide(
                    color: AppColors.primary.withValues(alpha: 0.5),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          onRefresh: () => ref
              .read(leaderboardControllerProvider(widget.args).notifier)
              .fetchStandings(),
          color: AppColors.primary,
          backgroundColor: AppColors.surface,
          child: ResponsivePageBody(
            maxWidth: 880,
            child: _buildBody(state),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(LeaderboardState state) {
    switch (state.status) {
      case LeaderboardStatus.initial:
      case LeaderboardStatus.loading:
        return const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        );
      case LeaderboardStatus.empty:
        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: const [
            SizedBox(height: 60),
            PortalStateView(
              icon: Icons.emoji_events_outlined,
              title: 'No standings available yet',
              message: 'Submit match results to generate leaderboards.',
            ),
          ],
        );
      case LeaderboardStatus.error:
        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            const SizedBox(height: 60),
            PortalStateView.error(
              message: state.errorMessage ?? 'An error occurred.',
              onRetry: () => ref
                  .read(leaderboardControllerProvider(widget.args).notifier)
                  .fetchStandings(),
            ),
          ],
        );
      case LeaderboardStatus.success:
        return _buildLeaderboardTable(state.items);
    }
  }

  Widget _buildLeaderboardTable(List<LeaderboardItemEntity> items) {
    final hasPodium = items.length >= 2;
    final totalKills = items.fold<int>(0, (sum, i) => sum + i.kills);
    final maxMatches =
        items.fold<int>(0, (m, i) => i.matches > m ? i.matches : m);
    final topPts = items.fold<num>(0, (m, i) => i.points > m ? i.points : m);
    final hPad = PortalBreakpoints.horizontalPadding(context);

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.all(hPad),
      children: [
        Row(
          children: [
            Expanded(
              child: _MiniMetricTile(
                label: 'Teams',
                value: '${items.length}',
                color: AppColors.upcomingStatus,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MiniMetricTile(
                label: 'Matches',
                value: '$maxMatches',
                color: AppColors.draftStatus,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MiniMetricTile(
                label: 'Total Kills',
                value: '$totalKills',
                color: AppColors.error,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MiniMetricTile(
                label: 'Top Pts',
                value: '$topPts',
                color: AppColors.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (hasPodium) ...[
          _buildPodiumRow(items.take(3).toList()),
          const SizedBox(height: AppSpacing.md),
        ],
        // Table Header
        Container(
          padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.md,
            horizontal: AppSpacing.sm,
          ),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
          ),
          child: const Row(
            children: [
              SizedBox(width: 34, child: Text('#', style: _headerStyle)),
              Expanded(child: Text('TEAM', style: _headerStyle)),
              SizedBox(width: 32, child: Text('M', style: _headerStyle, textAlign: TextAlign.center)),
              SizedBox(width: 32, child: Text('W', style: _headerStyle, textAlign: TextAlign.center)),
              SizedBox(width: 38, child: Text('K', style: _headerStyle, textAlign: TextAlign.center)),
              SizedBox(width: 46, child: Text('PTS', style: _headerStyle, textAlign: TextAlign.right)),
            ],
          ),
        ),
        const Divider(height: 1, color: AppColors.divider),
        // Rows
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          separatorBuilder: (context, index) =>
              const Divider(height: 1, color: AppColors.divider),
          itemBuilder: (context, index) {
            final item = items[index];
            final isLast = index == items.length - 1;
            final derivedKillPts = item.killPoints > 0
                ? item.killPoints
                : (item.points - item.placementPoints < 0
                    ? 0
                    : item.points - item.placementPoints);

            return Container(
              padding: const EdgeInsets.symmetric(
                vertical: AppSpacing.md,
                horizontal: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: AppColors.cardBackground,
                borderRadius: isLast
                    ? const BorderRadius.vertical(bottom: Radius.circular(8))
                    : null,
              ),
              child: Row(
                children: [
                  // Rank Column
                  SizedBox(
                    width: 34,
                    child: _buildRankBadge(item.rank ?? (index + 1)),
                  ),
                  // Team Column + POS / KP breakdown
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.teamName ?? 'Unknown Team',
                          style: AppTextStyles.titleMedium.copyWith(fontSize: 13),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'POS ${item.placementPoints} • KP $derivedKillPts',
                          style: AppTextStyles.bodySmall.copyWith(
                            fontSize: 10,
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  // Matches played
                  SizedBox(
                    width: 32,
                    child: Text(
                      '${item.matches}',
                      style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textPrimary),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  // Wins
                  SizedBox(
                    width: 32,
                    child: Text(
                      '${item.wins}',
                      style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textPrimary),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  // Kills
                  SizedBox(
                    width: 38,
                    child: Text(
                      '${item.kills}',
                      style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textPrimary),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  // Points
                  SizedBox(
                    width: 46,
                    child: Text(
                      '${item.points}',
                      style: AppTextStyles.titleMedium.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.right,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        // Legend description
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Legend',
                style: AppTextStyles.titleMedium.copyWith(fontSize: 14),
              ),
              const SizedBox(height: AppSpacing.sm),
              const _LegendRow(symbol: 'M', description: 'Matches Played'),
              const _LegendRow(symbol: 'W', description: 'Wins (1st placements in matches)'),
              const _LegendRow(symbol: 'K', description: 'Total Kill Finishes'),
              const _LegendRow(symbol: 'POS / KP', description: 'Placement Points / Kill Points'),
              const _LegendRow(symbol: 'PTS', description: 'Total Points (Placement + Kills + Bonuses - Penalties)'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPodiumRow(List<LeaderboardItemEntity> top) {
    final ordered = <LeaderboardItemEntity>[
      if (top.length > 1) top[1],
      top[0],
      if (top.length > 2) top[2],
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: ordered.map((item) {
        final rank = item.rank ?? (top.indexOf(item) + 1);
        final isFirst = rank == 1;
        final accent = rank == 1
            ? const Color(0xFFFFD700)
            : rank == 2
                ? const Color(0xFFC0C0C0)
                : const Color(0xFFCD7F32);
        return Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            padding: EdgeInsets.symmetric(
              horizontal: 8,
              vertical: isFirst ? 14 : 10,
            ),
            decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: accent.withValues(alpha: isFirst ? 0.7 : 0.4),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: isFirst ? 15 : 12,
                  backgroundColor: accent,
                  child: Text(
                    '#$rank',
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.w900,
                      fontSize: isFirst ? 11 : 10,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  item.teamName ?? 'Team',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 2),
                Text(
                  '${item.points} pts',
                  style: TextStyle(
                    color: accent,
                    fontWeight: FontWeight.w800,
                    fontSize: isFirst ? 14 : 12,
                  ),
                ),
                Text(
                  '${item.kills} kills',
                  style: AppTextStyles.bodySmall.copyWith(fontSize: 10),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildRankBadge(int rank) {
    if (rank == 1) {
      return const Center(
        child: CircleAvatar(
          radius: 12,
          backgroundColor: Color(0xFFFFD700), // Gold
          child: Text(
            '1',
            style: TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
      );
    } else if (rank == 2) {
      return const Center(
        child: CircleAvatar(
          radius: 12,
          backgroundColor: Color(0xFFC0C0C0), // Silver
          child: Text(
            '2',
            style: TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
      );
    } else if (rank == 3) {
      return const Center(
        child: CircleAvatar(
          radius: 12,
          backgroundColor: Color(0xFFCD7F32), // Bronze
          child: Text(
            '3',
            style: TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
      );
    }
    return Center(
      child: Text(
        '$rank',
        style: AppTextStyles.bodyMedium.copyWith(
          color: AppColors.textSecondary,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

const TextStyle _headerStyle = TextStyle(
  color: AppColors.textSecondary,
  fontSize: 12,
  fontWeight: FontWeight.bold,
  letterSpacing: 0.5,
);

class _MiniMetricTile extends StatelessWidget {
  const _MiniMetricTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 16,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(fontSize: 10),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({
    required this.symbol,
    required this.description,
  });

  final String symbol;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 40,
            child: Text(
              symbol,
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
          Expanded(
            child: Text(
              description,
              style: AppTextStyles.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
