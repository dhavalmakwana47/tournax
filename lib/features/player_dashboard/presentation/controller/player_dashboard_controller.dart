import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/utils/app_logger.dart';
import '../../domain/entities/player_dashboard_entity.dart';

enum PlayerDashboardStatus { initial, loading, success, error }

class PlayerDashboardState extends Equatable {
  const PlayerDashboardState({
    this.status = PlayerDashboardStatus.initial,
    this.dashboard,
    this.errorMessage,
    this.isRefreshing = false,
  });

  final PlayerDashboardStatus status;
  final PlayerDashboardEntity? dashboard;
  final String? errorMessage;
  final bool isRefreshing;

  PlayerDashboardState copyWith({
    PlayerDashboardStatus? status,
    PlayerDashboardEntity? dashboard,
    String? errorMessage,
    bool? isRefreshing,
    bool clearError = false,
  }) =>
      PlayerDashboardState(
        status: status ?? this.status,
        dashboard: dashboard ?? this.dashboard,
        errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
        isRefreshing: isRefreshing ?? this.isRefreshing,
      );

  @override
  List<Object?> get props => [status, dashboard, errorMessage, isRefreshing];
}

class PlayerDashboardController extends Notifier<PlayerDashboardState> {
  @override
  PlayerDashboardState build() => const PlayerDashboardState();

  Future<void> fetch({bool refresh = false, int? tournamentId}) async {
    if (refresh && state.dashboard != null) {
      state = state.copyWith(isRefreshing: true, clearError: true);
    } else if (state.dashboard == null || refresh) {
      state = state.copyWith(
        status: PlayerDashboardStatus.loading,
        clearError: true,
      );
    }

    try {
      final dashboard = await ref
          .read(getPlayerDashboardUseCaseProvider)
          .call(tournamentId: tournamentId);
      state = state.copyWith(
        status: PlayerDashboardStatus.success,
        dashboard: dashboard,
        isRefreshing: false,
      );
    } on ApiException catch (e) {
      appLogger.e('Fetch player dashboard failed', error: e);
      state = state.copyWith(
        status: state.dashboard != null
            ? PlayerDashboardStatus.success
            : PlayerDashboardStatus.error,
        errorMessage: e.message,
        isRefreshing: false,
      );
    } catch (e, st) {
      appLogger.e('Unexpected player dashboard error', error: e, stackTrace: st);
      state = state.copyWith(
        status: state.dashboard != null
            ? PlayerDashboardStatus.success
            : PlayerDashboardStatus.error,
        errorMessage: 'Failed to load dashboard.',
        isRefreshing: false,
      );
    }
  }
}

final playerDashboardControllerProvider =
    NotifierProvider<PlayerDashboardController, PlayerDashboardState>(
  PlayerDashboardController.new,
  dependencies: [],
);
