import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_constants.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/utils/app_logger.dart';
import '../../domain/organizer_dashboard_entity.dart';

class OrganizerDashboardState extends Equatable {
  const OrganizerDashboardState({
    this.dashboard,
    this.isLoading = false,
    this.errorMessage,
  });

  final OrganizerDashboardEntity? dashboard;
  final bool isLoading;
  final String? errorMessage;

  OrganizerDashboardState copyWith({
    OrganizerDashboardEntity? dashboard,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) =>
      OrganizerDashboardState(
        dashboard: dashboard ?? this.dashboard,
        isLoading: isLoading ?? this.isLoading,
        errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      );

  @override
  List<Object?> get props => [dashboard, isLoading, errorMessage];
}

class OrganizerDashboardController extends Notifier<OrganizerDashboardState> {
  @override
  OrganizerDashboardState build() => const OrganizerDashboardState();

  Future<void> fetch({bool refresh = false}) async {
    if (!await ref.read(networkInfoProvider).isConnected) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'No internet connection. Please check your network.',
      );
      return;
    }

    state = state.copyWith(
      isLoading: !refresh || state.dashboard == null,
      clearError: true,
    );

    try {
      final res = await ref
          .read(apiClientProvider)
          .post(ApiConstants.organizerDashboard);
      final data = res['data'] as Map<String, dynamic>?;
      if (data == null) throw ApiException.unexpected();
      state = state.copyWith(
        dashboard: OrganizerDashboardParser.parseDashboard(data),
        isLoading: false,
      );
    } on ApiException catch (e) {
      appLogger.e('Fetch organizer dashboard failed', error: e);
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (e, st) {
      appLogger.e('Unexpected organizer dashboard error',
          error: e, stackTrace: st);
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load dashboard.',
      );
    }
  }
}

final organizerDashboardControllerProvider =
    NotifierProvider<OrganizerDashboardController, OrganizerDashboardState>(
  OrganizerDashboardController.new,
  dependencies: [],
);

class OrganizerRequestsState extends Equatable {
  const OrganizerRequestsState({
    this.counts = const OrganizerRequestCountsEntity(),
    this.tournaments = const [],
    this.requests = const [],
    this.selectedStatus = 'pending',
    this.selectedTournamentId,
    this.isLoading = false,
    this.isMutating = false,
    this.errorMessage,
  });

  final OrganizerRequestCountsEntity counts;
  final List<OrganizerTournamentOptionEntity> tournaments;
  final List<OrganizerParticipationRequestEntity> requests;
  final String selectedStatus;
  final int? selectedTournamentId;
  final bool isLoading;
  final bool isMutating;
  final String? errorMessage;

  OrganizerRequestsState copyWith({
    OrganizerRequestCountsEntity? counts,
    List<OrganizerTournamentOptionEntity>? tournaments,
    List<OrganizerParticipationRequestEntity>? requests,
    String? selectedStatus,
    int? selectedTournamentId,
    bool clearTournament = false,
    bool? isLoading,
    bool? isMutating,
    String? errorMessage,
    bool clearError = false,
  }) =>
      OrganizerRequestsState(
        counts: counts ?? this.counts,
        tournaments: tournaments ?? this.tournaments,
        requests: requests ?? this.requests,
        selectedStatus: selectedStatus ?? this.selectedStatus,
        selectedTournamentId: clearTournament
            ? null
            : (selectedTournamentId ?? this.selectedTournamentId),
        isLoading: isLoading ?? this.isLoading,
        isMutating: isMutating ?? this.isMutating,
        errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      );

  @override
  List<Object?> get props => [
        counts,
        tournaments,
        requests,
        selectedStatus,
        selectedTournamentId,
        isLoading,
        isMutating,
        errorMessage,
      ];
}

class OrganizerRequestsController extends Notifier<OrganizerRequestsState> {
  @override
  OrganizerRequestsState build() => const OrganizerRequestsState();

  Future<void> fetch({
    String? status,
    int? tournamentId,
    bool clearTournament = false,
    bool refresh = false,
  }) async {
    if (!await ref.read(networkInfoProvider).isConnected) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'No internet connection. Please check your network.',
      );
      return;
    }

    final targetStatus = status ?? state.selectedStatus;
    final targetTournament =
        clearTournament ? null : (tournamentId ?? state.selectedTournamentId);

    state = state.copyWith(
      selectedStatus: targetStatus,
      selectedTournamentId: targetTournament,
      clearTournament: clearTournament,
      isLoading: !refresh || state.requests.isEmpty,
      clearError: true,
    );

    try {
      final res = await ref.read(apiClientProvider).post(
        ApiConstants.organizerParticipationRequests,
        data: {
          'status': targetStatus,
          if (targetTournament != null) 'tournament_id': targetTournament,
        },
      );
      final data = res['data'] as Map<String, dynamic>?;
      if (data == null) throw ApiException.unexpected();
      final parsed = OrganizerDashboardParser.parseRequestsPayload(data);
      state = state.copyWith(
        counts: parsed.counts,
        tournaments: parsed.tournaments,
        requests: parsed.requests,
        isLoading: false,
      );
    } on ApiException catch (e) {
      appLogger.e('Fetch organizer requests failed', error: e);
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (e, st) {
      appLogger.e('Unexpected organizer requests error',
          error: e, stackTrace: st);
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load participation requests.',
      );
    }
  }

  Future<(bool ok, String message)> approve(int requestId) async {
    state = state.copyWith(isMutating: true);
    try {
      final res = await ref.read(apiClientProvider).post(
        ApiConstants.organizerParticipationRequestsApprove,
        data: {'request_id': requestId},
      );
      state = state.copyWith(isMutating: false);
      await Future.wait([
        fetch(refresh: true),
        ref.read(organizerDashboardControllerProvider.notifier).fetch(
              refresh: true,
            ),
      ]);
      return (true, res['message'] as String? ?? 'Request approved!');
    } on ApiException catch (e) {
      state = state.copyWith(isMutating: false);
      final msg =
          e.fieldErrors.isNotEmpty ? e.fieldErrors.values.first : e.message;
      return (false, msg);
    } catch (_) {
      state = state.copyWith(isMutating: false);
      return (false, 'Failed to approve request.');
    }
  }

  Future<(bool ok, String message)> reject(
    int requestId, {
    String? reason,
  }) async {
    state = state.copyWith(isMutating: true);
    try {
      final res = await ref.read(apiClientProvider).post(
        ApiConstants.organizerParticipationRequestsReject,
        data: {
          'request_id': requestId,
          if (reason != null && reason.trim().isNotEmpty)
            'rejection_reason': reason.trim(),
        },
      );
      state = state.copyWith(isMutating: false);
      await Future.wait([
        fetch(refresh: true),
        ref.read(organizerDashboardControllerProvider.notifier).fetch(
              refresh: true,
            ),
      ]);
      return (true, res['message'] as String? ?? 'Request rejected.');
    } on ApiException catch (e) {
      state = state.copyWith(isMutating: false);
      return (false, e.message);
    } catch (_) {
      state = state.copyWith(isMutating: false);
      return (false, 'Failed to reject request.');
    }
  }
}

final organizerRequestsControllerProvider =
    NotifierProvider<OrganizerRequestsController, OrganizerRequestsState>(
  OrganizerRequestsController.new,
  dependencies: [],
);
