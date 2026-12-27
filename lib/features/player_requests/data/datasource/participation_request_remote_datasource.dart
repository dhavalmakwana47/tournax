import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_constants.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/utils/app_logger.dart';
import '../../domain/entities/participation_request_entity.dart';
import '../models/participation_request_model.dart';

abstract interface class ParticipationRequestRemoteDatasource {
  Future<ParticipationTrackerEntity> getRequests({
    String status = 'all',
    int page = 1,
    String? search,
  });

  Future<RegistrationFormEntity> getRegistrationForm({
    int? tournamentId,
    String? slug,
  });

  Future<ParticipationRequestEntity> submitRequest(
    Map<String, dynamic> payload,
  );

  Future<String> cancelRequest(int requestId);

  Future<ParticipationLookupResultEntity> lookupByCode({
    int? tournamentId,
    required String referenceCode,
  });
}

class ParticipationRequestRemoteDatasourceImpl
    implements ParticipationRequestRemoteDatasource {
  ParticipationRequestRemoteDatasourceImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<ParticipationTrackerEntity> getRequests({
    String status = 'all',
    int page = 1,
    String? search,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.playerParticipationRequests,
        data: {
          'status': status,
          'page': page,
          if (search != null && search.trim().isNotEmpty)
            'search': search.trim(),
        },
      );
      final data = response['data'] as Map<String, dynamic>?;
      if (data == null) throw ApiException.unexpected();
      return ParticipationRequestModel.parseTracker(data);
    } on ApiException {
      rethrow;
    } catch (e, st) {
      appLogger.e('Participation requests parse error', error: e, stackTrace: st);
      throw ApiException.unexpected();
    }
  }

  @override
  Future<RegistrationFormEntity> getRegistrationForm({
    int? tournamentId,
    String? slug,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.playerParticipationRequestsForm,
        data: {
          if (tournamentId != null && tournamentId > 0)
            'tournament_id': tournamentId,
          if (slug != null && slug.trim().isNotEmpty) 'slug': slug.trim(),
        },
      );
      final data = response['data'] as Map<String, dynamic>?;
      if (data == null) throw ApiException.unexpected();
      return ParticipationRequestModel.parseForm(data);
    } on ApiException {
      rethrow;
    } catch (e, st) {
      appLogger.e('Registration form parse error', error: e, stackTrace: st);
      throw ApiException.unexpected();
    }
  }

  @override
  Future<ParticipationRequestEntity> submitRequest(
    Map<String, dynamic> payload,
  ) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.playerParticipationRequestsSubmit,
        data: payload,
      );
      final data = response['data'] as Map<String, dynamic>?;
      if (data == null) throw ApiException.unexpected();
      return ParticipationRequestModel.parseRequest(data);
    } on ApiException {
      rethrow;
    } catch (e, st) {
      appLogger.e('Submit participation request error', error: e, stackTrace: st);
      throw ApiException.unexpected();
    }
  }

  @override
  Future<String> cancelRequest(int requestId) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.playerParticipationRequestsCancel,
        data: {'request_id': requestId},
      );
      return response['message'] as String? ?? 'Application withdrawn.';
    } on ApiException {
      rethrow;
    } catch (e, st) {
      appLogger.e('Cancel participation request error',
          error: e, stackTrace: st);
      throw ApiException.unexpected();
    }
  }

  @override
  Future<ParticipationLookupResultEntity> lookupByCode({
    int? tournamentId,
    required String referenceCode,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.playerParticipationRequestsLookup,
        data: {
          if (tournamentId != null && tournamentId > 0)
            'tournament_id': tournamentId,
          'reference_code': referenceCode.trim().toUpperCase(),
        },
      );
      final data = response['data'] as Map<String, dynamic>?;
      if (data == null) throw ApiException.unexpected();
      return ParticipationRequestModel.parseLookup(data);
    } on ApiException {
      rethrow;
    } catch (e, st) {
      appLogger.e('Lookup participation request error', error: e, stackTrace: st);
      throw ApiException.unexpected();
    }
  }
}
