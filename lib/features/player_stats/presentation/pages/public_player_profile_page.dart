import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/api/api_constants.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_cached_network_image.dart';
import '../../../../core/widgets/portal_ui.dart';

class PublicPlayerProfilePage extends ConsumerStatefulWidget {
  const PublicPlayerProfilePage({super.key, required this.username});

  final String username;

  @override
  ConsumerState<PublicPlayerProfilePage> createState() =>
      _PublicPlayerProfilePageState();
}

class _PublicPlayerProfilePageState
    extends ConsumerState<PublicPlayerProfilePage> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _resume;

  @override
  void initState() {
    super.initState();
    Future.microtask(_fetch);
  }

  Future<void> _fetch() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).post(
        ApiConstants.playerPublicProfile,
        data: {'username': widget.username.replaceFirst(RegExp(r'^@'), '')},
      );
      final data = res['data'] is Map
          ? Map<String, dynamic>.from(res['data'] as Map)
          : null;
      if (!mounted) return;
      setState(() {
        _resume = data;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load player profile.';
      });
    }
  }

  void _copy(String label, String value) {
    Clipboard.setData(ClipboardData(text: value));
    showPortalSnackBar(
      context,
      '$label copied',
      duration: const Duration(seconds: 2),
    );
  }

  int _toInt(dynamic v, [int fb = 0]) =>
      v is int ? v : (v is num ? v.toInt() : (int.tryParse('$v') ?? fb));

  String _str(dynamic v, [String fb = '']) =>
      v == null ? fb : v.toString().trim();

  @override
  Widget build(BuildContext context) {
    final resumeUrl = _str(_resume?['resumeUrl']);
    final player = _resume?['player'] is Map
        ? Map<String, dynamic>.from(_resume!['player'] as Map)
        : null;
    final telemetry = _resume?['telemetry'] is Map
        ? Map<String, dynamic>.from(_resume!['telemetry'] as Map)
        : const <String, dynamic>{};
    final squads = (_resume?['squads'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final gameProfiles = (_resume?['gameProfiles'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final awards = (_resume?['awards'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final tournaments = (_resume?['tournamentBreakdown'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final recentMatches = (_resume?['recentMatches'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Text(
          '@${widget.username.replaceFirst(RegExp(r'^@'), '')}',
          style: AppTextStyles.titleMedium,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (resumeUrl.isNotEmpty)
            IconButton(
              tooltip: 'Copy Profile Link',
              onPressed: () => _copy('Profile link', resumeUrl),
              icon: const Icon(Icons.share_outlined, size: 20),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          onRefresh: _fetch,
          color: AppColors.primary,
          backgroundColor: AppColors.cardBackground,
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                )
              : (_error != null || player == null)
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      children: [
                        const SizedBox(height: 60),
                        const Icon(
                          Icons.person_off_outlined,
                          color: AppColors.error,
                          size: 48,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          _error ?? 'Player profile not found.',
                          style: AppTextStyles.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Center(
                          child: ElevatedButton(
                            onPressed: _fetch,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                            ),
                            child: const Text(
                              'Retry',
                              style: AppTextStyles.labelLarge,
                            ),
                          ),
                        ),
                      ],
                    )
                  : ResponsivePageBody(
                      maxWidth: 920,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.all(
                          PortalBreakpoints.horizontalPadding(context),
                        ),
                      children: [
                        // Hero Card
                        _buildHero(player),
                        const SizedBox(height: AppSpacing.md),

                        // Career Telemetry
                        const _SectionTitle('Career Telemetry'),
                        const SizedBox(height: AppSpacing.xs + 2),
                        Row(
                          children: [
                            Expanded(
                              child: _StatTile(
                                'Matches',
                                '${_toInt(telemetry['totalMatches'])}',
                                AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _StatTile(
                                'Kills',
                                '${_toInt(telemetry['totalKills'])}',
                                AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _StatTile(
                                'K/M',
                                '${telemetry['killsPerMatch'] ?? 0}',
                                AppColors.accent,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: _StatTile(
                                'Wins',
                                '${_toInt(telemetry['chickenDinners'])}',
                                AppColors.success,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _StatTile(
                                'MVPs',
                                '${_toInt(telemetry['mvpCount'])}',
                                AppColors.warning,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _StatTile(
                                'Awards',
                                '${_toInt(player['awardsCount'])}',
                                AppColors.upcomingStatus,
                              ),
                            ),
                          ],
                        ),

                        // Game UIDs
                        if (gameProfiles.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.lg),
                          const _SectionTitle('Game Profiles'),
                          const SizedBox(height: AppSpacing.xs + 2),
                          ...gameProfiles.map((gp) {
                            final uid = _str(gp['game_uid']);
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.cardBackground,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.md),
                                border: Border.all(color: AppColors.cardBorder),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.sports_esports_rounded,
                                    color: AppColors.primary,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${_str(gp['in_game_name'], 'IGN')} • ${_str(gp['game_name'], 'Game')}',
                                          style: AppTextStyles.bodySmall
                                              .copyWith(
                                            color: AppColors.textPrimary,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          'UID: $uid • ${_str(gp['preferred_role'], 'player').toUpperCase()}',
                                          style: AppTextStyles.bodySmall
                                              .copyWith(fontSize: 11.5),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (uid.isNotEmpty)
                                    IconButton(
                                      tooltip: 'Copy UID',
                                      onPressed: () => _copy('UID', uid),
                                      icon: const Icon(
                                        Icons.copy_rounded,
                                        size: 16,
                                        color: AppColors.primary,
                                      ),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                ],
                              ),
                            );
                          }),
                        ],

                        // Awards
                        if (awards.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.lg),
                          const _SectionTitle('Awards & Honors'),
                          const SizedBox(height: AppSpacing.xs + 2),
                          ...awards.map(
                            (aw) => Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.cardBackground,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.md),
                                border: Border.all(
                                  color:
                                      AppColors.warning.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.emoji_events_rounded,
                                    color: AppColors.warning,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _str(aw['label'], 'Award'),
                                          style: AppTextStyles.bodySmall
                                              .copyWith(
                                            color: AppColors.textPrimary,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                          ),
                                        ),
                                        Text(
                                          [
                                            _str(aw['tournamentName']),
                                            if (_str(aw['value']).isNotEmpty)
                                              _str(aw['value']),
                                          ].join(' • '),
                                          style: AppTextStyles.bodySmall
                                              .copyWith(fontSize: 11.5),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],

                        // Squads
                        if (squads.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.lg),
                          const _SectionTitle('Squads'),
                          const SizedBox(height: AppSpacing.xs + 2),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: squads
                                .map(
                                  (sq) => Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.cardBackground,
                                      borderRadius:
                                          BorderRadius.circular(AppRadius.sm),
                                      border: Border.all(
                                        color: AppColors.cardBorder,
                                      ),
                                    ),
                                    child: Text(
                                      '${_str(sq['name'], 'Team')}${_str(sq['shortName']).isNotEmpty ? ' [${_str(sq['shortName'])}]' : ''} • ${_str(sq['role'], 'player').toUpperCase()}',
                                      style: AppTextStyles.bodySmall.copyWith(
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ],

                        // Tournament Breakdown
                        if (tournaments.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.lg),
                          const _SectionTitle('Tournament Results'),
                          const SizedBox(height: AppSpacing.xs + 2),
                          ...tournaments.map(
                            (t) => Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.cardBackground,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.md),
                                border: Border.all(color: AppColors.cardBorder),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 34,
                                    height: 34,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      '#${_toInt(t['rank'])}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _str(t['tournamentName'], 'Tournament'),
                                          style: AppTextStyles.bodySmall
                                              .copyWith(
                                            color: AppColors.textPrimary,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          '${_str(t['teamName'])} • ${_toInt(t['matches'])}M • ${_toInt(t['kills'])}K • ${_toInt(t['points'])} PTS',
                                          style: AppTextStyles.bodySmall
                                              .copyWith(fontSize: 11),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],

                        // Recent Matches
                        if (recentMatches.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.lg),
                          const _SectionTitle('Recent Matches'),
                          const SizedBox(height: AppSpacing.xs + 2),
                          ...recentMatches.map((m) {
                            final matchId = _toInt(m['matchId']);
                            return InkWell(
                              onTap: matchId > 0
                                  ? () => context.pushNamed(
                                        AppRoutes.playerMatchDetail,
                                        extra: matchId,
                                      )
                                  : null,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.md),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.cardBackground,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.md),
                                  border:
                                      Border.all(color: AppColors.cardBorder),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${_str(m['matchName'], 'Match')} • ${_str(m['map'], 'TBD')}',
                                            style: AppTextStyles.bodySmall
                                                .copyWith(
                                              color: AppColors.textPrimary,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 12.5,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          Text(
                                            '${_str(m['tournamentName'])} • ${_str(m['playedAt'])}',
                                            style: AppTextStyles.bodySmall
                                                .copyWith(fontSize: 11),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${_toInt(m['kills'])}K',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ],
                        const SizedBox(height: AppSpacing.xl),
                      ],
                      ),
                    ),
        ),
      ),
    );
  }

  Widget _buildHero(Map<String, dynamic> player) {
    final name = _str(player['name'], 'Player');
    final username = _str(player['username']);
    final avatar = _str(player['avatar']);
    final primaryIgn = _str(player['primaryIgn'], name);
    final primaryGame = _str(player['primaryGame']);
    final primaryRoleLabel = _str(player['primaryRoleLabel'], 'Player');
    final memberSince = _str(player['memberSince']);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: AppColors.primary.withValues(alpha: 0.18),
            child: avatar.isNotEmpty
                ? ClipOval(
                    child: AppCachedNetworkImage(
                      imageUrl: avatar,
                      width: 60,
                      height: 60,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => Text(
                        name.isNotEmpty ? name[0].toUpperCase() : '?',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  )
                : Text(
                    name.isNotEmpty ? name[0].toUpperCase() : '?',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: AppTextStyles.headlineMedium.copyWith(fontSize: 19),
                  overflow: TextOverflow.ellipsis,
                ),
                if (username.isNotEmpty)
                  Text(
                    '@$username',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                const SizedBox(height: 4),
                Text(
                  [
                    'IGN: $primaryIgn',
                    if (primaryGame.isNotEmpty) primaryGame,
                    primaryRoleLabel,
                  ].join(' • '),
                  style: AppTextStyles.bodySmall.copyWith(fontSize: 11.5),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (memberSince.isNotEmpty)
                  Text(
                    'Member since $memberSince',
                    style: AppTextStyles.bodySmall.copyWith(fontSize: 10.5),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: AppTextStyles.titleMedium);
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
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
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
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(fontSize: 11),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
