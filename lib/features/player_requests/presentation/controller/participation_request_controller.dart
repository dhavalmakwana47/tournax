import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/utils/app_logger.dart';
import '../../domain/entities/participation_request_entity.dart';

class ParticipationRequestState extends Equatable {
  const ParticipationRequestState({
    this.counts = const ParticipationCountsEntity(),
    this.requests = const [],
    this.selectedStatus = 'all',
    this.searchQuery = '',
    this.currentPage = 1,
    this.lastPage = 1,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.isRefreshing = false,
    this.trackerError,
    this.form,
    this.isFormLoading = false,
    this.isSubmitting = false,
    this.formError,
    this.fieldErrors = const {},
    this.submittedRequest,
    this.isLookingUp = false,
    this.lookupResult,
    this.lookupError,
  });

  final ParticipationCountsEntity counts;
  final List<ParticipationRequestEntity> requests;
  final String selectedStatus;
  final String searchQuery;
  final int currentPage;
  final int lastPage;
  final bool isLoading;
  final bool isLoadingMore;
  final bool isRefreshing;
  final String? trackerError;

  final RegistrationFormEntity? form;
  final bool isFormLoading;
  final bool isSubmitting;
  final String? formError;
  final Map<String, String> fieldErrors;
  final ParticipationRequestEntity? submittedRequest;

  final bool isLookingUp;
  final ParticipationLookupResultEntity? lookupResult;
  final String? lookupError;

  bool get hasMore => currentPage < lastPage;

  ParticipationRequestState copyWith({
    ParticipationCountsEntity? counts,
    List<ParticipationRequestEntity>? requests,
    String? selectedStatus,
    String? searchQuery,
    int? currentPage,
    int? lastPage,
    bool? isLoading,
    bool? isLoadingMore,
    bool? isRefreshing,
    String? trackerError,
    bool clearTrackerError = false,
    RegistrationFormEntity? form,
    bool clearForm = false,
    bool? isFormLoading,
    bool? isSubmitting,
    String? formError,
    bool clearFormError = false,
    Map<String, String>? fieldErrors,
    ParticipationRequestEntity? submittedRequest,
    bool clearSubmitted = false,
    bool? isLookingUp,
    ParticipationLookupResultEntity? lookupResult,
    bool clearLookup = false,
    String? lookupError,
  }) =>
      ParticipationRequestState(
        counts: counts ?? this.counts,
        requests: requests ?? this.requests,
        selectedStatus: selectedStatus ?? this.selectedStatus,
        searchQuery: searchQuery ?? this.searchQuery,
        currentPage: currentPage ?? this.currentPage,
        lastPage: lastPage ?? this.lastPage,
        isLoading: isLoading ?? this.isLoading,
        isLoadingMore: isLoadingMore ?? this.isLoadingMore,
        isRefreshing: isRefreshing ?? this.isRefreshing,
        trackerError:
            clearTrackerError ? null : trackerError ?? this.trackerError,
        form: clearForm ? null : form ?? this.form,
        isFormLoading: isFormLoading ?? this.isFormLoading,
        isSubmitting: isSubmitting ?? this.isSubmitting,
        formError: clearFormError ? null : formError ?? this.formError,
        fieldErrors:
            clearFormError ? const {} : fieldErrors ?? this.fieldErrors,
        submittedRequest:
            clearSubmitted ? null : submittedRequest ?? this.submittedRequest,
        isLookingUp: isLookingUp ?? this.isLookingUp,
        lookupResult: clearLookup ? null : lookupResult ?? this.lookupResult,
        lookupError: clearLookup ? null : lookupError ?? this.lookupError,
      );

  @override
  List<Object?> get props => [
        counts,
        requests,
        selectedStatus,
        searchQuery,
        currentPage,
        lastPage,
        isLoading,
        isLoadingMore,
        isRefreshing,
        trackerError,
        form,
        isFormLoading,
        isSubmitting,
        formError,
        fieldErrors,
        submittedRequest,
        isLookingUp,
        lookupResult,
        lookupError,
      ];
}

class ParticipationRequestController
    extends Notifier<ParticipationRequestState> {
  @override
  ParticipationRequestState build() => const ParticipationRequestState();

  Future<void> fetchTracker({
    String? status,
    String? search,
    bool refresh = false,
  }) async {
    final targetStatus = status ?? state.selectedStatus;
    final targetSearch = search ?? state.searchQuery;
    final hasData = state.requests.isNotEmpty && status == null && search == null;

    state = state.copyWith(
      selectedStatus: targetStatus,
      searchQuery: targetSearch,
      isLoading: !refresh || !hasData,
      isRefreshing: refresh && hasData,
      clearTrackerError: true,
    );

    try {
      final result = await ref
          .read(getParticipationRequestsUseCaseProvider)
          .call(
            status: targetStatus,
            page: 1,
            search: targetSearch.isEmpty ? null : targetSearch,
          );

      state = state.copyWith(
        counts: result.counts,
        requests: result.requests,
        currentPage: result.currentPage,
        lastPage: result.lastPage,
        isLoading: false,
        isRefreshing: false,
      );
    } on ApiException catch (e) {
      appLogger.e('Fetch participation requests failed', error: e);
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        trackerError: e.message,
      );
    } catch (e, st) {
      appLogger.e('Unexpected tracker error', error: e, stackTrace: st);
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        trackerError: 'Failed to load applications.',
      );
    }
  }

  Future<void> loadMoreTracker() async {
    if (state.isLoadingMore || !state.hasMore || state.isLoading) return;

    state = state.copyWith(isLoadingMore: true);
    try {
      final result = await ref
          .read(getParticipationRequestsUseCaseProvider)
          .call(
            status: state.selectedStatus,
            page: state.currentPage + 1,
            search: state.searchQuery.isEmpty ? null : state.searchQuery,
          );

      state = state.copyWith(
        counts: result.counts,
        requests: [...state.requests, ...result.requests],
        currentPage: result.currentPage,
        lastPage: result.lastPage,
        isLoadingMore: false,
      );
    } on ApiException catch (e) {
      appLogger.e('Load more participation requests failed', error: e);
      state = state.copyWith(isLoadingMore: false);
    } catch (_) {
      state = state.copyWith(isLoadingMore: false);
    }
  }

  Future<RegistrationFormEntity?> loadForm({int? tournamentId}) async {
    state = state.copyWith(
      isFormLoading: true,
      clearFormError: true,
      clearSubmitted: true,
      clearForm: true,
    );

    try {
      final form = await ref
          .read(getRegistrationFormUseCaseProvider)
          .call(tournamentId: tournamentId);
      state = state.copyWith(form: form, isFormLoading: false);
      return form;
    } on ApiException catch (e) {
      appLogger.e('Load registration form failed', error: e);
      state = state.copyWith(isFormLoading: false, formError: e.message);
      return null;
    } catch (e, st) {
      appLogger.e('Unexpected load form error', error: e, stackTrace: st);
      state = state.copyWith(
        isFormLoading: false,
        formError: 'Failed to load registration form.',
      );
      return null;
    }
  }

  Future<ParticipationRequestEntity?> submitRequest(
    Map<String, dynamic> payload,
  ) async {
    state = state.copyWith(
      isSubmitting: true,
      clearFormError: true,
      clearSubmitted: true,
    );

    try {
      final created = await ref
          .read(submitParticipationRequestUseCaseProvider)
          .call(payload);
      state = state.copyWith(
        isSubmitting: false,
        submittedRequest: created,
      );
      // Refresh tracker silently in background
      fetchTracker(status: 'pending', refresh: true);
      return created;
    } on ApiException catch (e) {
      appLogger.e('Submit participation request failed', error: e);
      state = state.copyWith(
        isSubmitting: false,
        formError: e.message,
        fieldErrors: e.fieldErrors,
      );
      return null;
    } catch (e, st) {
      appLogger.e('Unexpected submit error', error: e, stackTrace: st);
      state = state.copyWith(
        isSubmitting: false,
        formError: 'Failed to submit application.',
      );
      return null;
    }
  }

  Future<(bool ok, String message)> cancelRequest(int requestId) async {
    try {
      final msg = await ref
          .read(participationRequestRepositoryProvider)
          .cancelRequest(requestId);
      await fetchTracker(refresh: true);
      return (true, msg);
    } on ApiException catch (e) {
      return (false, e.message);
    } catch (_) {
      return (false, 'Failed to withdraw application.');
    }
  }

  Future<ParticipationLookupResultEntity?> lookup({
    int? tournamentId,
    required String referenceCode,
  }) async {
    state = state.copyWith(isLookingUp: true, clearLookup: true);
    try {
      final result = await ref
          .read(lookupParticipationRequestUseCaseProvider)
          .call(tournamentId: tournamentId, referenceCode: referenceCode);
      state = state.copyWith(isLookingUp: false, lookupResult: result);
      return result;
    } on ApiException catch (e) {
      state = state.copyWith(isLookingUp: false, lookupError: e.message);
      return null;
    } catch (_) {
      state = state.copyWith(
        isLookingUp: false,
        lookupError: 'Lookup failed. Please try again.',
      );
      return null;
    }
  }

  void clearLookup() => state = state.copyWith(clearLookup: true);

  void clearFormState() => state = state.copyWith(
        clearForm: true,
        clearFormError: true,
        clearSubmitted: true,
      );
}

final participationRequestControllerProvider =
    NotifierProvider<ParticipationRequestController, ParticipationRequestState>(
  ParticipationRequestController.new,
  dependencies: [],
);
