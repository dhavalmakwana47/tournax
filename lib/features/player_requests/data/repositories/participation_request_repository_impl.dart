import '../../../../core/api/api_exception.dart';
import '../../../../core/network/network_info.dart';
import '../../domain/entities/participation_request_entity.dart';
import '../../domain/repositories/participation_request_repository.dart';
import '../datasource/participation_request_remote_datasource.dart';

class ParticipationRequestRepositoryImpl
    implements ParticipationRequestRepository {
  ParticipationRequestRepositoryImpl({
    required this.remoteDatasource,
    required this.networkInfo,
  });

  final ParticipationRequestRemoteDatasource remoteDatasource;
  final NetworkInfo networkInfo;

  @override
  Future<ParticipationTrackerEntity> getRequests({
    String status = 'all',
    int page = 1,
    String? search,
  }) async {
    if (!await networkInfo.isConnected) throw ApiException.noInternet();
    return remoteDatasource.getRequests(
      status: status,
      page: page,
      search: search,
    );
  }

  @override
  Future<RegistrationFormEntity> getRegistrationForm({
    int? tournamentId,
    String? slug,
  }) async {
    if (!await networkInfo.isConnected) throw ApiException.noInternet();
    return remoteDatasource.getRegistrationForm(
      tournamentId: tournamentId,
      slug: slug,
    );
  }

  @override
  Future<ParticipationRequestEntity> submitRequest(
    Map<String, dynamic> payload,
  ) async {
    if (!await networkInfo.isConnected) throw ApiException.noInternet();
    return remoteDatasource.submitRequest(payload);
  }

  @override
  Future<String> cancelRequest(int requestId) async {
    if (!await networkInfo.isConnected) throw ApiException.noInternet();
    return remoteDatasource.cancelRequest(requestId);
  }

  @override
  Future<ParticipationLookupResultEntity> lookupByCode({
    int? tournamentId,
    required String referenceCode,
  }) async {
    if (!await networkInfo.isConnected) throw ApiException.noInternet();
    return remoteDatasource.lookupByCode(
      tournamentId: tournamentId,
      referenceCode: referenceCode,
    );
  }
}
