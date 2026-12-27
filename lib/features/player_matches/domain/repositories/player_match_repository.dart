import '../entities/player_match_entity.dart';

abstract interface class PlayerMatchRepository {
  Future<MatchCenterPageEntity> getMatches({
    String status = 'all',
    String type = 'all',
    String action = 'all',
    int page = 1,
    String? search,
    int? tournamentId,
  });

  Future<PlayerMatchEntity> showMatch(int matchId);

  Future<String> checkIn({
    required int tournamentId,
    required int teamId,
  });

  Future<String> submitProof({
    required int matchId,
    required int teamId,
    required String type,
    int? claimedRank,
    int? claimedKills,
    String? reason,
    required List<String> imagePaths,
  });
}
