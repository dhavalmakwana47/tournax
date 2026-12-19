import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_constants.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/utils/app_logger.dart';
import '../../domain/entities/player_dashboard_entity.dart';
import '../models/player_dashboard_model.dart';

abstract interface class PlayerDashboardRemoteDatasource {
  Future<PlayerDashboardEntity> getDashboard({int? tournamentId});
}

class PlayerDashboardRemoteDatasourceImpl
    implements PlayerDashboardRemoteDatasource {
  PlayerDashboardRemoteDatasourceImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<PlayerDashboardEntity> getDashboard({int? tournamentId}) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.playerDashboard,
        data: {
          if (tournamentId != null && tournamentId > 0)
            'tournament_id': tournamentId,
        },
      );
      final data = response['data'] as Map<String, dynamic>?;
      if (data == null) throw ApiException.unexpected();
      return PlayerDashboardModel.fromJson(data);
    } on ApiException {
      rethrow;
    } catch (e, st) {
      appLogger.e('Player dashboard parse error', error: e, stackTrace: st);
      throw ApiException.unexpected();
    }
  }
}
