import '../entities/player_dashboard_entity.dart';
import '../repositories/player_dashboard_repository.dart';

class GetPlayerDashboardUseCase {
  GetPlayerDashboardUseCase(this._repository);

  final PlayerDashboardRepository _repository;

  Future<PlayerDashboardEntity> call({int? tournamentId}) =>
      _repository.getDashboard(tournamentId: tournamentId);
}
