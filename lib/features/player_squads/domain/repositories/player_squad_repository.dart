import '../entities/player_squad_entity.dart';

abstract interface class PlayerSquadRepository {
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
