import '../../../../core/api/api_exception.dart';
import '../../../../core/network/network_info.dart';
import '../../domain/entities/player_squad_entity.dart';
import '../../domain/repositories/player_squad_repository.dart';
import '../datasource/player_squad_remote_datasource.dart';

class PlayerSquadRepositoryImpl implements PlayerSquadRepository {
  PlayerSquadRepositoryImpl({
    required this.remoteDatasource,
    required this.networkInfo,
  });

  final PlayerSquadRemoteDatasource remoteDatasource;
  final NetworkInfo networkInfo;

  @override
  Future<PlayerSquadsOverviewEntity> getSquadsOverview() async {
    if (!await networkInfo.isConnected) throw ApiException.noInternet();
    return remoteDatasource.getSquadsOverview();
  }

  @override
  Future<SquadPresetEntity> createPreset(Map<String, dynamic> payload) async {
    if (!await networkInfo.isConnected) throw ApiException.noInternet();
    return remoteDatasource.createPreset(payload);
  }

  @override
  Future<SquadPresetEntity> updatePreset(Map<String, dynamic> payload) async {
    if (!await networkInfo.isConnected) throw ApiException.noInternet();
    return remoteDatasource.updatePreset(payload);
  }

  @override
  Future<void> deletePreset(int presetId) async {
    if (!await networkInfo.isConnected) throw ApiException.noInternet();
    return remoteDatasource.deletePreset(presetId);
  }

  @override
  Future<String> claimSlot(String claimToken) async {
    if (!await networkInfo.isConnected) throw ApiException.noInternet();
    return remoteDatasource.claimSlot(claimToken);
  }

  @override
  Future<String> generateClaimToken({
    required int teamId,
    required int playerId,
  }) async {
    if (!await networkInfo.isConnected) throw ApiException.noInternet();
    return remoteDatasource.generateClaimToken(
      teamId: teamId,
      playerId: playerId,
    );
  }

  @override
  Future<List<SearchedPlayerEntity>> searchPlayers(String query) async {
    if (!await networkInfo.isConnected) throw ApiException.noInternet();
    return remoteDatasource.searchPlayers(query);
  }

  @override
  Future<SquadGameProfileEntity> upsertGameProfile(
    Map<String, dynamic> payload,
  ) async {
    if (!await networkInfo.isConnected) throw ApiException.noInternet();
    return remoteDatasource.upsertGameProfile(payload);
  }

  @override
  Future<void> deleteGameProfile(int profileId) async {
    if (!await networkInfo.isConnected) throw ApiException.noInternet();
    return remoteDatasource.deleteGameProfile(profileId);
  }
}
