import '../../../../core/api/api_exception.dart';
import '../../../../core/network/network_info.dart';
import '../../domain/entities/player_match_entity.dart';
import '../../domain/repositories/player_match_repository.dart';
import '../datasource/player_match_remote_datasource.dart';

class PlayerMatchRepositoryImpl implements PlayerMatchRepository {
  PlayerMatchRepositoryImpl({
    required this.remoteDatasource,
    required this.networkInfo,
  });

  final PlayerMatchRemoteDatasource remoteDatasource;
  final NetworkInfo networkInfo;

  @override
  Future<MatchCenterPageEntity> getMatches({
    String status = 'all',
    String type = 'all',
    String action = 'all',
    int page = 1,
    String? search,
    int? tournamentId,
  }) async {
    if (!await networkInfo.isConnected) throw ApiException.noInternet();
    return remoteDatasource.getMatches(
      status: status,
      type: type,
      action: action,
      page: page,
      search: search,
      tournamentId: tournamentId,
    );
  }

  @override
  Future<PlayerMatchEntity> showMatch(int matchId) async {
    if (!await networkInfo.isConnected) throw ApiException.noInternet();
    return remoteDatasource.showMatch(matchId);
  }

  @override
  Future<String> checkIn({
    required int tournamentId,
    required int teamId,
  }) async {
    if (!await networkInfo.isConnected) throw ApiException.noInternet();
    return remoteDatasource.checkIn(tournamentId: tournamentId, teamId: teamId);
  }

  @override
  Future<String> submitProof({
    required int matchId,
    required int teamId,
    required String type,
    int? claimedRank,
    int? claimedKills,
    String? reason,
    required List<String> imagePaths,
  }) async {
    if (!await networkInfo.isConnected) throw ApiException.noInternet();
    return remoteDatasource.submitProof(
      matchId: matchId,
      teamId: teamId,
      type: type,
      claimedRank: claimedRank,
      claimedKills: claimedKills,
      reason: reason,
      imagePaths: imagePaths,
    );
  }
}
