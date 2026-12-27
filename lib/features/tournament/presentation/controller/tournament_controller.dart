import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/utils/app_logger.dart';
import '../../domain/entities/tournament_entity.dart';
import '../../domain/entities/tournament_meta_entity.dart';
import '../../domain/usecases/get_tournaments_usecase.dart';
import '../../domain/usecases/create_tournament_usecase.dart';
import '../../domain/usecases/get_tournament_meta_usecase.dart';
import '../../domain/usecases/show_tournament_usecase.dart';
import '../../domain/usecases/update_tournament_usecase.dart';

enum TournamentListStatus { initial, loading, success, empty, error }

enum TournamentCreateStatus { idle, loading, success, error }

enum TournamentMetaStatus { initial, loading, success, error }

enum TournamentUpdateStatus { idle, loading, success, error }

class TournamentState extends Equatable {
  const TournamentState({
    this.listStatus = TournamentListStatus.initial,
    this.createStatus = TournamentCreateStatus.idle,
    this.metaStatus = TournamentMetaStatus.initial,
    this.updateStatus = TournamentUpdateStatus.idle,
    this.tournaments = const [],
    this.meta,
    this.activeStatus,
    this.errorMessage,
    this.fieldErrors = const {},
    int currentPage = 1,
    bool hasMore = true,
    bool isLoadingMore = false,
  })  : _currentPage = currentPage,
        _hasMore = hasMore,
        _isLoadingMore = isLoadingMore;

  final TournamentListStatus listStatus;
  final TournamentCreateStatus createStatus;
  final TournamentMetaStatus metaStatus;
  final TournamentUpdateStatus updateStatus;
  final List<TournamentEntity> tournaments;
  final TournamentMetaEntity? meta;
  final String? activeStatus;
  final String? errorMessage;
  final Map<String, String> fieldErrors;

  final int? _currentPage;
  final bool? _hasMore;
  final bool? _isLoadingMore;

  int get currentPage => _currentPage ?? 1;
  bool get hasMore => _hasMore ?? true;
  bool get isLoadingMore => _isLoadingMore ?? false;

  TournamentState copyWith({
    TournamentListStatus? listStatus,
    TournamentCreateStatus? createStatus,
    TournamentMetaStatus? metaStatus,
    TournamentUpdateStatus? updateStatus,
    List<TournamentEntity>? tournaments,
    TournamentMetaEntity? meta,
    String? activeStatus,
    bool clearStatus = false,
    String? errorMessage,
    Map<String, String>? fieldErrors,
    int? currentPage,
    bool? hasMore,
    bool? isLoadingMore,
    bool clearError = false,
  }) =>
      TournamentState(
        listStatus: listStatus ?? this.listStatus,
        createStatus: createStatus ?? this.createStatus,
        metaStatus: metaStatus ?? this.metaStatus,
        updateStatus: updateStatus ?? this.updateStatus,
        tournaments: tournaments ?? this.tournaments,
        meta: meta ?? this.meta,
        activeStatus: clearStatus ? null : (activeStatus ?? this.activeStatus),
        errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
        fieldErrors: clearError ? const {} : fieldErrors ?? this.fieldErrors,
        currentPage: currentPage ?? this.currentPage,
        hasMore: hasMore ?? this.hasMore,
        isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      );

  @override
  List<Object?> get props => [
        listStatus,
        createStatus,
        metaStatus,
        updateStatus,
        tournaments,
        meta,
        activeStatus,
        errorMessage,
        fieldErrors,
        currentPage,
        hasMore,
        isLoadingMore,
      ];
}

class TournamentController extends Notifier<TournamentState> {
  @override
  TournamentState build() => const TournamentState();

  CreateTournamentUseCase get _createUseCase =>
      ref.read(createTournamentUseCaseProvider);
  GetTournamentsUseCase get _getUseCase =>
      ref.read(getTournamentsUseCaseProvider);
  GetTournamentMetaUseCase get _metaUseCase =>
      ref.read(getTournamentMetaUseCaseProvider);
  ShowTournamentUseCase get _showUseCase =>
      ref.read(showTournamentUseCaseProvider);
  UpdateTournamentUseCase get _updateUseCase =>
      ref.read(updateTournamentUseCaseProvider);

  /// Fetches meta only if not already loaded unless forceRefresh is true.
  Future<void> fetchTournamentMeta({bool forceRefresh = false}) async {
    if (!forceRefresh &&
        (state.metaStatus == TournamentMetaStatus.loading ||
            state.metaStatus == TournamentMetaStatus.success)) {
      return;
    }
    state = state.copyWith(metaStatus: TournamentMetaStatus.loading);
    try {
      final meta = await _metaUseCase();
      state =
          state.copyWith(metaStatus: TournamentMetaStatus.success, meta: meta);
    } on ApiException catch (e) {
      appLogger.e('Fetch tournament meta failed', error: e);
      state = state.copyWith(
        metaStatus: TournamentMetaStatus.error,
        errorMessage: e.message,
      );
    } catch (e) {
      appLogger.e('Unexpected fetch tournament meta error', error: e);
      state = state.copyWith(
        metaStatus: TournamentMetaStatus.error,
        errorMessage: 'Failed to load tournament options.',
      );
    }
  }

  Future<void> fetchTournaments({int perPage = 10, String? status}) async {
    state = state.copyWith(
      listStatus: TournamentListStatus.loading,
      clearError: true,
      currentPage: 1,
      hasMore: true,
      isLoadingMore: false,
      activeStatus: status,
      clearStatus: status == null,
    );
    try {
      final res = await _getUseCase(page: 1, perPage: perPage, status: status);
      state = state.copyWith(
        listStatus: res.items.isEmpty
            ? TournamentListStatus.empty
            : TournamentListStatus.success,
        tournaments: res.items,
        currentPage: res.currentPage,
        hasMore: res.hasMore,
        activeStatus: status,
        clearStatus: status == null,
      );
    } on ApiException catch (e) {
      appLogger.e('Fetch tournaments failed', error: e);
      state = state.copyWith(
        listStatus: TournamentListStatus.error,
        errorMessage: e.message,
      );
    } catch (e) {
      appLogger.e('Unexpected fetch tournaments error', error: e);
      state = state.copyWith(
        listStatus: TournamentListStatus.error,
        errorMessage: 'Failed to load tournaments.',
      );
    }
  }

  Future<void> fetchMoreTournaments({int perPage = 10}) async {
    if (state.isLoadingMore ||
        !state.hasMore ||
        state.listStatus == TournamentListStatus.loading) {
      return;
    }
    state = state.copyWith(isLoadingMore: true);
    try {
      final nextPage = state.currentPage + 1;
      final res = await _getUseCase(
        page: nextPage,
        perPage: perPage,
        status: state.activeStatus,
      );

      if (res.items.isEmpty) {
        state = state.copyWith(
          hasMore: false,
          isLoadingMore: false,
        );
        return;
      }

      final existingIds = state.tournaments.map((t) => t.id).toSet();
      final newItems = res.items.where((t) => !existingIds.contains(t.id)).toList();

      final hasMore = res.hasMore && newItems.isNotEmpty;

      state = state.copyWith(
        tournaments: [...state.tournaments, ...newItems],
        currentPage: res.currentPage,
        hasMore: hasMore,
        isLoadingMore: false,
      );
    } catch (e) {
      appLogger.e('Fetch more tournaments error', error: e);
      state = state.copyWith(isLoadingMore: false);
    }
  }

  Future<bool> createTournament({
    int? gameId,
    required String name,
    required String mode,
    required String tournamentType,
    required int maxTeams,
    required int maxPlayersPerTeam,
    required String startDate,
    required String endDate,
    String? description,
    String? whatsappNumber,
    String? registrationStart,
    String? registrationEnd,
    bool checkInEnabled = false,
    bool allowSubstitute = false,
    bool autoQualify = false,
    String? leaderboardType,
    String? rules,
    String? status,
  }) async {
    state = state.copyWith(
        createStatus: TournamentCreateStatus.loading, clearError: true);
    try {
      final created = await _createUseCase(
        gameId: gameId,
        name: name,
        mode: mode,
        tournamentType: tournamentType,
        maxTeams: maxTeams,
        maxPlayersPerTeam: maxPlayersPerTeam,
        startDate: startDate,
        endDate: endDate,
        description: description,
        whatsappNumber: whatsappNumber,
        registrationStart: registrationStart,
        registrationEnd: registrationEnd,
        checkInEnabled: checkInEnabled,
        allowSubstitute: allowSubstitute,
        autoQualify: autoQualify,
        leaderboardType: leaderboardType,
        rules: rules,
        status: status,
      );
      state = state.copyWith(
        createStatus: TournamentCreateStatus.success,
        tournaments: [created, ...state.tournaments],
        listStatus: TournamentListStatus.success,
      );
      return true;
    } on ApiException catch (e) {
      appLogger.e('Create tournament failed', error: e);
      state = state.copyWith(
        createStatus: TournamentCreateStatus.error,
        errorMessage: e.fieldErrors.isEmpty ? e.message : null,
        fieldErrors: e.fieldErrors,
      );
      return false;
    } catch (e) {
      appLogger.e('Unexpected create tournament error', error: e);
      state = state.copyWith(
        createStatus: TournamentCreateStatus.error,
        errorMessage: 'Failed to create tournament.',
      );
      return false;
    }
  }

  Future<TournamentEntity?> showTournament(int tournamentId) async {
    try {
      return await _showUseCase(tournamentId);
    } on ApiException catch (e) {
      appLogger.e('Show tournament failed', error: e);
      return null;
    } catch (e) {
      appLogger.e('Unexpected show tournament error', error: e);
      return null;
    }
  }

  Future<bool> updateTournament(Map<String, dynamic> data) async {
    state = state.copyWith(
        updateStatus: TournamentUpdateStatus.loading, clearError: true);
    try {
      await _updateUseCase(data);
      // Refresh the list so the updated tournament is reflected.
      final tournamentId = data['tournament_id'] as int?;
      if (tournamentId != null) {
        final updated = state.tournaments.map((t) {
          if (t.id != tournamentId) return t;
          return TournamentEntity(
            id: t.id,
            name: data['name'] as String? ?? t.name,
            slug: t.slug,
            mode: data['mode'] as String? ?? t.mode,
            tournamentType:
                data['tournament_type'] as String? ?? t.tournamentType,
            status: data['status'] as String? ?? t.status,
            maxTeams: data['max_teams'] as int? ?? t.maxTeams,
            maxPlayersPerTeam:
                data['max_players_per_team'] as int? ?? t.maxPlayersPerTeam,
            description: data.containsKey('description')
                ? data['description'] as String?
                : t.description,
            startDate: data['start_date'] as String? ?? t.startDate,
            endDate: data['end_date'] as String? ?? t.endDate,
            registrationStart: data.containsKey('registration_start')
                ? data['registration_start'] as String?
                : t.registrationStart,
            registrationEnd: data.containsKey('registration_end')
                ? data['registration_end'] as String?
                : t.registrationEnd,
            checkInEnabled:
                data['check_in_enabled'] as bool? ?? t.checkInEnabled,
            allowSubstitute:
                data['allow_substitute'] as bool? ?? t.allowSubstitute,
            autoQualify: data['auto_qualify'] as bool? ?? t.autoQualify,
            leaderboardType:
                data['leaderboard_type'] as String? ?? t.leaderboardType,
            rules: data.containsKey('rules')
                ? data['rules'] as String?
                : t.rules,
            createdAt: t.createdAt,
            stages: t.stages,
            gameId: data['game_id'] as int? ?? t.gameId,
            gameName: t.gameName,
            registeredTeamsCount: t.registeredTeamsCount,
            stagesCount: t.stagesCount,
            registrationIsOpen: t.registrationIsOpen,
            registrationLabel: t.registrationLabel,
            organizationName: t.organizationName,
            whatsappNumber: data.containsKey('whatsapp_number')
                ? data['whatsapp_number'] as String?
                : t.whatsappNumber,
            obsToken: t.obsToken,
          );
        }).toList();
        state = state.copyWith(
          updateStatus: TournamentUpdateStatus.success,
          tournaments: updated,
        );
      } else {
        state =
            state.copyWith(updateStatus: TournamentUpdateStatus.success);
      }
      return true;
    } on ApiException catch (e) {
      appLogger.e('Update tournament failed', error: e);
      state = state.copyWith(
        updateStatus: TournamentUpdateStatus.error,
        errorMessage: e.fieldErrors.isEmpty ? e.message : null,
        fieldErrors: e.fieldErrors,
      );
      return false;
    } catch (e) {
      appLogger.e('Unexpected update tournament error', error: e);
      state = state.copyWith(
        updateStatus: TournamentUpdateStatus.error,
        errorMessage: 'Failed to update tournament.',
      );
      return false;
    }
  }

  void clearFieldError(String key) {
    if (!state.fieldErrors.containsKey(key)) return;
    final next = Map<String, String>.from(state.fieldErrors)..remove(key);
    state = state.copyWith(fieldErrors: next);
  }

  void resetCreateStatus() => state =
      state.copyWith(createStatus: TournamentCreateStatus.idle, clearError: true);

  void resetUpdateStatus() => state =
      state.copyWith(updateStatus: TournamentUpdateStatus.idle, clearError: true);
}

final tournamentControllerProvider =
    NotifierProvider<TournamentController, TournamentState>(
  TournamentController.new,
);
