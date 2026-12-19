import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_constants.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/player_stats_entity.dart';

final playerStatsProvider =
    FutureProvider.autoDispose<PlayerStatsEntity>((ref) async {
  if (!await ref.read(networkInfoProvider).isConnected) {
    throw ApiException.noInternet();
  }
  final res = await ref.read(apiClientProvider).post(ApiConstants.playerStats);
  final data = res['data'] as Map<String, dynamic>?;
  if (data == null) throw ApiException.unexpected();
  return PlayerStatsParser.parse(data);
});

class PlayerStatsPage extends ConsumerWidget {
  const PlayerStatsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncStats = ref.watch(playerStatsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const Text('Career Stats', style: AppTextStyles.titleMedium),
      ),
      body: SafeArea(
        top: false,
        child: asyncStats.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
          error: (e, _) => Center(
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
                    e is ApiException ? e.message : 'Failed to load stats.',
                    style: AppTextStyles.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  ElevatedButton(
                    onPressed: () => ref.invalidate(playerStatsProvider),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                    ),
                    child: const Text('Retry', style: AppTextStyles.labelLarge),
                  ),
                ],
              ),
            ),
          ),
          data: (stats) {
            final t = stats.telemetry;
            return RefreshIndicator(
              onRefresh: () async => ref.invalidate(playerStatsProvider),
              color: AppColors.primary,
              backgroundColor: AppColors.cardBackground,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  const _SectionTitle('Career Telemetry', Icons.insights_rounded),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: AppSpacing.sm + 2,
                    crossAxisSpacing: AppSpacing.sm + 2,
                    childAspectRatio: 2.1,
                    children: [
                      _StatTile('Matches', '${t.totalMatches}', AppColors.upcomingStatus),
                      _StatTile('Total Kills', '${t.totalKills}', AppColors.error),
                      _StatTile('Kills / Match', t.killsPerMatch.toStringAsFixed(2), AppColors.primary),
                      _StatTile('Chicken Dinners', '${t.chickenDinners}', AppColors.warning),
                      _StatTile('Total Damage', '${t.totalDamage}', AppColors.accent),
                      _StatTile('Avg Placement', t.avgPlacement != null ? '#${t.avgPlacement!.toStringAsFixed(1)}' : '--', AppColors.success),
                      _StatTile('Assists', '${t.totalAssists}', AppColors.upcomingStatus),
                      _StatTile('Headshots', '${t.totalHeadshots}', AppColors.error),
                      _StatTile('MVPs', '${t.mvpCount}', AppColors.warning),
                      _StatTile('Best Finish', t.bestTournamentFinish != null ? '#${t.bestTournamentFinish}' : '--', AppColors.success),
                    ],
                  ),
                  if (stats.awards.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.lg),
                    const _SectionTitle('Awards & Trophies', Icons.workspace_premium_rounded),
                    ...stats.awards.map(
                      (a) => _CardBox(
                        child: Row(
                          children: [
                            const Icon(Icons.emoji_events_rounded, color: AppColors.warning),
                            const SizedBox(width: AppSpacing.sm + 2),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(a.label ?? a.type ?? 'Award', style: AppTextStyles.titleMedium),
                                  Text(
                                    [
                                      if (a.tournamentName != null) a.tournamentName!,
                                      if (a.teamName != null) a.teamName!,
                                    ].join(' • '),
                                    style: AppTextStyles.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            if (a.value != null)
                              Text(
                                a.value!,
                                style: AppTextStyles.titleMedium.copyWith(color: AppColors.warning),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  if (stats.tournamentBreakdown.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.lg),
                    const _SectionTitle('Tournament Breakdown', Icons.emoji_events_outlined),
                    ...stats.tournamentBreakdown.map(
                      (b) => _CardBox(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(b.tournamentName, style: AppTextStyles.titleMedium),
                                ),
                                Text(
                                  '#${b.rank}',
                                  style: AppTextStyles.titleMedium.copyWith(color: AppColors.primary),
                                ),
                              ],
                            ),
                            if (b.teamName != null) ...[
                              const SizedBox(height: 2),
                              Text(b.teamName!, style: AppTextStyles.bodySmall),
                            ],
                            const SizedBox(height: AppSpacing.sm),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _MiniStat('Matches', '${b.matches}'),
                                _MiniStat('Wins', '${b.wins}'),
                                _MiniStat('Kills', '${b.kills}'),
                                _MiniStat('Pos Pts', '${b.placementPoints}'),
                                _MiniStat('Total', '${b.points}'),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  if (stats.recentMatches.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.lg),
                    const _SectionTitle('Recent Match History', Icons.history_rounded),
                    ...stats.recentMatches.map(
                      (m) => _CardBox(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    m.matchName ?? 'Match',
                                    style: AppTextStyles.titleMedium,
                                  ),
                                ),
                                if (m.teamPlacement != null)
                                  Text(
                                    '#${m.teamPlacement}',
                                    style: AppTextStyles.titleMedium.copyWith(
                                      color: m.teamPlacement == 1
                                          ? AppColors.warning
                                          : AppColors.primary,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              [
                                if (m.tournamentName != null) m.tournamentName!,
                                if (m.map != null) m.map!,
                                if (m.playedAt != null) m.playedAt!,
                              ].join(' • '),
                              style: AppTextStyles.bodySmall,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _MiniStat('Kills', '${m.kills}'),
                                _MiniStat('Assists', '${m.assists}'),
                                _MiniStat('DMG', '${m.damage}'),
                                _MiniStat('HS', '${m.headshots}'),
                                _MiniStat('Revives', '${m.revives}'),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, this.icon);
  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: AppSpacing.sm),
          Text(title, style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile(this.label, this.value, this.color);
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: AppTextStyles.headlineMedium.copyWith(
              fontSize: 18,
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(label, style: AppTextStyles.bodySmall.copyWith(fontSize: 11)),
        ],
      ),
    );
  }
}

class _CardBox extends StatelessWidget {
  const _CardBox({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: child,
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w800)),
        Text(label, style: AppTextStyles.bodySmall.copyWith(fontSize: 10)),
      ],
    );
  }
}
