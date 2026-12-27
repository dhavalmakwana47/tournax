import '../entities/participation_request_entity.dart';
import '../repositories/participation_request_repository.dart';

class GetParticipationRequestsUseCase {
  GetParticipationRequestsUseCase(this._repository);
  final ParticipationRequestRepository _repository;

  Future<ParticipationTrackerEntity> call({
    String status = 'all',
    int page = 1,
    String? search,
  }) =>
      _repository.getRequests(status: status, page: page, search: search);
}

class GetRegistrationFormUseCase {
  GetRegistrationFormUseCase(this._repository);
  final ParticipationRequestRepository _repository;

  Future<RegistrationFormEntity> call({int? tournamentId, String? slug}) =>
      _repository.getRegistrationForm(tournamentId: tournamentId, slug: slug);
}

class SubmitParticipationRequestUseCase {
  SubmitParticipationRequestUseCase(this._repository);
  final ParticipationRequestRepository _repository;

  Future<ParticipationRequestEntity> call(Map<String, dynamic> payload) =>
      _repository.submitRequest(payload);
}

class LookupParticipationRequestUseCase {
  LookupParticipationRequestUseCase(this._repository);
  final ParticipationRequestRepository _repository;

  Future<ParticipationLookupResultEntity> call({
    int? tournamentId,
    required String referenceCode,
  }) =>
      _repository.lookupByCode(
        tournamentId: tournamentId,
        referenceCode: referenceCode,
      );
}
