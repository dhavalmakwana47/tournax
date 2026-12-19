import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_constants.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/utils/app_logger.dart';
import '../../domain/entities/player_squad_entity.dart';
import '../models/player_squad_model.dart';

abstract interface class PlayerSquadRemoteDatasource {
  Future<PlayerSquadsOverviewEntity> getSquadsOverview();
  Future<SquadPresetEntity> createPreset(Map<String, dynamic> payload);
  Future<SquadPresetEntity> updatePreset(Map<String, dynamic> payload);
  Future<void> deletePreset(int presetId);
  Future<String> claimSlot(String claimToken);
  Future<String> generateClaimToken({required int teamId, required int playerId});
  Future<List<SearchedPlayerEntity>> searchPlayers(String query);
  Future<SquadGameProfileEntity> upsertGameProfile(Map<String, dynamic> payload);
  Future<void> deleteGameProfile(int profileId);
}

class PlayerSquadRemoteDatasourceImpl implements PlayerSquadRemoteDatasource {
  PlayerSquadRemoteDatasourceImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<PlayerSquadsOverviewEntity> getSquadsOverview() async {
    try {
      final response = await _apiClient.post(ApiConstants.playerSquads);
      final data = response['data'] as Map<String, dynamic>?;
      if (data == null) throw ApiException.unexpected();
      return PlayerSquadModel.parseOverview(data);
    } on ApiException {
      rethrow;
    } catch (e, st) {
      appLogger.e('Player squads parse error', error: e, stackTrace: st);
      throw ApiException.unexpected();
    }
  }

  @override
  Future<SquadPresetEntity> createPreset(Map<String, dynamic> payload) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.playerSquadsPresets,
        data: payload,
      );
      final data = response['data'] as Map<String, dynamic>?;
      if (data == null) throw ApiException.unexpected();
      return PlayerSquadModel.parsePreset(data);
    } on ApiException {
      rethrow;
    } catch (e, st) {
      appLogger.e('Create preset error', error: e, stackTrace: st);
      throw ApiException.unexpected();
    }
  }

  @override
  Future<SquadPresetEntity> updatePreset(Map<String, dynamic> payload) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.playerSquadsPresetsUpdate,
        data: payload,
      );
      final data = response['data'] as Map<String, dynamic>?;
      if (data == null) throw ApiException.unexpected();
      return PlayerSquadModel.parsePreset(data);
    } on ApiException {
      rethrow;
    } catch (e, st) {
      appLogger.e('Update preset error', error: e, stackTrace: st);
      throw ApiException.unexpected();
    }
  }

  @override
  Future<void> deletePreset(int presetId) async {
    try {
      await _apiClient.post(
        ApiConstants.playerSquadsPresetsDelete,
        data: {'preset_id': presetId},
      );
    } on ApiException {
      rethrow;
    } catch (e, st) {
      appLogger.e('Delete preset error', error: e, stackTrace: st);
      throw ApiException.unexpected();
    }
  }

  @override
  Future<String> claimSlot(String claimToken) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.playerSquadsClaim,
        data: {'claim_token': claimToken.trim()},
      );
      return response['message'] as String? ?? 'Roster slot claimed!';
    } on ApiException {
      rethrow;
    } catch (e, st) {
      appLogger.e('Claim slot error', error: e, stackTrace: st);
      throw ApiException.unexpected();
    }
  }

  @override
  Future<String> generateClaimToken({
    required int teamId,
    required int playerId,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.playerSquadsClaimToken,
        data: {'team_id': teamId, 'player_id': playerId},
      );
      final data = response['data'] as Map<String, dynamic>?;
      final token = data?['claim_token'] as String?;
      if (token == null || token.isEmpty) {
        throw const ApiException(message: 'Claim code missing from response.');
      }
      return token;
    } on ApiException {
      rethrow;
    } catch (e, st) {
      appLogger.e('Generate claim token error', error: e, stackTrace: st);
      throw ApiException.unexpected();
    }
  }

  @override
  Future<List<SearchedPlayerEntity>> searchPlayers(String query) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.playerPlayersSearch,
        data: {'q': query.trim()},
      );
      final data = response['data'];
      if (data is! List) return const [];
      return data
          .whereType<Map<String, dynamic>>()
          .map(PlayerSquadModel.parseSearchedPlayer)
          .toList();
    } on ApiException {
      rethrow;
    } catch (e, st) {
      appLogger.e('Search players error', error: e, stackTrace: st);
      throw ApiException.unexpected();
    }
  }

  @override
  Future<SquadGameProfileEntity> upsertGameProfile(
    Map<String, dynamic> payload,
  ) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.playerGameProfiles,
        data: payload,
      );
      final data = response['data'] as Map<String, dynamic>?;
      if (data == null) throw ApiException.unexpected();
      return PlayerSquadModel.parseGameProfile(data);
    } on ApiException {
      rethrow;
    } catch (e, st) {
      appLogger.e('Upsert game profile error', error: e, stackTrace: st);
      throw ApiException.unexpected();
    }
  }

  @override
  Future<void> deleteGameProfile(int profileId) async {
    try {
      await _apiClient.post(
        ApiConstants.playerGameProfilesDelete,
        data: {'profile_id': profileId},
      );
    } on ApiException {
      rethrow;
    } catch (e, st) {
      appLogger.e('Delete game profile error', error: e, stackTrace: st);
      throw ApiException.unexpected();
    }
  }
}
