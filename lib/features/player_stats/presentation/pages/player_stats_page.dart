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
import '../../../profile/presentation/controller/profile_controller.dart';
import '../../../tournament/domain/entities/tournament_entity.dart';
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
    final username = ref.watch(
      profileControllerProvider.select((s) => s.profile?.username),
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Career Stats'),
        actions: [
          if (username != null && username.isNotEmpty)
            IconButton(
              tooltip: 'My Public Profile',
              onPressed: () => context.pushNamed(
                AppRoutes.publicPlayerProfile,
                extra: username,
              ),
              icon: const Icon(
                Icons.badge_outlined,
                color: AppColors.primary,
                size: 21,
              ),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: asyncStats.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
          error: (e, _) => PortalStateView.error(
            message: e is ApiException ? e.message : 'Failed to load stats.',
            onRetry: () => ref.invalidate(playerStatsProvider),
          ),
          data: (stats) {
            final t = stats.telemetry;
            final hPad = PortalBreakpoints.horizontalPadding(context);
            final statItems = [
              ('Matches', '${t.totalMatches}', AppColors.upcomingStatus),
              ('Total Kills', '${t.totalKills}', AppColors.error),
              ('Kills / Match', t.killsPerMatch.toStringAsFixed(2), AppColors.primary),
              ('Chicken Dinners', '${t.chickenDinners}', AppColors.warning),
              ('Total Damage', '${t.totalDamage}', AppColors.accent),
              ('Avg Placement', t.avgPlacement != null ? '#${t.avgPlacement!.toStringAsFixed(1)}' : '--', AppColors.success),
              ('Assists', '${t.totalAssists}', AppColors.upcomingStatus),
              ('Headshots', '${t.totalHeadshots}', AppColors.error),
              ('MVPs', '${t.mvpCount}', AppColors.warning),
              ('Best Finish', t.bestTournamentFinish != null ? '#${t.bestTournamentFinish}' : '--', AppColors.success),
            ];
            return RefreshIndicator(
              onRefresh: () async => ref.invalidate(playerStatsProvider),
              color: AppColors.primary,
              backgroundColor: AppColors.cardBackground,
              child: ResponsivePageBody(
                maxWidth: 960,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.all(hPad),
                  children: [
                    const _SectionTitle('Career Telemetry', Icons.insights_rounded),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final cols = constraints.maxWidth >= 820
                            ? 5
                            : (constraints.maxWidth >= 560 ? 3 : 2);
                        return GridView.builder(
                          itemCount: statItems.length,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: cols,
                            mainAxisSpacing: AppSpacing.sm + 2,
                            crossAxisSpacing: AppSpacing.sm + 2,
                            mainAxisExtent: 74,
                          ),
                          itemBuilder: (_, i) => _StatTile(
                            statItems[i].$1,
                            statItems[i].$2,
                            statItems[i].$3,
                          ),
                        );
                      },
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
                      (b) => InkWell(
                        onTap: b.tournamentId != null
                            ? () => context.pushNamed(
                                  AppRoutes.playerTournamentDetail,
                                  extra: TournamentEntity(
                                    id: b.tournamentId!,
                                    name: b.tournamentName,
                                    slug: '',
                                    mode: b.mode ?? 'squad',
                                    tournamentType: 'battle_royale',
                                    status: b.status ?? 'completed',
                                    maxTeams: 0,
                                    maxPlayersPerTeam: 4,
                                    gameName: b.game,
                                  ),
                                )
                            : null,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        child: _CardBox(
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
                    ),
                  ],
                  if (stats.recentMatches.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.lg),
                    const _SectionTitle('Recent Match History', Icons.history_rounded),
                    ...stats.recentMatches.map(
                      (m) => InkWell(
                        onTap: m.matchId != null
                            ? () => context.pushNamed(
                                  AppRoutes.playerMatchDetail,
                                  extra: m.matchId!,
                                )
                            : null,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        child: _CardBox(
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
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                ],
                ),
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
    return PortalSectionHeader(title: title, icon: icon);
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
