import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_constants.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/utils/app_logger.dart';
import '../../domain/organizer_scrim_entity.dart';

class ScrimActionResult extends Equatable {
  const ScrimActionResult({
    required this.ok,
    required this.message,
    this.fieldErrors = const {},
    this.statusCode,
  });

  final bool ok;
  final String message;
  final Map<String, String> fieldErrors;
  final int? statusCode;

  String? errorFor(String key) {
    final direct = fieldErrors[key];
    if (direct != null && direct.trim().isNotEmpty) return direct;
    // Also check nested prefix match (e.g., 'slots' matching 'slots.0.start_time')
    return null;
  }

  String? firstErrorMatching(bool Function(String key) predicate) {
    for (final entry in fieldErrors.entries) {
      if (predicate(entry.key) && entry.value.trim().isNotEmpty) {
        return entry.value;
      }
    }
    return null;
  }

  @override
  List<Object?> get props => [ok, message, fieldErrors, statusCode];
}

class OrganizerScrimState extends Equatable {
  const OrganizerScrimState({
    this.seriesList = const [],
    this.statusFilter = 'all',
    this.statusCounts = const {},
    this.currentPage = 1,
    this.lastPage = 1,
    this.isLoadingMore = false,
    this.meta,
    this.selectedSeries,
    this.selectedDate,
    this.sessionDates = const [],
    this.sessions = const [],
    this.pointSystems = const [],
    this.pendingRequests = const [],
    this.pendingRequestsCount = 0,
    this.polls = const [],
    this.isLoading = false,
    this.isDetailLoading = false,
    this.isMutating = false,
    this.errorMessage,
    this.detailErrorMessage,
  });

  final List<OrgScrimSeriesEntity> seriesList;
  final String statusFilter;
  final Map<String, int> statusCounts;
  final int currentPage;
  final int lastPage;
  final bool isLoadingMore;
  final OrgScrimMetaEntity? meta;

  final OrgScrimSeriesEntity? selectedSeries;
  final String? selectedDate;
  final List<String> sessionDates;
  final List<OrgScrimSessionEntity> sessions;
  final List<Map<String, dynamic>> pointSystems;
  final List<OrgScrimPendingRequestEntity> pendingRequests;
  final int pendingRequestsCount;
  final List<OrgScrimPollEntity> polls;

  final bool isLoading;
  final bool isDetailLoading;
  final bool isMutating;
  final String? errorMessage;
  final String? detailErrorMessage;

  bool get hasMoreSeries => currentPage < lastPage;

  OrganizerScrimState copyWith({
    List<OrgScrimSeriesEntity>? seriesList,
    String? statusFilter,
    Map<String, int>? statusCounts,
    int? currentPage,
    int? lastPage,
    bool? isLoadingMore,
    OrgScrimMetaEntity? meta,
    OrgScrimSeriesEntity? selectedSeries,
    bool clearSelectedSeries = false,
    String? selectedDate,
    List<String>? sessionDates,
    List<OrgScrimSessionEntity>? sessions,
    List<Map<String, dynamic>>? pointSystems,
    List<OrgScrimPendingRequestEntity>? pendingRequests,
    int? pendingRequestsCount,
    List<OrgScrimPollEntity>? polls,
    bool? isLoading,
    bool? isDetailLoading,
    bool? isMutating,
    String? errorMessage,
    bool clearError = false,
    String? detailErrorMessage,
    bool clearDetailError = false,
  }) =>
      OrganizerScrimState(
        seriesList: seriesList ?? this.seriesList,
        statusFilter: statusFilter ?? this.statusFilter,
        statusCounts: statusCounts ?? this.statusCounts,
        currentPage: currentPage ?? this.currentPage,
        lastPage: lastPage ?? this.lastPage,
        isLoadingMore: isLoadingMore ?? this.isLoadingMore,
        meta: meta ?? this.meta,
        selectedSeries: clearSelectedSeries
            ? null
            : (selectedSeries ?? this.selectedSeries),
        selectedDate: selectedDate ?? this.selectedDate,
        sessionDates: sessionDates ?? this.sessionDates,
        sessions: sessions ?? this.sessions,
        pointSystems: pointSystems ?? this.pointSystems,
        pendingRequests: pendingRequests ?? this.pendingRequests,
        pendingRequestsCount: pendingRequestsCount ?? this.pendingRequestsCount,
        polls: polls ?? this.polls,
        isLoading: isLoading ?? this.isLoading,
        isDetailLoading: isDetailLoading ?? this.isDetailLoading,
        isMutating: isMutating ?? this.isMutating,
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
        detailErrorMessage: clearDetailError
            ? null
            : (detailErrorMessage ?? this.detailErrorMessage),
      );

  @override
  List<Object?> get props => [
        seriesList,
        statusFilter,
        statusCounts,
        currentPage,
        lastPage,
        isLoadingMore,
        meta,
        selectedSeries,
        selectedDate,
        sessionDates,
        sessions,
        pointSystems,
        pendingRequests,
        pendingRequestsCount,
        polls,
        isLoading,
        isDetailLoading,
        isMutating,
        errorMessage,
        detailErrorMessage,
      ];
}

class OrganizerScrimController extends Notifier<OrganizerScrimState> {
  static String todayIso() => ScrimFormatters.formatIsoDate(DateTime.now());

  @override
  OrganizerScrimState build() =>
      OrganizerScrimState(selectedDate: todayIso());

  Future<OrgScrimMetaEntity?> fetchMeta({bool forceRefresh = false}) async {
    if (!forceRefresh && state.meta != null) return state.meta;
    try {
      final res =
          await ref.read(apiClientProvider).get(ApiConstants.organizerScrimsMeta);
      final data = res['data'] as Map<String, dynamic>? ?? const {};
      final meta = OrganizerScrimParser.parseMeta(data);
      state = state.copyWith(meta: meta);
      return meta;
    } catch (e, st) {
      appLogger.e('Fetch organizer scrims meta failed', error: e, stackTrace: st);
      return state.meta;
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
        data: {'status': target, 'page': 1},
      );
      final rawList = res['data'];
      final list = rawList is List
          ? rawList
              .whereType<Map<String, dynamic>>()
              .map(OrganizerScrimParser.parseSeries)
              .toList()
          : <OrgScrimSeriesEntity>[];

      final meta = res['meta'] is Map ? res['meta'] as Map : const {};
      final rawCounts = meta['status_counts'];
      final counts = <String, int>{};
      if (rawCounts is Map) {
        rawCounts.forEach((k, v) {
          counts[k.toString()] =
              v is int ? v : (v is num ? v.toInt() : int.tryParse('$v') ?? 0);
        });
      }

      int parseInt(dynamic v, int fallback) =>
          v is int ? v : (v is num ? v.toInt() : int.tryParse('$v') ?? fallback);

      state = state.copyWith(
        seriesList: list,
        statusCounts: counts,
        currentPage: parseInt(meta['current_page'], 1),
        lastPage: parseInt(meta['last_page'], 1),
        isLoading: false,
      );
    } on ApiException catch (e) {
      appLogger.e('Fetch organizer scrims failed', error: e);
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (e, st) {
      appLogger.e('Unexpected organizer scrims error', error: e, stackTrace: st);
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load scrim series. Please try again.',
      );
    }
  }

  Future<void> loadMoreSeries() async {
    if (state.isLoadingMore || state.isLoading || !state.hasMoreSeries) return;
    final nextPage = state.currentPage + 1;
    state = state.copyWith(isLoadingMore: true);

    try {
      final res = await ref.read(apiClientProvider).post(
        ApiConstants.organizerScrims,
        data: {'status': state.statusFilter, 'page': nextPage},
      );
      final rawList = res['data'];
      final incoming = rawList is List
          ? rawList
              .whereType<Map<String, dynamic>>()
              .map(OrganizerScrimParser.parseSeries)
              .toList()
          : <OrgScrimSeriesEntity>[];

      final existingIds = state.seriesList.map((e) => e.id).toSet();
      final merged = [
        ...state.seriesList,
        ...incoming.where((e) => !existingIds.contains(e.id)),
      ];

      final meta = res['meta'] is Map ? res['meta'] as Map : const {};
      int parseInt(dynamic v, int fallback) =>
          v is int ? v : (v is num ? v.toInt() : int.tryParse('$v') ?? fallback);

      state = state.copyWith(
        seriesList: merged,
        currentPage: parseInt(meta['current_page'], nextPage),
        lastPage: parseInt(meta['last_page'], state.lastPage),
        isLoadingMore: false,
      );
    } catch (e, st) {
      appLogger.e('Load more scrims failed', error: e, stackTrace: st);
      state = state.copyWith(isLoadingMore: false);
    }
  }

  Future<void> fetchSeriesDetail(int seriesId, {String? date}) async {
    final targetDate = date ?? state.selectedDate ?? todayIso();
    final isDifferentSeries = state.selectedSeries?.id != seriesId;
    state = state.copyWith(
      selectedDate: targetDate,
      isDetailLoading: true,
      clearDetailError: true,
      clearSelectedSeries: isDifferentSeries,
      sessions: isDifferentSeries ? const [] : null,
      sessionDates: isDifferentSeries ? const [] : null,
      pendingRequests: isDifferentSeries ? const [] : null,
      pendingRequestsCount: isDifferentSeries ? 0 : null,
      polls: isDifferentSeries ? const [] : null,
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
      final rawPointSystems = data['point_systems'];
      final rawPending = data['pending_requests'];
      final rawPolls = data['polls'];
      final pendingCountRaw = data['pending_requests_count'];

      final parsedPending = rawPending is List
          ? rawPending
              .whereType<Map>()
              .map(
                (e) => OrganizerScrimParser.parsePendingRequest(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList()
          : state.pendingRequests;

      final parsedPolls = rawPolls is List
          ? rawPolls
              .whereType<Map>()
              .map(
                (e) => OrganizerScrimParser.parsePoll(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList()
          : state.polls;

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
        pointSystems: rawPointSystems is List
            ? rawPointSystems
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
            : state.pointSystems,
        pendingRequests: parsedPending,
        pendingRequestsCount: pendingCountRaw is int
            ? pendingCountRaw
            : (pendingCountRaw is num
                ? pendingCountRaw.toInt()
                : parsedPending
                    .where((r) => r.status.toLowerCase() == 'pending')
                    .length),
        polls: parsedPolls,
        isDetailLoading: false,
      );
    } on ApiException catch (e) {
      state = state.copyWith(
        isDetailLoading: false,
        detailErrorMessage: e.message,
      );
    } catch (e, st) {
      appLogger.e('Unexpected scrim detail error', error: e, stackTrace: st);
      state = state.copyWith(
        isDetailLoading: false,
        detailErrorMessage: 'Failed to load scrim details. Please try again.',
      );
    }
  }

  Future<ScrimActionResult> _mutate(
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
      return ScrimActionResult(
        ok: true,
        message: res['message'] as String? ?? fallbackSuccess,
      );
    } on ApiException catch (e) {
      state = state.copyWith(isMutating: false);
      final msg = e.message.trim().isNotEmpty
          ? e.message
          : (e.fieldErrors.isNotEmpty
              ? e.fieldErrors.values.first
              : 'Validation failed. Please check your input.');
      return ScrimActionResult(
        ok: false,
        message: msg,
        fieldErrors: e.fieldErrors,
        statusCode: e.statusCode,
      );
    } catch (e, st) {
      appLogger.e('Scrim mutation failed', error: e, stackTrace: st);
      state = state.copyWith(isMutating: false);
      return const ScrimActionResult(
        ok: false,
        message: 'Action failed. Please try again.',
      );
    }
  }

  Future<ScrimActionResult> createSeries(Map<String, dynamic> payload) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
              ApiConstants.organizerScrimsStore,
              data: payload,
            ),
        fallbackSuccess: 'Scrim series created successfully!',
        reloadList: true,
      );

  Future<ScrimActionResult> updateSeries(
    int seriesId,
    Map<String, dynamic> payload,
  ) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
              ApiConstants.organizerScrimsUpdate,
              data: {
                'scrim_series_id': seriesId,
                ...payload,
              },
            ),
        fallbackSuccess: 'Scrim series updated successfully!',
        reloadSeriesId: seriesId,
        reloadList: true,
      );

  Future<ScrimActionResult> changeStatus(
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

  Future<ScrimActionResult> generateSessions(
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
            'message': 'Generated ${created ?? 0} new slot(s).',
          };
        },
        fallbackSuccess: 'Slots generated.',
        reloadSeriesId: seriesId,
      );

  Future<ScrimActionResult> lockSession(int seriesId, int sessionId) => _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.organizerScrimsSessionsLock,
          data: {'session_id': sessionId},
        ),
        fallbackSuccess: 'Slot locked and matches prepared.',
        reloadSeriesId: seriesId,
      );

  Future<ScrimActionResult> unlockSession(int seriesId, int sessionId) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.organizerScrimsSessionsUnlock,
          data: {'session_id': sessionId},
        ),
        fallbackSuccess: 'Slot unlocked.',
        reloadSeriesId: seriesId,
      );

  Future<ScrimActionResult> approveBooking(int seriesId, int bookingId) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.organizerScrimsBookingsApprove,
          data: {'booking_id': bookingId},
        ),
        fallbackSuccess: 'Booking approved.',
        reloadSeriesId: seriesId,
      );

  Future<ScrimActionResult> rejectBooking(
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

  Future<ScrimActionResult> registerTeam(
    int seriesId,
    int sessionId, {
    required String name,
    String? shortName,
    String? country,
    List<Map<String, dynamic>> players = const [],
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
            if (players.isNotEmpty) 'players': players,
          },
        ),
        fallbackSuccess: 'Team registered and confirmed.',
        reloadSeriesId: seriesId,
      );

  Future<ScrimActionResult> createMatch(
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

  Future<ScrimActionResult> updateMatch(
    int seriesId, {
    required int matchId,
    int? matchNumber,
    String? name,
    String? map,
    String? scheduledAt,
    String? status,
  }) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.matchesUpdate,
          data: {
            'match_id': matchId,
            if (matchNumber != null) 'match_number': matchNumber,
            if (name != null) 'name': name.trim(),
            if (map != null) 'map': map.trim(),
            if (scheduledAt != null && scheduledAt.trim().isNotEmpty)
              'scheduled_at': scheduledAt.trim(),
            if (status != null && status.trim().isNotEmpty)
              'status': status.trim(),
          },
        ),
        fallbackSuccess: 'Match updated.',
        reloadSeriesId: seriesId,
      );

  Future<ScrimActionResult> deleteMatch(
    int seriesId, {
    required int matchId,
  }) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.matchesDelete,
          data: {'match_id': matchId},
        ),
        fallbackSuccess: 'Match deleted.',
        reloadSeriesId: seriesId,
      );

  Future<List<Map<String, dynamic>>> fetchMatchResults(int matchId) async {
    final res = await ref.read(apiClientProvider).post(
      ApiConstants.matchesResultsShow,
      data: {'match_id': matchId},
    );
    final raw = res['data'];
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return const [];
  }

  Future<ScrimActionResult> submitMatchResults(
    int seriesId, {
    required int matchId,
    required List<Map<String, dynamic>> results,
  }) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.matchesResultsStore,
          data: {
            'match_id': matchId,
            'results': results,
          },
        ),
        fallbackSuccess: 'Match results saved & standings updated!',
        reloadSeriesId: seriesId,
      );

  Future<ScrimActionResult> deleteMatchResults(
    int seriesId, {
    required int matchId,
  }) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.matchesResultsDelete,
          data: {'match_id': matchId},
        ),
        fallbackSuccess: 'Match results cleared.',
        reloadSeriesId: seriesId,
      );

  Future<List<OrgScrimStandingEntity>> fetchSessionStandings(
    int sessionId,
  ) async {
    final res = await ref.read(apiClientProvider).post(
      ApiConstants.playerScrimsStandings,
      data: {'session_id': sessionId},
    );
    final data = res['data'];
    final rawRows = data is Map ? data['standings'] : null;
    if (rawRows is! List) return const [];

    int toInt(dynamic v) {
      if (v is int) return v;
      if (v is num) return v.toInt();
      if (v is String) return int.tryParse(v.trim()) ?? 0;
      return 0;
    }

    String? str(dynamic v) {
      if (v == null) return null;
      final s = v.toString().trim();
      return s.isEmpty ? null : s;
    }

    return rawRows.whereType<Map>().map((raw) {
      final r = Map<String, dynamic>.from(raw);
      final team = r['team'] is Map
          ? Map<String, dynamic>.from(r['team'] as Map)
          : const <String, dynamic>{};
      return OrgScrimStandingEntity(
        rank: toInt(r['rank']),
        points: toInt(r['points']),
        kills: toInt(r['kills']),
        wins: toInt(r['wins']),
        matches: toInt(r['matches']),
        placementPoints: toInt(r['placement_points']),
        killPoints: toInt(r['kill_points']),
        sessionsPlayed: toInt(r['sessions_played']),
        teamName: str(team['name']),
        teamShortName: str(team['short_name']),
      );
    }).toList();
  }

  Future<ScrimActionResult> publishRoom(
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
        fallbackSuccess:
            publish ? 'Room published to confirmed teams!' : 'Room saved as draft.',
        reloadSeriesId: seriesId,
      );

  Future<List<Map<String, dynamic>>> fetchPointSystems({int? groupId}) async {
    final res = await ref.read(apiClientProvider).post(
      ApiConstants.pointSystemsList,
      data: groupId != null ? {'group_id': groupId} : const <String, dynamic>{},
    );
    final raw = res['data'];
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return const [];
  }

  Future<ScrimActionResult> createPointSystem({
    int? groupId,
    required String name,
    required String code,
    required double killPoint,
    String? description,
    required List<Map<String, dynamic>> rules,
    int? reloadSeriesId,
  }) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.pointSystems,
          data: {
            if (groupId != null) 'group_id': groupId,
            'name': name.trim(),
            'code': code.trim(),
            'kill_point': killPoint,
            if (description != null && description.trim().isNotEmpty)
              'description': description.trim(),
            'rules': rules,
          },
        ),
        fallbackSuccess: 'Point system configured successfully!',
        reloadSeriesId: reloadSeriesId,
      );

  Future<ScrimActionResult> updatePointSystem({
    required int pointSystemId,
    int? groupId,
    required String name,
    required String code,
    required double killPoint,
    String? description,
    required List<Map<String, dynamic>> rules,
    int? reloadSeriesId,
  }) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.pointSystemsUpdate,
          data: {
            'point_system_id': pointSystemId,
            if (groupId != null) 'group_id': groupId,
            'name': name.trim(),
            'code': code.trim(),
            'kill_point': killPoint,
            if (description != null) 'description': description.trim(),
            'rules': rules,
          },
        ),
        fallbackSuccess: 'Point system updated!',
        reloadSeriesId: reloadSeriesId,
      );

  Future<ScrimActionResult> deletePointSystem({
    required int pointSystemId,
    int? reloadSeriesId,
  }) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.pointSystemsDelete,
          data: {'point_system_id': pointSystemId},
        ),
        fallbackSuccess: 'Point system deleted.',
        reloadSeriesId: reloadSeriesId,
      );

  // ── Match Detail / Slots / Teams ──

  Future<Map<String, dynamic>?> showMatchDetail(int matchId) async {
    final res = await ref.read(apiClientProvider).post(
      ApiConstants.matchesShow,
      data: {'match_id': matchId},
    );
    final raw = res['data'];
    return raw is Map ? Map<String, dynamic>.from(raw) : null;
  }

  Future<ScrimActionResult> addTeamToMatch(
    int seriesId, {
    required int matchId,
    required int teamId,
    int? slot,
  }) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.matchesAddTeam,
          data: {
            'match_id': matchId,
            'team_id': teamId,
            if (slot != null) 'slot': slot,
          },
        ),
        fallbackSuccess: 'Team added to match.',
        reloadSeriesId: seriesId,
      );

  Future<ScrimActionResult> removeTeamFromMatch(
    int seriesId, {
    required int matchId,
    required int teamId,
  }) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.matchesRemoveTeam,
          data: {'match_id': matchId, 'team_id': teamId},
        ),
        fallbackSuccess: 'Team removed from match.',
        reloadSeriesId: seriesId,
      );

  Future<ScrimActionResult> updateMatchSlots(
    int seriesId, {
    required int matchId,
    required List<Map<String, dynamic>> slots,
  }) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.matchesUpdateSlots,
          data: {'match_id': matchId, 'slots': slots},
        ),
        fallbackSuccess: 'Match slots updated!',
        reloadSeriesId: seriesId,
      );

  // ── Per-Match Leaderboard ──

  Future<List<Map<String, dynamic>>> fetchMatchLeaderboard(int matchId) async {
    final res = await ref.read(apiClientProvider).post(
      ApiConstants.leaderboardMatch,
      data: {'match_id': matchId, 'per_page': 100, 'limit': 100},
    );
    final raw = res['data'];
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    if (raw is Map && raw['data'] is List) {
      return (raw['data'] as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return const [];
  }

  // ── Team Roster / Players ──

  Future<List<Map<String, dynamic>>> fetchTeamPlayers({
    required int tournamentId,
    required int teamId,
  }) async {
    final res = await ref.read(apiClientProvider).get(
          ApiConstants.tournamentTeamPlayers(tournamentId, teamId),
        );
    final raw = res['data'];
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return const [];
  }

  Future<ScrimActionResult> addTeamPlayer({
    required int tournamentId,
    required int teamId,
    required String name,
    String? gameUid,
    String? role,
  }) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.tournamentTeamPlayers(tournamentId, teamId),
          data: {
            'name': name.trim(),
            if (gameUid != null && gameUid.trim().isNotEmpty)
              'game_uid': gameUid.trim(),
            if (role != null && role.trim().isNotEmpty) 'role': role.trim(),
          },
        ),
        fallbackSuccess: 'Player added to roster.',
      );

  Future<ScrimActionResult> updateTeamPlayer({
    required int tournamentId,
    required int teamId,
    required int playerId,
    required String name,
    String? gameUid,
    String? role,
  }) =>
      _mutate(
        () => ref.read(apiClientProvider).put(
          ApiConstants.tournamentTeamPlayer(tournamentId, teamId, playerId),
          data: {
            'name': name.trim(),
            if (gameUid != null && gameUid.trim().isNotEmpty)
              'game_uid': gameUid.trim(),
            if (role != null && role.trim().isNotEmpty) 'role': role.trim(),
          },
        ),
        fallbackSuccess: 'Player updated.',
      );

  Future<ScrimActionResult> deleteTeamPlayer({
    required int tournamentId,
    required int teamId,
    required int playerId,
  }) =>
      _mutate(
        () async {
          await ref.read(apiClientProvider).delete(
                ApiConstants.tournamentTeamPlayer(
                  tournamentId,
                  teamId,
                  playerId,
                ),
              );
          return const {};
        },
        fallbackSuccess: 'Player removed from roster.',
      );

  // ── Native Scrim Point Systems (NO 403!) ──

  Future<ScrimActionResult> createScrimPointSystem(
    int seriesId, {
    required String name,
    String? code,
    required double killPoint,
    String? description,
    required List<Map<String, dynamic>> rules,
    String assignTo = 'series',
    int? sessionId,
  }) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.organizerScrimsPointSystemsStore,
          data: {
            'scrim_series_id': seriesId,
            'name': name.trim(),
            if (code != null && code.trim().isNotEmpty) 'code': code.trim(),
            'kill_point': killPoint,
            if (description != null && description.trim().isNotEmpty)
              'description': description.trim(),
            'rules': rules,
            'assign_to': assignTo,
            if (sessionId != null) 'session_id': sessionId,
          },
        ),
        fallbackSuccess: 'Point system saved!',
        reloadSeriesId: seriesId,
      );

  Future<ScrimActionResult> updateScrimPointSystem(
    int seriesId, {
    required int pointSystemId,
    required String name,
    String? code,
    required double killPoint,
    String? description,
    required List<Map<String, dynamic>> rules,
  }) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.organizerScrimsPointSystemsUpdate,
          data: {
            'scrim_series_id': seriesId,
            'point_system_id': pointSystemId,
            'name': name.trim(),
            if (code != null && code.trim().isNotEmpty) 'code': code.trim(),
            'kill_point': killPoint,
            if (description != null) 'description': description.trim(),
            'rules': rules,
          },
        ),
        fallbackSuccess: 'Point system updated!',
        reloadSeriesId: seriesId,
      );

  Future<ScrimActionResult> assignSessionPointSystem(
    int seriesId,
    int sessionId, {
    int? pointSystemId,
  }) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.organizerScrimsSessionsPointSystem,
          data: {
            'session_id': sessionId,
            'points_system_id': pointSystemId,
          },
        ),
        fallbackSuccess: pointSystemId != null
            ? 'Slot point system updated.'
            : 'Slot reset to series/default point system.',
        reloadSeriesId: seriesId,
      );

  // ── Native Slot CRUD (Single / Custom / Edit / Delete) ──

  Future<ScrimActionResult> storeSessionFromTemplate(
    int seriesId, {
    required String sessionDate,
    required int slotTemplateId,
  }) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.organizerScrimsSessionsStore,
          data: {
            'scrim_series_id': seriesId,
            'session_date': sessionDate,
            'slot_template_id': slotTemplateId,
          },
        ),
        fallbackSuccess: 'Slot added!',
        reloadSeriesId: seriesId,
      );

  Future<ScrimActionResult> storeCustomSession(
    int seriesId, {
    required String sessionDate,
    String? label,
    required String startTime,
    required String endTime,
    int? capacity,
  }) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.organizerScrimsSessionsCustom,
          data: {
            'scrim_series_id': seriesId,
            'session_date': sessionDate,
            if (label != null && label.trim().isNotEmpty) 'label': label.trim(),
            'start_time': startTime,
            'end_time': endTime,
            if (capacity != null) 'capacity': capacity,
          },
        ),
        fallbackSuccess: 'Custom slot added!',
        reloadSeriesId: seriesId,
      );

  Future<ScrimActionResult> updateSession(
    int seriesId,
    int sessionId, {
    required String sessionDate,
    String? label,
    required String startTime,
    required String endTime,
    int? capacity,
    String? bookingOpensAt,
    String? bookingClosesAt,
    bool reopenBooking = false,
  }) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.organizerScrimsSessionsUpdate,
          data: {
            'session_id': sessionId,
            'session_date': sessionDate,
            if (label != null && label.trim().isNotEmpty) 'label': label.trim(),
            'start_time': startTime,
            'end_time': endTime,
            'capacity': capacity,
            'booking_opens_at': bookingOpensAt,
            'booking_closes_at': bookingClosesAt,
            'reopen_booking': reopenBooking,
          },
        ),
        fallbackSuccess: 'Slot updated!',
        reloadSeriesId: seriesId,
      );

  Future<ScrimActionResult> deleteSession(int seriesId, int sessionId) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.organizerScrimsSessionsDelete,
          data: {'session_id': sessionId},
        ),
        fallbackSuccess: 'Slot deleted.',
        reloadSeriesId: seriesId,
      );

  // ── Native Match Shells / Delete / Import / Slot Lineup ──

  Future<ScrimActionResult> generateSessionMatches(
    int seriesId,
    int sessionId, {
    int? count,
  }) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.organizerScrimsSessionsMatchGenerate,
          data: {
            'session_id': sessionId,
            if (count != null) 'count': count,
          },
        ),
        fallbackSuccess: 'Matches generated!',
        reloadSeriesId: seriesId,
      );

  Future<ScrimActionResult> deleteSessionMatch(
    int seriesId,
    int sessionId, {
    required int matchId,
  }) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.organizerScrimsSessionsMatchDelete,
          data: {
            'session_id': sessionId,
            'match_id': matchId,
          },
        ),
        fallbackSuccess: 'Match deleted.',
        reloadSeriesId: seriesId,
      );

  Future<ScrimActionResult> updateSessionSlots(
    int seriesId,
    int sessionId, {
    required List<Map<String, dynamic>> slots,
  }) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.organizerScrimsSessionsUpdateSlots,
          data: {
            'session_id': sessionId,
            'slots': slots,
          },
        ),
        fallbackSuccess: 'Slot lineup saved!',
        reloadSeriesId: seriesId,
      );

  Future<ScrimActionResult> importMatchTeams(
    int seriesId,
    int sessionId, {
    required int matchId,
    bool shuffle = false,
  }) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.organizerScrimsSessionsImportMatchTeams,
          data: {
            'session_id': sessionId,
            'match_id': matchId,
            'shuffle': shuffle,
          },
        ),
        fallbackSuccess: 'Confirmed teams imported into match!',
        reloadSeriesId: seriesId,
      );

  // ── Native Scrim Team Roster CRUD ──

  Future<ScrimActionResult> storeScrimPlayer(
    int seriesId, {
    required int teamId,
    required String name,
    String? gameUid,
    String? role,
  }) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.organizerScrimsPlayersStore,
          data: {
            'scrim_series_id': seriesId,
            'team_id': teamId,
            'name': name.trim(),
            if (gameUid != null && gameUid.trim().isNotEmpty)
              'game_uid': gameUid.trim(),
            if (role != null && role.trim().isNotEmpty) 'role': role.trim(),
          },
        ),
        fallbackSuccess: 'Player added to squad!',
        reloadSeriesId: seriesId,
      );

  Future<ScrimActionResult> updateScrimPlayer(
    int seriesId, {
    required int playerId,
    required String name,
    String? gameUid,
    String? role,
  }) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.organizerScrimsPlayersUpdate,
          data: {
            'scrim_series_id': seriesId,
            'player_id': playerId,
            'name': name.trim(),
            if (gameUid != null && gameUid.trim().isNotEmpty)
              'game_uid': gameUid.trim(),
            if (role != null && role.trim().isNotEmpty) 'role': role.trim(),
          },
        ),
        fallbackSuccess: 'Player updated!',
        reloadSeriesId: seriesId,
      );

  Future<ScrimActionResult> deleteScrimPlayer(
    int seriesId, {
    required int playerId,
  }) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.organizerScrimsPlayersDelete,
          data: {
            'scrim_series_id': seriesId,
            'player_id': playerId,
          },
        ),
        fallbackSuccess: 'Player removed from squad.',
        reloadSeriesId: seriesId,
      );

  // ── Cumulative Series Standings ──

  Future<List<OrgScrimStandingEntity>> fetchSeriesStandings(
    int seriesId, {
    String period = 'all',
    String? from,
    String? to,
  }) async {
    final res = await ref.read(apiClientProvider).post(
      ApiConstants.organizerScrimsStandings,
      data: {
        'scrim_series_id': seriesId,
        'period': period,
        if (from != null && from.isNotEmpty) 'from': from,
        if (to != null && to.isNotEmpty) 'to': to,
      },
    );
    final data = res['data'];
    final rawRows = data is Map ? (data['rows'] ?? data['standings']) : null;
    if (rawRows is! List) return const [];

    int toInt(dynamic v) {
      if (v is int) return v;
      if (v is num) return v.toInt();
      if (v is String) return int.tryParse(v.trim()) ?? 0;
      return 0;
    }

    String? str(dynamic v) {
      if (v == null) return null;
      final s = v.toString().trim();
      return s.isEmpty ? null : s;
    }

    return rawRows.whereType<Map>().map((raw) {
      final r = Map<String, dynamic>.from(raw);
      final team = r['team'] is Map
          ? Map<String, dynamic>.from(r['team'] as Map)
          : const <String, dynamic>{};
      return OrgScrimStandingEntity(
        rank: toInt(r['rank']),
        points: toInt(r['points']),
        kills: toInt(r['kills']),
        wins: toInt(r['wins']),
        matches: toInt(r['matches']),
        placementPoints: toInt(r['placement_points']),
        killPoints: toInt(r['kill_points']),
        sessionsPlayed: toInt(r['sessions_played']),
        teamName: str(team['name']) ?? str(r['team_name']),
        teamShortName: str(team['short_name']) ?? str(r['team_short_name']),
      );
    }).toList();
  }

  // ── Bulk Approve Pending ──

  Future<ScrimActionResult> approveAllBookings(
    int seriesId, {
    int? sessionId,
  }) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.organizerScrimsBookingsApproveAll,
          data: {
            'scrim_series_id': seriesId,
            if (sessionId != null) 'session_id': sessionId,
          },
        ),
        fallbackSuccess: 'Approved pending bookings!',
        reloadSeriesId: seriesId,
      );

  // ── Match Proof Submissions & OCR ──

  Future<List<Map<String, dynamic>>> fetchMatchProofs(int matchId) async {
    final res = await ref.read(apiClientProvider).post(
      ApiConstants.organizerScrimsSessionsMatchProofs,
      data: {'match_id': matchId},
    );
    final data = res['data'];
    final rawList = data is Map ? (data['submissions'] ?? data['proofs']) : data;
    if (rawList is List) {
      return rawList
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return const [];
  }

  Future<ScrimActionResult> reviewMatchProof(
    int seriesId, {
    required int submissionId,
    required String status, // 'approved' | 'rejected'
    String? organizerNote,
  }) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.organizerScrimsSessionsMatchProofsReview,
          data: {
            'submission_id': submissionId,
            'status': status,
            if (organizerNote != null && organizerNote.trim().isNotEmpty)
              'organizer_note': organizerNote.trim(),
          },
        ),
        fallbackSuccess: 'Proof submission marked $status.',
        reloadSeriesId: seriesId,
      );

  Future<Map<String, dynamic>?> ocrParseMatchProof({
    required int submissionId,
    String? driver,
    int? startingRank,
  }) async {
    final res = await ref.read(apiClientProvider).post(
      ApiConstants.organizerScrimsSessionsMatchProofsOcrParse,
      data: {
        'submission_id': submissionId,
        if (driver != null && driver.isNotEmpty) 'driver': driver,
        if (startingRank != null) 'starting_rank': startingRank,
      },
    );
    final data = res['data'];
    return data is Map ? Map<String, dynamic>.from(data) : null;
  }

  // ── Scrim Polls ──

  Future<List<OrgScrimPollEntity>> fetchPolls(int seriesId) async {
    final res = await ref.read(apiClientProvider).post(
      ApiConstants.organizerScrimsPolls,
      data: {'scrim_series_id': seriesId},
    );
    final raw = res['data'];
    if (raw is! List) return const [];
    final polls = raw
        .whereType<Map>()
        .map((e) => OrganizerScrimParser.parsePoll(Map<String, dynamic>.from(e)))
        .toList();
    state = state.copyWith(polls: polls);
    return polls;
  }

  Future<ScrimActionResult> createPoll(
    int seriesId, {
    required String title,
    String? description,
    String scope = 'scrim_series',
    String voterScope = 'public',
    bool allowMultiple = false,
    int? scrimSessionId,
    required List<String> options,
  }) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.organizerScrimsPollsStore,
          data: {
            'scrim_series_id': seriesId,
            'title': title.trim(),
            if (description != null && description.trim().isNotEmpty)
              'description': description.trim(),
            'scope': scope,
            'voter_scope': voterScope,
            'allow_multiple': allowMultiple,
            if (scope == 'scrim_session' && scrimSessionId != null)
              'scrim_session_id': scrimSessionId,
            'options': options
                .map((o) => {'label': o.trim()})
                .where((o) => o['label']!.isNotEmpty)
                .toList(),
          },
        ),
        fallbackSuccess: 'Poll created!',
        reloadSeriesId: seriesId,
      );

  Future<ScrimActionResult> togglePollStatus(
    int seriesId, {
    required int pollId,
    required String status, // 'active' | 'closed'
  }) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.organizerScrimsPollsStatus,
          data: {
            'scrim_series_id': seriesId,
            'poll_id': pollId,
            'status': status,
          },
        ),
        fallbackSuccess: status == 'active' ? 'Poll reopened.' : 'Poll closed.',
        reloadSeriesId: seriesId,
      );

  Future<ScrimActionResult> deletePoll(
    int seriesId, {
    required int pollId,
  }) =>
      _mutate(
        () => ref.read(apiClientProvider).post(
          ApiConstants.organizerScrimsPollsDelete,
          data: {
            'scrim_series_id': seriesId,
            'poll_id': pollId,
          },
        ),
        fallbackSuccess: 'Poll deleted.',
        reloadSeriesId: seriesId,
      );

  // ── Excel Export / Template Bytes ──

  Future<List<int>> downloadExcelBytes(String endpoint) =>
      ref.read(apiClientProvider).getBytes(endpoint);
}

final organizerScrimControllerProvider =
    NotifierProvider<OrganizerScrimController, OrganizerScrimState>(
  OrganizerScrimController.new,
  dependencies: [],
);
