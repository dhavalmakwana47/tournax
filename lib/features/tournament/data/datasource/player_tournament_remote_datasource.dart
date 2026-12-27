import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_constants.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/utils/app_logger.dart';
import '../../domain/entities/player_tournament_detail_entity.dart';
import '../models/tournament_model.dart';
import 'tournament_remote_datasource.dart';

class PaginatedPlayerTournaments extends PaginatedTournaments {
  const PaginatedPlayerTournaments({
    required super.items,
    required super.hasMore,
    required super.currentPage,
    required super.lastPage,
    this.games = const [],
    this.participation = const {},
  });

  final List<PlayerTournamentGameOption> games;
  final Map<int, PlayerTournamentParticipationSummary> participation;
}

abstract interface class PlayerTournamentRemoteDatasource {
  Future<PaginatedPlayerTournaments> getPublicTournaments({
    int page = 1,
    int perPage = 15,
    String? status,
    String? search,
    int? gameId,
    bool? registrationOpen,
    bool? participatedOnly,
  });

  Future<PaginatedTournaments> getParticipatedTournaments({
    int page = 1,
    int perPage = 15,
    String? status,
  });

  Future<TournamentModel> showTournament(int tournamentId);

  Future<PlayerTournamentFullDetail> getFullDetail({
    int? tournamentId,
    String? slug,
  });

  Future<PlayerTournamentPoll> votePoll({
    required int tournamentId,
    required int pollId,
    required List<int> optionIds,
  });

  Future<String> checkIn({
    required int tournamentId,
    required int teamId,
  });

  Future<Map<String, dynamic>> joinTournament({
    required int tournamentId,
    required int teamId,
  });

  Future<String> leaveTournament({
    required int tournamentId,
    required int teamId,
  });
}

class PlayerTournamentRemoteDatasourceImpl
    implements PlayerTournamentRemoteDatasource {
  PlayerTournamentRemoteDatasourceImpl(this._apiClient);

  final ApiClient _apiClient;

  int _toInt(dynamic val, int fallback) {
    if (val == null) return fallback;
    if (val is int) return val;
    if (val is num) return val.toInt();
    if (val is String) return int.tryParse(val.trim()) ?? fallback;
    return fallback;
  }

  PaginatedPlayerTournaments _parsePlayerPaginated(
      Map<String, dynamic> response, int page, int perPage) {
    final base = _parsePaginated(response, page, perPage);
    final rawGames = response['games'] as List<dynamic>?;
    final games = rawGames != null
        ? rawGames
            .whereType<Map>()
            .map((e) => PlayerTournamentGameOption.fromJson(
                Map<String, dynamic>.from(e)))
            .toList()
        : <PlayerTournamentGameOption>[];
    final rawParticipation = response['my_participation'];
    final participation = <int, PlayerTournamentParticipationSummary>{};
    if (rawParticipation is Map) {
      rawParticipation.forEach((k, v) {
        final tid = int.tryParse(k.toString());
        if (tid != null && v is Map) {
          participation[tid] = PlayerTournamentParticipationSummary.fromJson(
            Map<String, dynamic>.from(v),
          );
        }
      });
    }
    return PaginatedPlayerTournaments(
      items: base.items,
      hasMore: base.hasMore,
      currentPage: base.currentPage,
      lastPage: base.lastPage,
      games: games,
      participation: participation,
    );
  }

  PaginatedTournaments _parsePaginated(
      Map<String, dynamic> response, int page, int perPage) {
    final data = response['data'] as List<dynamic>?;
    final meta = response['meta'] as Map<String, dynamic>?;
    final currentPage = _toInt(meta?['current_page'], page);
    final lastPage = _toInt(meta?['last_page'], page);
    final items = data != null
        ? data
            .map((e) => TournamentModel.fromJson(e as Map<String, dynamic>))
            .toList()
        : <TournamentModel>[];
    final hasMore =
        meta != null ? currentPage < lastPage : items.length >= perPage;

    return PaginatedTournaments(
      items: items,
      hasMore: hasMore,
      currentPage: currentPage,
      lastPage: lastPage,
    );
  }

  @override
  Future<PaginatedPlayerTournaments> getPublicTournaments({
    int page = 1,
    int perPage = 15,
    String? status,
    String? search,
    int? gameId,
    bool? registrationOpen,
    bool? participatedOnly,
  }) async {
    try {
      final body = <String, dynamic>{
        'page': page,
        'per_page': perPage,
        if (status != null && status.isNotEmpty) 'status': status,
        if (search != null && search.isNotEmpty) 'search': search,
        if (gameId != null && gameId > 0) 'game_id': gameId,
        if (registrationOpen == true) 'registration_open': true,
        if (participatedOnly == true) 'participated_only': true,
      };
      final response = await _apiClient.post(
        ApiConstants.playerTournaments,
        data: body,
      );
      return _parsePlayerPaginated(response, page, perPage);
    } on ApiException {
      rethrow;
    } catch (e, st) {
      appLogger.e('Player public tournaments parse error',
          error: e, stackTrace: st);
      throw ApiException.unexpected();
    }
  }

  @override
  Future<PaginatedTournaments> getParticipatedTournaments({
    int page = 1,
    int perPage = 15,
    String? status,
  }) async {
    try {
      final body = <String, dynamic>{
        'page': page,
        'per_page': perPage,
        if (status != null && status.isNotEmpty) 'status': status,
      };
      final response = await _apiClient.post(
        ApiConstants.playerTournamentsParticipated,
        data: body,
      );
      return _parsePaginated(response, page, perPage);
    } on ApiException {
      rethrow;
    } catch (e, st) {
      appLogger.e('Player participated tournaments parse error',
          error: e, stackTrace: st);
      throw ApiException.unexpected();
    }
  }

  @override
  Future<TournamentModel> showTournament(int tournamentId) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.playerTournamentsShow,
        data: {'tournament_id': tournamentId},
      );
      final data = response['data'] as Map<String, dynamic>?;
      if (data == null) throw ApiException.unexpected();
      return TournamentModel.fromJson(data);
    } on ApiException {
      rethrow;
    } catch (e, st) {
      appLogger.e('Player show tournament error', error: e, stackTrace: st);
      throw ApiException.unexpected();
    }
  }

  @override
  Future<PlayerTournamentFullDetail> getFullDetail({
    int? tournamentId,
    String? slug,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.playerTournamentsDetail,
        data: {
          if (tournamentId != null && tournamentId > 0)
            'tournament_id': tournamentId,
          if (slug != null && slug.trim().isNotEmpty) 'slug': slug.trim(),
        },
      );
      final data = response['data'] as Map<String, dynamic>?;
      if (data == null) throw ApiException.unexpected();
      return PlayerTournamentFullDetail.fromJson(data);
    } on ApiException {
      rethrow;
    } catch (e, st) {
      appLogger.e('Player tournament full detail error',
          error: e, stackTrace: st);
      throw ApiException.unexpected();
    }
  }

  @override
  Future<PlayerTournamentPoll> votePoll({
    required int tournamentId,
    required int pollId,
    required List<int> optionIds,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.playerTournamentsPollsVote,
        data: {
          'tournament_id': tournamentId,
          'poll_id': pollId,
          'option_ids': optionIds,
        },
      );
      final data = response['data'] as Map<String, dynamic>?;
      if (data == null) throw ApiException.unexpected();
      return PlayerTournamentPoll.fromJson(data);
    } on ApiException {
      rethrow;
    } catch (e, st) {
      appLogger.e('Player tournament poll vote error',
          error: e, stackTrace: st);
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
      appLogger.e('Player tournament check-in error', error: e, stackTrace: st);
      throw ApiException.unexpected();
    }
  }

  @override
  Future<Map<String, dynamic>> joinTournament({
    required int tournamentId,
    required int teamId,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.playerTournamentsJoin,
        data: {
          'tournament_id': tournamentId,
          'team_id': teamId,
        },
      );
      return response;
    } on ApiException {
      rethrow;
    } catch (e, st) {
      appLogger.e('Player join tournament error', error: e, stackTrace: st);
      throw ApiException.unexpected();
    }
  }

  @override
  Future<String> leaveTournament({
    required int tournamentId,
    required int teamId,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.playerTournamentsLeave,
        data: {
          'tournament_id': tournamentId,
          'team_id': teamId,
        },
      );
      return response['message'] as String? ?? 'Left tournament successfully.';
    } on ApiException {
      rethrow;
    } catch (e, st) {
      appLogger.e('Player leave tournament error', error: e, stackTrace: st);
      throw ApiException.unexpected();
    }
  }
}
