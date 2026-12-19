import '../entities/player_dashboard_entity.dart';

abstract interface class PlayerDashboardRepository {
  Future<PlayerDashboardEntity> getDashboard({int? tournamentId});
}
