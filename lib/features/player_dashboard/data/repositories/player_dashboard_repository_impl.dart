import '../../../../core/api/api_exception.dart';
import '../../../../core/network/network_info.dart';
import '../../domain/entities/player_dashboard_entity.dart';
import '../../domain/repositories/player_dashboard_repository.dart';
import '../datasource/player_dashboard_remote_datasource.dart';

class PlayerDashboardRepositoryImpl implements PlayerDashboardRepository {
  PlayerDashboardRepositoryImpl({
    required this.remoteDatasource,
    required this.networkInfo,
  });

  final PlayerDashboardRemoteDatasource remoteDatasource;
  final NetworkInfo networkInfo;

  @override
  Future<PlayerDashboardEntity> getDashboard({int? tournamentId}) async {
    if (!await networkInfo.isConnected) {
      throw ApiException.noInternet();
    }
    return remoteDatasource.getDashboard(tournamentId: tournamentId);
  }
}
