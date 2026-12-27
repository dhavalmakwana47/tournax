import '../entities/participation_request_entity.dart';

abstract interface class ParticipationRequestRepository {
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
