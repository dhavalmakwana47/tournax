import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_constants.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/utils/app_logger.dart';
import '../../domain/organizer_scrim_entity.dart';

class OrganizerScrimState extends Equatable {
  const OrganizerScrimState({
    this.seriesList = const [],
    this.statusFilter = 'all',
    this.statusCounts = const {},
    this.meta,
    this.selectedSeries,
    this.selectedDate,
    this.sessionDates = const [],
    this.sessions = const [],
    this.isLoading = false,
    this.isDetailLoading = false,
    this.isMutating = false,
    this.errorMessage,
  });

  final List<OrgScrimSeriesEntity> seriesList;
  final String statusFilter;
  final Map<String, int> statusCounts;
  final OrgScrimMetaEntity? meta;

  final OrgScrimSeriesEntity? selectedSeries;
  final String? selectedDate;
  final List<String> sessionDates;
  final List<OrgScrimSessionEntity> sessions;

  final bool isLoading;
  final bool isDetailLoading;
  final bool isMutating;
  final String? errorMessage;

  OrganizerScrimState copyWith({
    List<OrgScrimSeriesEntity>? seriesList,
    String? statusFilter,
    Map<String, int>? statusCounts,
    OrgScrimMetaEntity? meta,
    OrgScrimSeriesEntity? selectedSeries,
    String? selectedDate,
    List<String>? sessionDates,
    List<OrgScrimSessionEntity>? sessions,
    bool? isLoading,
    bool? isDetailLoading,
    bool? isMutating,
    String? errorMessage,
    bool clearError = false,
  }) =>
      OrganizerScrimState(
        seriesList: seriesList ?? this.seriesList,
        statusFilter: statusFilter ?? this.statusFilter,
        statusCounts: statusCounts ?? this.statusCounts,
        meta: meta ?? this.meta,
        selectedSeries: selectedSeries ?? this.selectedSeries,
        selectedDate: selectedDate ?? this.selectedDate,
        sessionDates: sessionDates ?? this.sessionDates,
        sessions: sessions ?? this.sessions,
        isLoading: isLoading ?? this.isLoading,
        isDetailLoading: isDetailLoading ?? this.isDetailLoading,
        isMutating: isMutating ?? this.isMutating,
        errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      );

  @override
  List<Object?> get props => [
        seriesList,
        statusFilter,
        statusCounts,
        meta,
        selectedSeries,
        selectedDate,
        sessionDates,
        sessions,
        isLoading,
        isDetailLoading,
        isMutating,
        errorMessage,
      ];
}

class OrganizerScrimController extends Notifier<OrganizerScrimState> {
  static String todayIso() {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  @override
  OrganizerScrimState build() =>
      OrganizerScrimState(selectedDate: todayIso());

  Future<OrgScrimMetaEntity?> fetchMeta() async {
    if (state.meta != null) return state.meta;
    try {
      final res =
          await ref.read(apiClientProvider).get(ApiConstants.organizerScrimsMeta);
      final data = res['data'] as Map<String, dynamic>? ?? const {};
      final meta = OrganizerScrimParser.parseMeta(data);
      state = state.copyWith(meta: meta);
      return meta;
    } catch (_) {
      return null;
    }
  }

  Future<void> fetchSeriesList({String? status, bool refresh = false}) async {
    final target = status ?? state.statusFilter;
    state = state.copyWith(
      statusFilter: target,
      isLoading: !refresh || state.seriesList.isEmpty,
      clearError: true,
    );

    try {
      final res = await ref.read(apiClientProvider).post(
        ApiConstants.organizerScrims,
        data: {'status': target},
      );
      final rawList = res['data'];
      final list = rawList is List
          ? rawList
              .whereType<Map<String, dynamic>>()
              .map(OrganizerScrimParser.parseSeries)
              .toList()
          : <OrgScrimSeriesEntity>[];

      final rawCounts =
          (res['meta'] is Map ? (res['meta'] as Map)['status_counts'] : null);
      final counts = <String, int>{};
      if (rawCounts is Map) {
        rawCounts.forEach((k, v) {
          counts[k.toString()] =
              v is int ? v : (v is num ? v.toInt() : int.tryParse('$v') ?? 0);
        });
      }

      state = state.copyWith(
        seriesList: list,
        statusCounts: counts,
        isLoading: false,
      );
    } on ApiException catch (e) {
      appLogger.e('Fetch organizer scrims failed', error: e);
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (e, st) {
      appLogger.e('Unexpected organizer scrims error', error: e, stackTrace: st);
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load scrim series.',
      );
    }
  }

  Future<void> fetchSeriesDetail(int seriesId, {String? date}) async {
    final targetDate = date ?? state.selectedDate ?? todayIso();
    state = state.copyWith(
      selectedDate: targetDate,
      isDetailLoading: true,
      clearError: true,
    );

    try {
      final res = await ref.read(apiClientProvider).post(
        ApiConstants.organizerScrimsShow,
        data: {'scrim_series_id': seriesId, 'date': targetDate},
      );
      final data = res['data'] as Map<String, dynamic>? ?? const {};
      final seriesJson = data['series'] as Map<String, dynamic>?;
      final rawSessions = data['sessions'];
      final rawDates = data['session_dates'];

      state = state.copyWith(
        selectedSeries: seriesJson != null
            ? OrganizerScrimParser.parseSeries(seriesJson)
            : state.selectedSeries,
        sessionDates: rawDates is List
            ? rawDates.map((e) => e.toString()).toList()
            : state.sessionDates,
        sessions: rawSessions is List
            ? rawSessions
                .whereType<Map<String, dynamic>>()
                .map(OrganizerScrimParser.parseSession)
                .toList()
            : const [],
        isDetailLoading: false,
      );
    } on ApiException catch (e) {
      state = state.copyWith(isDetailLoading: false, errorMessage: e.message);
    } catch (_) {
      state = state.copyWith(
        isDetailLoading: false,
        errorMessage: 'Failed to load scrim detail.',
      );
    }
  }

  Future<(bool ok, String message)> _mutate(
    Future<Map<String, dynamic>> Function() action, {
    required String fallbackSuccess,
    int? reloadSeriesId,
    bool reloadList = false,
  }) async {
    state = state.copyWith(isMutating: true);
    try {
      final res = await action();
      state = state.copyWith(isMutating: false);
      if (reloadSeriesId != null) {
        await fetchSeriesDetail(reloadSeriesId);
      }
      if (reloadList) {
        await fetchSeriesList(refresh: true);
      }
      return (true, res['message'] as String? ?? fallbackSuccess);
    } on ApiException catch (e) {
      state = state.copyWith(isMutating: false);
      final msg =
          e.fieldErrors.isNotEmpty ? e.fieldErrors.values.first : e.message;
      return (false, msg);
    } catch (_) {
      state = state.copyWith(isMutating: false);
      return (false, 'Action failed. Please try again.');
    }
  }

  Future<(bool ok, String message)> createSeries(
    Map<String, dynamic> payload,
  ) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
              ApiConstants.organizerScrimsStore,
              data: payload,
            ),
        fallbackSuccess: 'Scrim series created!',
        reloadList: true,
      );

  Future<(bool ok, String message)> changeStatus(
    int seriesId,
    String endpoint,
    String label,
  ) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          endpoint,
          data: {'scrim_series_id': seriesId},
        ),
        fallbackSuccess: 'Series $label.',
        reloadSeriesId: seriesId,
        reloadList: true,
      );

  Future<(bool ok, String message)> generateSessions(
    int seriesId, {
    int days = 14,
  }) =>
      _mutate(
        () async {
          final res = await ref.read(apiClientProvider).post(
            ApiConstants.organizerScrimsGenerateSessions,
            data: {'scrim_series_id': seriesId, 'days': days},
          );
          final created = (res['data'] is Map)
              ? (res['data'] as Map)['created']
              : null;
          return {
            ...res,
            'message': 'Generated ${created ?? 0} new session(s).',
          };
        },
        fallbackSuccess: 'Sessions generated.',
        reloadSeriesId: seriesId,
      );

  Future<(bool ok, String message)> lockSession(
    int seriesId,
    int sessionId,
  ) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.organizerScrimsSessionsLock,
          data: {'session_id': sessionId},
        ),
        fallbackSuccess: 'Session locked and matches prepared.',
        reloadSeriesId: seriesId,
      );

  Future<(bool ok, String message)> unlockSession(
    int seriesId,
    int sessionId,
  ) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.organizerScrimsSessionsUnlock,
          data: {'session_id': sessionId},
        ),
        fallbackSuccess: 'Session unlocked.',
        reloadSeriesId: seriesId,
      );

  Future<(bool ok, String message)> approveBooking(
    int seriesId,
    int bookingId,
  ) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.organizerScrimsBookingsApprove,
          data: {'booking_id': bookingId},
        ),
        fallbackSuccess: 'Booking approved.',
        reloadSeriesId: seriesId,
      );

  Future<(bool ok, String message)> rejectBooking(
    int seriesId,
    int bookingId, {
    String? reason,
  }) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.organizerScrimsBookingsReject,
          data: {
            'booking_id': bookingId,
            if (reason != null && reason.trim().isNotEmpty)
              'reason': reason.trim(),
          },
        ),
        fallbackSuccess: 'Booking rejected.',
        reloadSeriesId: seriesId,
      );

  Future<(bool ok, String message)> registerTeam(
    int seriesId,
    int sessionId, {
    required String name,
    String? shortName,
    String? country,
  }) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.organizerScrimsSessionsRegisterTeam,
          data: {
            'session_id': sessionId,
            'name': name.trim(),
            if (shortName != null && shortName.trim().isNotEmpty)
              'short_name': shortName.trim().toUpperCase(),
            if (country != null && country.trim().isNotEmpty)
              'country': country.trim().toUpperCase(),
          },
        ),
        fallbackSuccess: 'Team registered and confirmed.',
        reloadSeriesId: seriesId,
      );

  Future<(bool ok, String message)> createMatch(
    int seriesId,
    int sessionId, {
    String? name,
    String? map,
  }) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.organizerScrimsSessionsMatchStore,
          data: {
            'session_id': sessionId,
            if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
            if (map != null && map.trim().isNotEmpty) 'map': map.trim(),
          },
        ),
        fallbackSuccess: 'Match added.',
        reloadSeriesId: seriesId,
      );

  Future<(bool ok, String message)> publishRoom(
    int seriesId,
    int sessionId, {
    int? matchId,
    required String roomId,
    required String roomPassword,
    bool publish = true,
  }) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.organizerScrimsSessionsPublishRoom,
          data: {
            'session_id': sessionId,
            if (matchId != null) 'match_id': matchId,
            'room_id': roomId.trim(),
            'room_password': roomPassword.trim(),
            'publish_room': publish,
          },
        ),
        fallbackSuccess: publish ? 'Room published to confirmed teams!' : 'Room saved.',
        reloadSeriesId: seriesId,
      );
}

final organizerScrimControllerProvider =
    NotifierProvider<OrganizerScrimController, OrganizerScrimState>(
  OrganizerScrimController.new,
  dependencies: [],
);
