import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/utils/app_logger.dart';
import '../../domain/entities/player_tournament_detail_entity.dart';
import '../../domain/entities/tournament_entity.dart';
import '../../domain/entities/tournament_stages_entity.dart';
import '../../data/models/tournament_model.dart';
import '../../domain/usecases/get_participated_tournaments_usecase.dart';
import '../../domain/usecases/join_tournament_usecase.dart';
import '../../domain/usecases/leave_tournament_usecase.dart';

enum PlayerTournamentStatus { initial, loading, success, error }

class PlayerTournamentState extends Equatable {
  const PlayerTournamentState({
    this.status = PlayerTournamentStatus.initial,
    this.tournaments = const <TournamentEntity>[],
    this.participatedTournaments = const <TournamentEntity>[],
    this.games = const <PlayerTournamentGameOption>[],
    this.selectedTab = 0,
    this.selectedGameId,
    this.selectedStatus,
    this.searchQuery = '',
    this.registrationOpenOnly = false,
    this.participatedOnly = false,
    this.participationMap = const {},
    this.publicHasMore = false,
    this.publicPage = 1,
    this.participatedHasMore = false,
    this.participatedPage = 1,
    this.isLoadingMore = false,
    this.errorMessage,
    this.actionMessage,
    this.isActionLoading = false,
  });

  final PlayerTournamentStatus status;
  final List<TournamentEntity> tournaments;
  final List<TournamentEntity> participatedTournaments;
  final List<PlayerTournamentGameOption> games;
  final int selectedTab;
  final int? selectedGameId;
  final String? selectedStatus;
  final String searchQuery;
  final bool registrationOpenOnly;
  final bool participatedOnly;
  final Map<int, PlayerTournamentParticipationSummary> participationMap;
  final bool publicHasMore;
  final int publicPage;
  final bool participatedHasMore;
  final int participatedPage;
  final bool isLoadingMore;
  final String? errorMessage;
  final String? actionMessage;
  final bool isActionLoading;

  bool get hasMore => selectedTab == 0 ? publicHasMore : participatedHasMore;

  PlayerTournamentState copyWith({
    PlayerTournamentStatus? status,
    List<TournamentEntity>? tournaments,
    List<TournamentEntity>? participatedTournaments,
    List<PlayerTournamentGameOption>? games,
    int? selectedTab,
    int? selectedGameId,
    bool clearGameId = false,
    String? selectedStatus,
    bool clearStatus = false,
    String? searchQuery,
    bool? registrationOpenOnly,
    bool? participatedOnly,
    Map<int, PlayerTournamentParticipationSummary>? participationMap,
    bool? publicHasMore,
    int? publicPage,
    bool? participatedHasMore,
    int? participatedPage,
    bool? isLoadingMore,
    String? errorMessage,
    String? actionMessage,
    bool? isActionLoading,
    bool clearError = false,
    bool clearActionMessage = false,
  }) {
    return PlayerTournamentState(
      status: status ?? this.status,
      tournaments: tournaments ?? this.tournaments,
      participatedTournaments:
          participatedTournaments ?? this.participatedTournaments,
      games: games ?? this.games,
      selectedTab: selectedTab ?? this.selectedTab,
      selectedGameId:
          clearGameId ? null : (selectedGameId ?? this.selectedGameId),
      selectedStatus:
          clearStatus ? null : (selectedStatus ?? this.selectedStatus),
      searchQuery: searchQuery ?? this.searchQuery,
      registrationOpenOnly: registrationOpenOnly ?? this.registrationOpenOnly,
      participatedOnly: participatedOnly ?? this.participatedOnly,
      participationMap: participationMap ?? this.participationMap,
      publicHasMore: publicHasMore ?? this.publicHasMore,
      publicPage: publicPage ?? this.publicPage,
      participatedHasMore: participatedHasMore ?? this.participatedHasMore,
      participatedPage: participatedPage ?? this.participatedPage,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      actionMessage:
          clearActionMessage ? null : actionMessage ?? this.actionMessage,
      isActionLoading: isActionLoading ?? this.isActionLoading,
    );
  }

  @override
  List<Object?> get props => [
        status,
        tournaments,
        participatedTournaments,
        games,
        selectedTab,
        selectedGameId,
        selectedStatus,
        searchQuery,
        registrationOpenOnly,
        participatedOnly,
        participationMap,
        publicHasMore,
        publicPage,
        participatedHasMore,
        participatedPage,
        isLoadingMore,
        errorMessage,
        actionMessage,
        isActionLoading,
      ];
}

class PlayerTournamentController extends Notifier<PlayerTournamentState> {
  @override
  PlayerTournamentState build() => const PlayerTournamentState();

  GetParticipatedTournamentsUseCase get _getParticipatedUseCase =>
      ref.read(getParticipatedTournamentsUseCaseProvider);
  JoinTournamentUseCase get _joinUseCase =>
      ref.read(joinTournamentUseCaseProvider);
  LeaveTournamentUseCase get _leaveUseCase =>
      ref.read(leaveTournamentUseCaseProvider);

  TournamentEntity _mapModel(TournamentModel m) => TournamentEntity(
        id: m.id,
        name: m.name,
        slug: m.slug,
        mode: m.mode,
        tournamentType: m.tournamentType,
        status: m.status,
        maxTeams: m.maxTeams,
        maxPlayersPerTeam: m.maxPlayersPerTeam,
        description: m.description,
        startDate: m.startDate,
        endDate: m.endDate,
        registrationStart: m.registrationStart,
        registrationEnd: m.registrationEnd,
        checkInEnabled: m.checkInEnabled,
        allowSubstitute: m.allowSubstitute,
        autoQualify: m.autoQualify,
        leaderboardType: m.leaderboardType,
        rules: m.rules,
        createdAt: m.createdAt,
        stages: m.stages != null
            ? TournamentStagesEntity(
                total: m.stages!.total,
                completed: m.stages!.completed,
                completedPercentage: m.stages!.completedPercentage,
              )
            : null,
        gameId: m.gameId,
        gameName: m.gameName,
        registeredTeamsCount: m.registeredTeamsCount,
        stagesCount: m.stagesCount,
        registrationIsOpen: m.registrationIsOpen,
        registrationLabel: m.registrationLabel,
        organizationName: m.organizationName,
        whatsappNumber: m.whatsappNumber,
      );

  List<TournamentEntity> _dedupeAppend(
    List<TournamentEntity> existing,
    List<TournamentEntity> incoming,
  ) {
    final seen = <int>{for (final item in existing) item.id};
    final result = List<TournamentEntity>.from(existing);
    for (final item in incoming) {
      if (seen.add(item.id)) {
        result.add(item);
      }
    }
    return result;
  }

  void selectTab(int index) {
    state = state.copyWith(selectedTab: index, clearError: true);
    if (index == 0 && state.tournaments.isEmpty) {
      fetchPublicTournaments(refresh: true);
    }
  }

  Future<void> selectGame(int? gameId) async {
    state = state.copyWith(
      selectedGameId: gameId,
      clearGameId: gameId == null,
      clearError: true,
    );
    await fetchPublicTournaments(refresh: true);
  }

  Future<void> toggleRegistrationOpen() async {
    state = state.copyWith(
      registrationOpenOnly: !state.registrationOpenOnly,
      clearError: true,
    );
    await fetchPublicTournaments(refresh: true);
  }

  Future<void> toggleParticipatedOnly() async {
    state = state.copyWith(
      participatedOnly: !state.participatedOnly,
      clearError: true,
    );
    await fetchPublicTournaments(refresh: true);
  }

  Future<void> resetAllFilters() async {
    state = state.copyWith(
      clearGameId: true,
      clearStatus: true,
      searchQuery: '',
      registrationOpenOnly: false,
      participatedOnly: false,
      clearError: true,
    );
    await fetchPublicTournaments(refresh: true);
  }

  Future<void> fetchPublicTournaments({
    bool refresh = true,
    String? status,
    String? search,
    bool updateFilters = false,
  }) async {
    final effectiveStatus = updateFilters ? status : (status ?? state.selectedStatus);
    final effectiveSearch = updateFilters ? (search ?? '') : (search ?? state.searchQuery);

    if (refresh) {
      state = state.copyWith(
        status: state.tournaments.isEmpty
            ? PlayerTournamentStatus.loading
            : state.status,
        selectedStatus: effectiveStatus,
        clearStatus: effectiveStatus == null,
        searchQuery: effectiveSearch,
        publicPage: 1,
        isLoadingMore: false,
        clearError: true,
      );
    }

    try {
      final res = await ref
          .read(playerTournamentRemoteDatasourceProvider)
          .getPublicTournaments(
            page: refresh ? 1 : state.publicPage,
            status: effectiveStatus,
            search: effectiveSearch.isEmpty ? null : effectiveSearch,
            gameId: state.selectedGameId,
            registrationOpen: state.registrationOpenOnly ? true : null,
            participatedOnly: state.participatedOnly ? true : null,
          );

      final entities = res.items.map(_mapModel).toList();
      final mergedParticipation = refresh
          ? res.participation
          : {...state.participationMap, ...res.participation};

      state = state.copyWith(
        status: PlayerTournamentStatus.success,
        tournaments:
            refresh ? entities : _dedupeAppend(state.tournaments, entities),
        games: res.games.isNotEmpty ? res.games : state.games,
        participationMap: mergedParticipation,
        publicHasMore: res.hasMore,
        publicPage: res.currentPage,
        isLoadingMore: false,
      );
    } on ApiException catch (e) {
      appLogger.e('Fetch player public tournaments failed', error: e);
      state = state.copyWith(
        status: PlayerTournamentStatus.error,
        isLoadingMore: false,
        errorMessage: e.message,
      );
    } catch (e) {
      appLogger.e('Unexpected player public tournaments error', error: e);
      state = state.copyWith(
        status: PlayerTournamentStatus.error,
        isLoadingMore: false,
        errorMessage: 'Failed to load tournaments.',
      );
    }
  }

  Future<void> loadMorePublicTournaments() async {
    if (state.isLoadingMore ||
        !state.publicHasMore ||
        state.status == PlayerTournamentStatus.loading) {
      return;
    }

    state = state.copyWith(isLoadingMore: true);
    try {
      final res = await ref
          .read(playerTournamentRemoteDatasourceProvider)
          .getPublicTournaments(
            page: state.publicPage + 1,
            status: state.selectedStatus,
            search: state.searchQuery.isEmpty ? null : state.searchQuery,
            gameId: state.selectedGameId,
            registrationOpen: state.registrationOpenOnly ? true : null,
            participatedOnly: state.participatedOnly ? true : null,
          );

      final entities = res.items.map(_mapModel).toList();
      state = state.copyWith(
        status: PlayerTournamentStatus.success,
        tournaments: _dedupeAppend(state.tournaments, entities),
        games: res.games.isNotEmpty ? res.games : state.games,
        participationMap: {...state.participationMap, ...res.participation},
        publicHasMore: res.hasMore,
        publicPage: res.currentPage,
        isLoadingMore: false,
      );
    } on ApiException catch (e) {
      appLogger.e('Load more public tournaments failed', error: e);
      state = state.copyWith(isLoadingMore: false);
    } catch (_) {
      state = state.copyWith(isLoadingMore: false);
    }
  }

  Future<void> fetchParticipatedTournaments({
    bool refresh = true,
    String? status,
  }) async {
    if (refresh) {
      state = state.copyWith(
        status: state.participatedTournaments.isEmpty
            ? PlayerTournamentStatus.loading
            : state.status,
        participatedPage: 1,
        clearError: true,
      );
    }

    try {
      final res = await _getParticipatedUseCase(
        page: refresh ? 1 : state.participatedPage,
        status: status,
      );

      final List<TournamentEntity> entities = res.items;

      state = state.copyWith(
        status: PlayerTournamentStatus.success,
        participatedTournaments: refresh
            ? entities
            : _dedupeAppend(state.participatedTournaments, entities),
        participatedHasMore: res.hasMore,
        participatedPage: res.currentPage,
      );
    } on ApiException catch (e) {
      appLogger.e('Fetch participated tournaments failed', error: e);
      state = state.copyWith(
        status: PlayerTournamentStatus.error,
        errorMessage: e.message,
      );
    } catch (e) {
      appLogger.e('Unexpected participated tournaments error', error: e);
      state = state.copyWith(
        status: PlayerTournamentStatus.error,
        errorMessage: 'Failed to load participated tournaments.',
      );
    }
  }

  Future<bool> joinTournament({
    required int tournamentId,
    required int teamId,
  }) async {
    state = state.copyWith(isActionLoading: true, clearActionMessage: true);
    try {
      final res = await _joinUseCase(
        tournamentId: tournamentId,
        teamId: teamId,
      );
      final msg =
          res['message'] as String? ?? 'Joined tournament successfully!';
      state = state.copyWith(
        isActionLoading: false,
        actionMessage: msg,
      );
      return true;
    } on ApiException catch (e) {
      appLogger.e('Join tournament failed', error: e);
      state = state.copyWith(
        isActionLoading: false,
        errorMessage: e.message,
      );
      return false;
    } catch (e) {
      appLogger.e('Unexpected join tournament error', error: e);
      state = state.copyWith(
        isActionLoading: false,
        errorMessage: 'Failed to join tournament.',
      );
      return false;
    }
  }

  Future<(bool, String)> checkInTournament({
    required int tournamentId,
    required int teamId,
  }) async {
    state = state.copyWith(isActionLoading: true, clearActionMessage: true);
    try {
      final msg = await ref
          .read(playerTournamentRemoteDatasourceProvider)
          .checkIn(tournamentId: tournamentId, teamId: teamId);
      state = state.copyWith(isActionLoading: false, actionMessage: msg);
      return (true, msg);
    } on ApiException catch (e) {
      appLogger.e('Tournament check-in failed', error: e);
      state = state.copyWith(isActionLoading: false, errorMessage: e.message);
      return (false, e.message);
    } catch (e) {
      appLogger.e('Unexpected tournament check-in error', error: e);
      state = state.copyWith(
        isActionLoading: false,
        errorMessage: 'Failed to check in.',
      );
      return (false, 'Failed to check in.');
    }
  }

  Future<(bool, String)> leaveTournamentWithMessage({
    required int tournamentId,
    required int teamId,
  }) async {
    state = state.copyWith(isActionLoading: true, clearActionMessage: true);
    try {
      final msg = await _leaveUseCase(
        tournamentId: tournamentId,
        teamId: teamId,
      );
      state = state.copyWith(
        isActionLoading: false,
        actionMessage: msg,
      );
      return (true, msg);
    } on ApiException catch (e) {
      appLogger.e('Leave tournament failed', error: e);
      state = state.copyWith(
        isActionLoading: false,
        errorMessage: e.message,
      );
      return (false, e.message);
    } catch (e) {
      appLogger.e('Unexpected leave tournament error', error: e);
      state = state.copyWith(
        isActionLoading: false,
        errorMessage: 'Failed to leave tournament.',
      );
      return (false, 'Failed to leave tournament.');
    }
  }

  Future<bool> leaveTournament({
    required int tournamentId,
    required int teamId,
  }) async {
    final (ok, _) = await leaveTournamentWithMessage(
      tournamentId: tournamentId,
      teamId: teamId,
    );
    return ok;
  }
}

final playerTournamentControllerProvider =
    NotifierProvider<PlayerTournamentController, PlayerTournamentState>(
  PlayerTournamentController.new,
  dependencies: [],
);
