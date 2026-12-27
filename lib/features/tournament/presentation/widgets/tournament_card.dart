import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/api/api_constants.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_cached_network_image.dart';
import '../../../../core/widgets/portal_ui.dart';
import '../../domain/entities/tournament_entity.dart';
import '../controller/tournament_controller.dart';
import 'organizer_tournament_sheets.dart';
import 'tournament_action_button.dart';
import 'tournament_badge.dart';
import 'tournament_popup_menu.dart';
import 'tournament_progress_bar.dart';
import 'tournament_stat_card.dart';

class TournamentCard extends ConsumerWidget {
  const TournamentCard({
    super.key,
    required this.tournament,
    this.isOrganizer = false,
  });

  final TournamentEntity tournament;
  final bool isOrganizer;

  // Curated esports game artwork URLs based on tournament ID / title / mode
  static const List<String> _bannerImages = [
    'https://tournax.in/tournament_bg/bgmi_notext_1.png', // Champions Trophy
    'https://tournax.in/tournament_bg/bgmi_notext_2.png', // Champions Trophy
    'https://tournax.in/tournament_bg/bgmi_notext_3.png', // Champions Trophy
    'https://tournax.in/tournament_bg/bgmi_notext_4.png', // Champions Trophy
    'https://tournax.in/tournament_bg/bgmi_notext_5.png', // Champions Trophy
    'https://tournax.in/tournament_bg/bgmi_notext_6.png', // Champions Trophy
    'https://tournax.in/tournament_bg/bgmi_notext_7.png', // Champions Trophy
    'https://tournax.in/tournament_bg/bgmi_notext_8.png', // Champions Trophy
  ];

  bool get _isBgmiOrPubg {
    final g = '${tournament.gameName ?? ''} ${tournament.name}'.toLowerCase();
    if (tournament.gameName != null && tournament.gameName!.trim().isNotEmpty) {
      return g.contains('bgmi') ||
          g.contains('pubg') ||
          g.contains('battlegrounds');
    }
    return g.contains('bgmi') || g.contains('pubg') || g.contains('battlegrounds');
  }

  String get _bannerUrl {
    final index = (tournament.id.abs()) % _bannerImages.length;
    return _bannerImages[index];
  }

  Widget _buildGameArtworkFallback() {
    final game = (tournament.gameName ?? '').trim();
    final label = game.isEmpty ? 'ESPORTS' : game.toUpperCase();
    final lower = game.toLowerCase();
    final (Color c1, Color c2, IconData icon) = switch (true) {
      _ when lower.contains('valorant') => (
          const Color(0xFF4A1525),
          const Color(0xFF1A1120),
          Icons.gps_fixed_rounded,
        ),
      _ when lower.contains('free fire') || lower.contains('ff') => (
          const Color(0xFF4A2A0C),
          const Color(0xFF1A1512),
          Icons.local_fire_department_rounded,
        ),
      _ when lower.contains('cod') || lower.contains('call of duty') => (
          const Color(0xFF1D352B),
          const Color(0xFF10181A),
          Icons.military_tech_rounded,
        ),
      _ => (
          const Color(0xFF2B1C4A),
          const Color(0xFF11131D),
          Icons.sports_esports_rounded,
        ),
    };

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [c1, c2],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 32, color: Colors.white.withValues(alpha: 0.9)),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w900,
              color: Colors.white70,
              letterSpacing: 0.8,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  // Derive dynamic stage & progress from API stages object
  (String stageText, double percent) get _stageProgress {
    if (tournament.stages != null) {
      final stages = tournament.stages!;
      final completed = stages.completed;
      final total = stages.total;
      final percent = (stages.completedPercentage / 100.0).clamp(0.0, 1.0);
      return ('$completed/$total', percent);
    }
    switch (tournament.status.toLowerCase()) {
      case 'draft':
        return ('0/0', 0.0);
      case 'upcoming':
        return ('0/0', 0.0);
      case 'live':
      case 'active':
      case 'ongoing':
        return ('0/0', 0.0);
      case 'completed':
      case 'finished':
      default:
        return ('0/0', 1.0);
    }
  }

  // Fourth stat card calculation
  (IconData icon, String value, String label, Color? color) get _fourthStat {
    if (tournament.stages != null) {
      final percentage = tournament.stages!.completedPercentage;
      final formatted = percentage.truncateToDouble() == percentage
          ? percentage.toStringAsFixed(0)
          : percentage.toStringAsFixed(1);
      return (
        Icons.trending_up_rounded,
        '$formatted%',
        'Progress',
        AppColors.success,
      );
    }
    switch (tournament.status.toLowerCase()) {
      case 'draft':
        return (Icons.trending_up_rounded, '--', 'Progress', AppColors.success);
      case 'published':
      case 'upcoming':
        return (
          Icons.calendar_month_rounded,
          'Published',
          'Status',
          AppColors.upcomingStatus
        );
      case 'live':
      case 'active':
      case 'ongoing':
        return (
          Icons.sensors_rounded,
          'LIVE',
          'In Progress',
          AppColors.liveStatus
        );
      case 'completed':
      case 'finished':
        return (
          Icons.emoji_events_rounded,
          'Completed',
          'Final Result',
          AppColors.warning
        );
      default:
        return (
          Icons.sports_esports_rounded,
          tournament.status.toUpperCase(),
          'Status',
          AppColors.primary,
        );
    }
  }

  void _onPrimaryAction(BuildContext context) {
    switch (tournament.status.toLowerCase()) {
      case 'draft':
      case 'published':
      case 'upcoming':
      case 'live':
      case 'active':
      case 'ongoing':
        context.pushNamed(
          AppRoutes.stageList,
          extra: StageArgs(tournament: tournament, isOrganizer: isOrganizer),
        );
        break;
      case 'completed':
      case 'finished':
        context.pushNamed(
          AppRoutes.leaderboard,
          extra: LeaderboardArgs(
            tournament: tournament,
            type: LeaderboardType.tournament,
            id: tournament.id,
            name: tournament.name,
          ),
        );
        break;
      default:
        context.pushNamed(
          AppRoutes.stageList,
          extra: StageArgs(tournament: tournament, isOrganizer: isOrganizer),
        );
        break;
    }
  }

  Future<void> _onMenuAction(
    BuildContext context,
    WidgetRef ref,
    TournamentAction action,
  ) async {
    switch (action) {
      case TournamentAction.edit:
        context.pushNamed(
          AppRoutes.editTournament,
          extra: EditTournamentArgs(tournamentId: tournament.id),
        );
        break;
      case TournamentAction.addTeams:
        context.pushNamed(
          AppRoutes.teamList,
          extra: tournament,
        );
        break;
      case TournamentAction.leaderboard:
        context.pushNamed(
          AppRoutes.leaderboard,
          extra: LeaderboardArgs(
            tournament: tournament,
            type: LeaderboardType.tournament,
            id: tournament.id,
            name: tournament.name,
          ),
        );
        break;
      case TournamentAction.polls:
        await showTournamentPollsSheet(context, tournament: tournament);
        break;
      case TournamentAction.updateStatus:
        await _promptUpdateStatus(context, ref);
        break;
      case TournamentAction.toggleRegistration:
        await _toggleRegistration(context, ref);
        break;
      case TournamentAction.copyPublicLink:
        await Clipboard.setData(
          ClipboardData(
            text: 'https://tournax.in/tournaments/${tournament.slug}',
          ),
        );
        if (context.mounted) {
          showPortalSnackBar(context, 'Public tournament link copied!');
        }
        break;
      case TournamentAction.copyObsLink:
        final token = tournament.obsToken?.trim() ?? '';
        if (token.isEmpty) return;
        await Clipboard.setData(
          ClipboardData(text: 'https://tournax.in/obs/$token'),
        );
        if (context.mounted) {
          showPortalSnackBar(context, 'OBS overlay link copied!');
        }
        break;
    }
  }

  Future<void> _promptUpdateStatus(BuildContext context, WidgetRef ref) async {
    const statuses = [
      ('draft', 'Draft', 'Hidden while setting up'),
      ('published', 'Published', 'Visible & open for prep'),
      ('live', 'Live', 'Matches currently underway'),
      ('completed', 'Completed', 'All rounds finished'),
    ];
    final current = tournament.status.toLowerCase();
    final picked = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text('Update Status • ${tournament.name}'),
        children: statuses.map((s) {
          final isSelected = current == s.$1;
          return SimpleDialogOption(
            onPressed: () => Navigator.of(ctx).pop(s.$1),
            child: Row(
              children: [
                Icon(
                  isSelected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color:
                      isSelected ? AppColors.primary : AppColors.textSecondary,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.$2,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      Text(s.$3, style: AppTextStyles.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
    if (picked == null || picked == current || !context.mounted) return;
    try {
      final res = await ref.read(apiClientProvider).post(
        ApiConstants.tournamentsStatus,
        data: {'tournament_id': tournament.id, 'status': picked},
      );
      if (context.mounted) {
        showPortalSnackBar(
          context,
          (res['message'] ?? 'Status updated.').toString(),
        );
      }
      final activeStatus = ref.read(tournamentControllerProvider).activeStatus;
      await ref
          .read(tournamentControllerProvider.notifier)
          .fetchTournaments(status: activeStatus);
    } on ApiException catch (e) {
      if (context.mounted) {
        showPortalSnackBar(context, e.message, isError: true);
      }
    } catch (_) {
      if (context.mounted) {
        showPortalSnackBar(
          context,
          'Could not update tournament status.',
          isError: true,
        );
      }
    }
  }

  Future<void> _toggleRegistration(BuildContext context, WidgetRef ref) async {
    final nextEnabled = !tournament.registrationIsOpen;
    try {
      final res = await ref.read(apiClientProvider).post(
        ApiConstants.tournamentsRegistrationToggle,
        data: {'tournament_id': tournament.id, 'enabled': nextEnabled},
      );
      if (context.mounted) {
        showPortalSnackBar(
          context,
          (res['message'] ??
                  (nextEnabled
                      ? 'Registration opened.'
                      : 'Registration closed.'))
              .toString(),
        );
      }
      final activeStatus = ref.read(tournamentControllerProvider).activeStatus;
      await ref
          .read(tournamentControllerProvider.notifier)
          .fetchTournaments(status: activeStatus);
    } on ApiException catch (e) {
      if (context.mounted) {
        showPortalSnackBar(context, e.message, isError: true);
      }
    } catch (_) {
      if (context.mounted) {
        showPortalSnackBar(
          context,
          'Could not toggle registration.',
          isError: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (stageText, progressPercent) = _stageProgress;
    final (statIcon, statVal, statLabel, statColor) = _fourthStat;

    return GestureDetector(
      onTap: isOrganizer
          ? null
          : () => context.pushNamed(
                AppRoutes.playerTournamentDetail,
                extra: tournament,
              ),
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.cardBorder, width: 1),
        ),
        child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Left Section (~30% width): Tournament Banner Artwork
              Expanded(
                flex: 30,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (_isBgmiOrPubg)
                      AppCachedNetworkImage(
                        imageUrl: _bannerUrl,
                        fit: BoxFit.cover,
                        errorWidget: (context, error, stackTrace) =>
                            _buildGameArtworkFallback(),
                      )
                    else
                      _buildGameArtworkFallback(),
                    // Dark gradient overlay for smooth visual blending
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.transparent,
                            AppColors.cardBackground.withValues(alpha: 0.8),
                          ],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Right Section (~70% width): Tournament Content
              Expanded(
                flex: 70,
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top Row: Status Badge + 3-Dot Popup Menu
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          TournamentBadge(status: tournament.status),
                          TournamentPopupMenu(
                            isOrganizer: isOrganizer,
                            hasObsToken:
                                tournament.obsToken?.trim().isNotEmpty ?? false,
                            registrationIsOpen: tournament.registrationIsOpen,
                            onSelected: (action) =>
                                _onMenuAction(context, ref, action),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),

                      // Tournament Title
                      Text(
                        tournament.name,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),

                      // Tournament Info Row: Mode | Type | Start Date (Scrollable if screen is tight)
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.sports_esports_rounded,
                              size: 12,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              tournament.mode.toUpperCase(),
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w600,
                                fontSize: 10,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: Text(
                                '|',
                                style: TextStyle(
                                  color: AppColors.textSecondary.withValues(alpha: 0.4),
                                  fontSize: 10,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.account_tree_rounded,
                              size: 12,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              tournament.tournamentType
                                  .replaceAll('_', ' ')
                                  .toUpperCase(),
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w600,
                                fontSize: 10,
                              ),
                            ),
                            if (tournament.startDate != null) ...[
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                child: Text(
                                  '|',
                                  style: TextStyle(
                                    color: AppColors.textSecondary.withValues(alpha: 0.4),
                                    fontSize: 10,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.calendar_today_rounded,
                                size: 11,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _formatDateShort(tournament.startDate!),
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Statistics Grid (4 Cards in 2x2 layout)
                      Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: TournamentStatCard(
                                  icon: Icons.groups_rounded,
                                  value: '${tournament.maxTeams}',
                                  label: 'Max teams',
                                  iconColor: AppColors.draftStatus,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: TournamentStatCard(
                                  icon: Icons.sports_esports_rounded,
                                  value: tournament.mode.toUpperCase(),
                                  label: 'Mode',
                                  iconColor: AppColors.upcomingStatus,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: TournamentStatCard(
                                  icon: Icons.calendar_today_rounded,
                                  value: _formatDateDayMonth(
                                      tournament.startDate),
                                  label: 'Start Date',
                                  iconColor: AppColors.warning,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: TournamentStatCard(
                                  icon: statIcon,
                                  value: statVal,
                                  label: statLabel,
                                  iconColor: statColor,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Tournament Progress + Primary Action Button Row
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: TournamentProgressBar(
                              status: tournament.status,
                              stageText: stageText,
                              progressPercent: progressPercent,
                            ),
                          ),
                          const SizedBox(width: 10),
                          TournamentActionButton(
                            status: tournament.status,
                            onPressed: () => _onPrimaryAction(context),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }

  String _formatDateShort(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      final months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec'
      ];
      return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
    } catch (_) {
      return iso;
    }
  }

  String _formatDateDayMonth(String? iso) {
    if (iso == null) return '--';
    try {
      final dt = DateTime.parse(iso).toLocal();
      final months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec'
      ];
      return '${dt.day} ${months[dt.month - 1]}';
    } catch (_) {
      return iso;
    }
  }
}
