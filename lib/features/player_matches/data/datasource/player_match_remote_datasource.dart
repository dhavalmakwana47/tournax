import 'package:dio/dio.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_constants.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/utils/app_logger.dart';
import '../../domain/entities/player_match_entity.dart';
import '../models/player_match_model.dart';

abstract interface class PlayerMatchRemoteDatasource {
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

class PlayerMatchRemoteDatasourceImpl implements PlayerMatchRemoteDatasource {
  PlayerMatchRemoteDatasourceImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<MatchCenterPageEntity> getMatches({
    String status = 'all',
    String type = 'all',
    String action = 'all',
    int page = 1,
    String? search,
    int? tournamentId,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.playerMatches,
        data: {
          'status': status,
          'type': type,
          'action': action,
          'page': page,
          if (tournamentId != null && tournamentId > 0)
            'tournament_id': tournamentId,
          if (search != null && search.trim().isNotEmpty) 'q': search.trim(),
        },
      );
      final data = response['data'] as Map<String, dynamic>?;
      if (data == null) throw ApiException.unexpected();
      return PlayerMatchModel.parsePage(data);
    } on ApiException {
      rethrow;
    } catch (e, st) {
      appLogger.e('Player matches parse error', error: e, stackTrace: st);
      throw ApiException.unexpected();
    }
  }

  @override
  Future<PlayerMatchEntity> showMatch(int matchId) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.playerMatchesShow,
        data: {'match_id': matchId},
      );
      final data = response['data'] as Map<String, dynamic>?;
      if (data == null) throw ApiException.unexpected();
      return PlayerMatchModel.parseMatch(data);
    } on ApiException {
      rethrow;
    } catch (e, st) {
      appLogger.e('Player match show error', error: e, stackTrace: st);
      throw ApiException.unexpected();
    }
  }

  @override
  Future<String> checkIn({
    required int tournamentId,
    required int teamId,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.playerTournamentCheckIn,
        data: {
          'tournament_id': tournamentId,
          'team_id': teamId,
        },
      );
      return response['message'] as String? ?? 'Checked in successfully!';
    } on ApiException {
      rethrow;
    } catch (e, st) {
      appLogger.e('Tournament check-in error', error: e, stackTrace: st);
      throw ApiException.unexpected();
    }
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
    try {
      final files = <MultipartFile>[];
      for (final path in imagePaths) {
        files.add(await MultipartFile.fromFile(path));
      }

      final formData = FormData.fromMap({
        'match_id': matchId,
        'team_id': teamId,
        'type': type,
        if (claimedRank != null) 'claimed_rank': claimedRank,
        if (claimedKills != null) 'claimed_kills': claimedKills,
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
        'images[]': files,
      });

      final response = await _apiClient.post(
        ApiConstants.playerMatchesSubmissions,
        data: formData,
      );
      return response['message'] as String? ?? 'Submission uploaded!';
    } on ApiException {
      rethrow;
    } catch (e, st) {
      appLogger.e('Submit match proof error', error: e, stackTrace: st);
      throw ApiException.unexpected();
    }
  }
}
