import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tournax/core/routes/app_router.dart';
import 'package:tournax/core/routes/route_args.dart';
import 'package:tournax/core/theme/app_colors.dart';
import 'package:tournax/core/theme/app_spacing.dart';
import 'package:tournax/core/theme/app_text_styles.dart';
import 'package:tournax/core/widgets/portal_ui.dart';
import 'package:tournax/features/player_requests/presentation/widgets/tournament_lookup_sheet.dart';
import 'package:tournax/features/player_scrims/presentation/pages/player_scrims_page.dart';
import 'package:tournax/features/tournament/domain/entities/tournament_entity.dart';
import 'package:tournax/features/tournament/presentation/controller/player_tournament_controller.dart';
import 'package:tournax/features/tournament/presentation/widgets/player_tournament_card.dart';
import 'package:tournax/features/tournament/presentation/widgets/tournament_status_chip.dart';

class PlayerTournamentListPage extends ConsumerStatefulWidget {
  const PlayerTournamentListPage({super.key});

  @override
  ConsumerState<PlayerTournamentListPage> createState() =>
      _PlayerTournamentListPageState();
}

class _PlayerTournamentListPageState
    extends ConsumerState<PlayerTournamentListPage> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _searchDebounceTimer;
  String _selectedStatus = 'All';
  String _searchQuery = '';
  int? _checkingInTournamentId;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(playerTournamentControllerProvider.notifier)
          .fetchPublicTournaments(refresh: true);
    });
  }

  void _onScroll() {
    if (_scrollController.hasClients &&
        _scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 250) {
      ref
          .read(playerTournamentControllerProvider.notifier)
          .loadMorePublicTournaments();
    }
  }

  Future<void> _fetchTournaments({bool refresh = true}) {
    final notifier = ref.read(playerTournamentControllerProvider.notifier);
    final statusParam = _selectedStatus.toLowerCase() == 'all'
        ? null
        : _selectedStatus.toLowerCase();

    return notifier.fetchPublicTournaments(
      refresh: refresh,
      status: statusParam,
      search: _searchQuery.trim(),
      updateFilters: true,
    );
  }

  void _onSearchQueryChanged(String q) {
    _searchQuery = q;
    setState(() {});
    _searchDebounceTimer?.cancel();
    _searchDebounceTimer = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      _fetchTournaments(refresh: true);
    });
  }

  void _onStatusSelected(String status) {
    setState(() => _selectedStatus = status);
    _fetchTournaments(refresh: true);
  }

  Future<void> _resetFilters() async {
    _searchDebounceTimer?.cancel();
    _searchController.clear();
    setState(() {
      _selectedStatus = 'All';
      _searchQuery = '';
    });
    await ref
        .read(playerTournamentControllerProvider.notifier)
        .resetAllFilters();
  }

  Future<void> _openDetails(TournamentEntity tournament) async {
    await context.pushNamed(
      AppRoutes.playerTournamentDetail,
      extra: tournament,
    );
    if (mounted) _fetchTournaments(refresh: true);
  }

  Future<void> _openParticipate(TournamentEntity tournament) async {
    await context.pushNamed(
      AppRoutes.playerTournamentApply,
      extra: TournamentApplyArgs(
        tournamentId: tournament.id,
        tournamentName: tournament.name,
      ),
    );
    if (mounted) _fetchTournaments(refresh: true);
  }

  Future<void> _handleCheckIn(TournamentEntity tournament, int teamId) async {
    setState(() => _checkingInTournamentId = tournament.id);
    final (ok, msg) = await ref
        .read(playerTournamentControllerProvider.notifier)
        .checkInTournament(tournamentId: tournament.id, teamId: teamId);
    if (!mounted) return;
    setState(() => _checkingInTournamentId = null);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textPrimary),
        ),
        backgroundColor: ok ? AppColors.success : AppColors.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
    if (ok) _fetchTournaments(refresh: true);
  }

  Color _statusDotColor(String status) {
    switch (status.toLowerCase()) {
      case 'published':
        return AppColors.upcomingStatus;
      case 'live':
        return AppColors.liveStatus;
      case 'completed':
        return AppColors.completedStatus;
      default:
        return AppColors.primary;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    _searchDebounceTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(playerTournamentControllerProvider);
    final notifier = ref.read(playerTournamentControllerProvider.notifier);

    return Column(
      children: [
        // Top Segmented Switcher: Tournaments | Scrims
        Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(
              bottom: BorderSide(color: AppColors.divider, width: 1),
            ),
          ),
          child: ResponsivePageBody(
            maxWidth: 1080,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                PortalBreakpoints.horizontalPadding(context),
                AppSpacing.sm,
                PortalBreakpoints.horizontalPadding(context),
                AppSpacing.sm,
              ),
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _SegmentedTabButton(
                        title: 'Tournaments',
                        icon: Icons.emoji_events_rounded,
                        isSelected: state.selectedTab == 0,
                        onTap: () => notifier.selectTab(0),
                      ),
                    ),
                    const SizedBox(width: 3),
                    Expanded(
                      child: _SegmentedTabButton(
                        title: 'Scrims',
                        icon: Icons.sports_esports_rounded,
                        isSelected: state.selectedTab == 1,
                        onTap: () => notifier.selectTab(1),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        Expanded(
          child: state.selectedTab == 1
              ? const PlayerScrimsPage(embedded: true)
              : _buildTournamentsTab(state, notifier),
        ),
      ],
    );
  }

  Widget _buildTournamentsTab(
    PlayerTournamentState state,
    PlayerTournamentController notifier,
  ) {
    final hPad = PortalBreakpoints.horizontalPadding(context);
    return Column(
      children: [
        // Compact search + quick actions + filters
        Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(
              bottom: BorderSide(color: AppColors.divider, width: 1),
            ),
          ),
          child: ResponsivePageBody(
            maxWidth: 1080,
            child: Padding(
              padding: EdgeInsets.fromLTRB(hPad, AppSpacing.sm, hPad, AppSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 40,
                      child: TextField(
                        controller: _searchController,
                        onChanged: _onSearchQueryChanged,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (q) {
                          _searchDebounceTimer?.cancel();
                          _searchQuery = q;
                          _fetchTournaments(refresh: true);
                        },
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textPrimary,
                          fontSize: 13,
                        ),
                        maxLines: 1,
                        textAlignVertical: TextAlignVertical.center,
                        decoration: InputDecoration(
                          hintText: 'Search tournaments...',
                          isDense: true,
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  onPressed: () {
                                    _searchController.clear();
                                    _onSearchQueryChanged('');
                                  },
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 16,
                                  ),
                                )
                              : null,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 10,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _IconActionButton(
                    icon: Icons.assignment_outlined,
                    tooltip: 'My Registrations',
                    color: AppColors.primary,
                    onTap: () async {
                      await context.pushNamed(AppRoutes.playerRequests);
                      if (mounted) _fetchTournaments(refresh: true);
                    },
                  ),
                  const SizedBox(width: 6),
                  _IconActionButton(
                    icon: Icons.qr_code_scanner_rounded,
                    tooltip: 'Track by Code',
                    color: AppColors.success,
                    onTap: () => showTournamentLookupSheet(context, ref),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs + 4),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: TournamentStatusChip(
                        label: 'My Events',
                        dotColor: AppColors.primary,
                        isSelected: state.participatedOnly,
                        compact: true,
                        onTap: () => notifier.toggleParticipatedOnly(),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: TournamentStatusChip(
                        label: 'Reg Open',
                        dotColor: AppColors.success,
                        isSelected: state.registrationOpenOnly,
                        compact: true,
                        onTap: () => notifier.toggleRegistrationOpen(),
                      ),
                    ),
                    for (final status in [
                      'All',
                      'Published',
                      'Live',
                      'Completed',
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: TournamentStatusChip(
                          label: status,
                          dotColor: _statusDotColor(status),
                          isSelected: _selectedStatus == status,
                          compact: true,
                          onTap: () => _onStatusSelected(status),
                        ),
                      ),
                  ],
                ),
              ),
              if (state.games.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs + 2),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _GameFilterChip(
                        label: 'All Games',
                        selected: state.selectedGameId == null,
                        onTap: () => notifier.selectGame(null),
                      ),
                      ...state.games.map(
                        (game) => Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: _GameFilterChip(
                            label: game.name,
                            selected: state.selectedGameId == game.id,
                            onTap: () => notifier.selectGame(game.id),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
          ),
        ),

        Expanded(
          child: RefreshIndicator(
            onRefresh: () => _fetchTournaments(refresh: true),
            color: AppColors.primary,
            backgroundColor: AppColors.cardBackground,
            child: _buildContent(state, notifier),
          ),
        ),
      ],
    );
  }

  Widget _buildContent(
    PlayerTournamentState state,
    PlayerTournamentController notifier,
  ) {
    final list = state.tournaments;

    if (state.status == PlayerTournamentStatus.loading && list.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (state.status == PlayerTournamentStatus.error && list.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 48),
          PortalStateView.error(
            message: state.errorMessage ?? 'Failed to load tournaments.',
            onRetry: () => _fetchTournaments(refresh: true),
          ),
        ],
      );
    }

    if (list.isEmpty) {
      final hasFilters = _selectedStatus != 'All' ||
          _searchQuery.trim().isNotEmpty ||
          state.selectedGameId != null ||
          state.registrationOpenOnly ||
          state.participatedOnly;

      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 40),
          PortalStateView(
            icon: state.participatedOnly
                ? Icons.how_to_reg_outlined
                : Icons.emoji_events_outlined,
            title: state.participatedOnly
                ? 'No joined or applied tournaments'
                : 'No tournaments found',
            message: hasFilters
                ? 'Clear your filters to browse all public tournaments.'
                : 'Check back soon or browse open scrim lobbies!',
            actionLabel: hasFilters ? 'Reset Filters' : 'Browse Scrims',
            actionIcon: hasFilters
                ? Icons.filter_alt_off_rounded
                : Icons.sports_esports_rounded,
            onAction: hasFilters
                ? () {
                    _resetFilters();
                  }
                : () => notifier.selectTab(1),
          ),
        ],
      );
    }

    final hPad = PortalBreakpoints.horizontalPadding(context);
    final twoCols = PortalBreakpoints.isTablet(context);

    Widget buildCard(TournamentEntity t) {
      final p = state.participationMap[t.id];
      return PlayerTournamentCard(
        tournament: t,
        participation: p,
        isBusy: _checkingInTournamentId == t.id,
        onOpenDetails: () => _openDetails(t),
        onParticipate: () => _openParticipate(t),
        onViewRegistrations: () async {
          await context.pushNamed(AppRoutes.playerRequests);
          if (mounted) _fetchTournaments(refresh: true);
        },
        onOpenStandings: () => context.pushNamed(
          AppRoutes.leaderboard,
          extra: LeaderboardArgs(
            tournament: t,
            type: LeaderboardType.tournament,
            id: t.id,
            name: t.name,
          ),
        ),
        onOpenMatchCenter: () => context.pushNamed(
          AppRoutes.playerMatches,
          extra: PlayerMatchesArgs(
            tournamentId: t.id,
            tournamentName: t.name,
          ),
        ),
        onCheckIn: p?.canCheckIn == true && p?.teamId != null
            ? () => _handleCheckIn(t, p!.teamId!)
            : null,
      );
    }

    final rowCount = twoCols ? (list.length / 2).ceil() : list.length;

    return ResponsivePageBody(
      maxWidth: 1080,
      child: ListView.separated(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(hPad, AppSpacing.md, hPad, AppSpacing.xl),
        itemCount: rowCount + (state.isLoadingMore ? 1 : 0),
        separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm + 4),
        itemBuilder: (context, index) {
          if (index >= rowCount) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            );
          }
          if (!twoCols) return buildCard(list[index]);
          final first = list[index * 2];
          final secondIdx = index * 2 + 1;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: buildCard(first)),
              const SizedBox(width: AppSpacing.sm + 4),
              Expanded(
                child: secondIdx < list.length
                    ? buildCard(list[secondIdx])
                    : const SizedBox.shrink(),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SegmentedTabButton extends StatelessWidget {
  const _SegmentedTabButton({
    required this.title,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.sm + 1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? Colors.white : AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white : AppColors.textSecondary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IconActionButton extends StatelessWidget {
  const _IconActionButton({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withValues(alpha: 0.35)),
          ),
          child: Icon(icon, size: 18, color: color),
        ),
      ),
    );
  }
}

class _GameFilterChip extends StatelessWidget {
  const _GameFilterChip({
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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.2)
              : AppColors.cardBackground,
          borderRadius: BorderRadius.circular(AppRadius.full),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.cardBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: selected ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
