import '../entities/participation_request_entity.dart';

abstract interface class ParticipationRequestRepository {
  Future<ParticipationTrackerEntity> getRequests({
    String status = 'all',
    int page = 1,
  });

  Future<RegistrationFormEntity> getRegistrationForm({
    int? tournamentId,
    String? slug,
  });

  Future<ParticipationRequestEntity> submitRequest(
    Map<String, dynamic> payload,
  );

  Future<ParticipationLookupResultEntity> lookupByCode({
    required int tournamentId,
    required String referenceCode,
  });
}
