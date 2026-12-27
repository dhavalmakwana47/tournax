import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/utils/app_logger.dart';
import '../../../player_dashboard/presentation/controller/player_dashboard_controller.dart';
import '../../domain/entities/player_match_entity.dart';

class PlayerMatchState extends Equatable {
  const PlayerMatchState({
    this.summary = const MatchCenterSummaryEntity(),
    this.matches = const [],
    this.selectedStatus = 'all',
    this.tournamentId,
    this.tournamentName,
    this.currentPage = 1,
    this.lastPage = 1,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.isRefreshing = false,
    this.isMutating = false,
    this.errorMessage,
  });

  final MatchCenterSummaryEntity summary;
  final List<PlayerMatchEntity> matches;
  final String selectedStatus;
  final int? tournamentId;
  final String? tournamentName;
  final int currentPage;
  final int lastPage;
  final bool isLoading;
  final bool isLoadingMore;
  final bool isRefreshing;
  final bool isMutating;
  final String? errorMessage;

  bool get hasMore => currentPage < lastPage;

  PlayerMatchState copyWith({
    MatchCenterSummaryEntity? summary,
    List<PlayerMatchEntity>? matches,
    String? selectedStatus,
    int? tournamentId,
    String? tournamentName,
    bool clearTournament = false,
    int? currentPage,
    int? lastPage,
    bool? isLoading,
    bool? isLoadingMore,
    bool? isRefreshing,
    bool? isMutating,
    String? errorMessage,
    bool clearError = false,
  }) =>
      PlayerMatchState(
        summary: summary ?? this.summary,
        matches: matches ?? this.matches,
        selectedStatus: selectedStatus ?? this.selectedStatus,
        tournamentId:
            clearTournament ? null : (tournamentId ?? this.tournamentId),
        tournamentName:
            clearTournament ? null : (tournamentName ?? this.tournamentName),
        currentPage: currentPage ?? this.currentPage,
        lastPage: lastPage ?? this.lastPage,
        isLoading: isLoading ?? this.isLoading,
        isLoadingMore: isLoadingMore ?? this.isLoadingMore,
        isRefreshing: isRefreshing ?? this.isRefreshing,
        isMutating: isMutating ?? this.isMutating,
        errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      );

  @override
  List<Object?> get props => [
        summary,
        matches,
        selectedStatus,
        tournamentId,
        tournamentName,
        currentPage,
        lastPage,
        isLoading,
        isLoadingMore,
        isRefreshing,
        isMutating,
        errorMessage,
      ];
}

class PlayerMatchController extends Notifier<PlayerMatchState> {
  @override
  PlayerMatchState build() => const PlayerMatchState();

  Future<void> fetch({
    String? status,
    int? tournamentId,
    String? tournamentName,
    bool updateTournament = false,
    bool refresh = false,
  }) async {
    final target = status ?? state.selectedStatus;
    final effectiveTid =
        updateTournament ? tournamentId : state.tournamentId;
    final effectiveTname =
        updateTournament ? tournamentName : state.tournamentName;
    final hasData =
        state.matches.isNotEmpty && status == null && !updateTournament;

    state = state.copyWith(
      selectedStatus: target,
      tournamentId: effectiveTid,
      tournamentName: effectiveTname,
      clearTournament: updateTournament && effectiveTid == null,
      isLoading: !refresh || !hasData,
      isRefreshing: refresh && hasData,
      clearError: true,
    );

    try {
      final page = await ref.read(playerMatchRepositoryProvider).getMatches(
            status: target,
            page: 1,
            tournamentId: effectiveTid,
          );
      state = state.copyWith(
        summary: page.summary,
        matches: page.matches,
        currentPage: page.currentPage,
        lastPage: page.lastPage,
        isLoading: false,
        isRefreshing: false,
      );
    } on ApiException catch (e) {
      appLogger.e('Fetch player matches failed', error: e);
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        errorMessage: e.message,
      );
    } catch (e, st) {
      appLogger.e('Unexpected fetch matches error', error: e, stackTrace: st);
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        errorMessage: 'Failed to load matches.',
      );
    }
  }

  Future<void> loadMore() async {
    if (state.isLoadingMore || !state.hasMore || state.isLoading) return;
    state = state.copyWith(isLoadingMore: true);
    try {
      final page = await ref.read(playerMatchRepositoryProvider).getMatches(
            status: state.selectedStatus,
            page: state.currentPage + 1,
            tournamentId: state.tournamentId,
          );
      state = state.copyWith(
        summary: page.summary,
        matches: [...state.matches, ...page.matches],
        currentPage: page.currentPage,
        lastPage: page.lastPage,
        isLoadingMore: false,
      );
    } catch (_) {
      state = state.copyWith(isLoadingMore: false);
    }
  }

  Future<(bool ok, String message)> checkIn({
    required int tournamentId,
    required int teamId,
  }) async {
    state = state.copyWith(isMutating: true);
    try {
      final msg = await ref
          .read(playerMatchRepositoryProvider)
          .checkIn(tournamentId: tournamentId, teamId: teamId);
      state = state.copyWith(isMutating: false);
      await fetch(refresh: true);
      ref.read(playerDashboardControllerProvider.notifier).fetch(refresh: true);
      return (true, msg);
    } on ApiException catch (e) {
      state = state.copyWith(isMutating: false);
      return (false, e.message);
    } catch (_) {
      state = state.copyWith(isMutating: false);
      return (false, 'Check-in failed. Please try again.');
    }
  }

  Future<(bool ok, String message)> submitProof({
    required int matchId,
    required int teamId,
    required String type,
    int? claimedRank,
    int? claimedKills,
    String? reason,
    required List<String> imagePaths,
  }) async {
    state = state.copyWith(isMutating: true);
    try {
      final msg = await ref.read(playerMatchRepositoryProvider).submitProof(
            matchId: matchId,
            teamId: teamId,
            type: type,
            claimedRank: claimedRank,
            claimedKills: claimedKills,
            reason: reason,
            imagePaths: imagePaths,
          );
      state = state.copyWith(isMutating: false);
      await fetch(refresh: true);
      return (true, msg);
    } on ApiException catch (e) {
      state = state.copyWith(isMutating: false);
      final first =
          e.fieldErrors.isNotEmpty ? e.fieldErrors.values.first : e.message;
      return (false, first);
    } catch (_) {
      state = state.copyWith(isMutating: false);
      return (false, 'Failed to submit proof screenshots.');
    }
  }
}

final playerMatchControllerProvider =
    NotifierProvider<PlayerMatchController, PlayerMatchState>(
  PlayerMatchController.new,
  dependencies: [],
);
