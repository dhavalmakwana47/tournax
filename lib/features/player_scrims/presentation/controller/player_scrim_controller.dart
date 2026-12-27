import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_constants.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/utils/app_logger.dart';
import '../../domain/player_scrim_entity.dart';

class PlayerScrimState extends Equatable {
  const PlayerScrimState({
    this.series = const [],
    this.sessions = const [],
    this.bookings = const [],
    this.games = const [],
    this.selectedTab = 0,
    this.selectedDate,
    this.selectedSeriesId,
    this.selectedGameId,
    this.searchQuery = '',
    this.selectedBookingStatus = 'all',
    this.bookingCounts = const ScrimBookingCountsEntity(),
    this.sessionsPage = 1,
    this.sessionsLastPage = 1,
    this.isLoadingMoreSessions = false,
    this.bookingsPage = 1,
    this.bookingsLastPage = 1,
    this.isLoadingMoreBookings = false,
    this.isLoading = false,
    this.isMutating = false,
    this.errorMessage,
  });

  final List<ScrimSeriesEntity> series;
  final List<ScrimSessionEntity> sessions;
  final List<ScrimBookingEntity> bookings;
  final List<ScrimGameFilterEntity> games;
  final int selectedTab;

  /// `null` means All Upcoming (`>= today`); otherwise `YYYY-MM-DD`.
  final String? selectedDate;
  final int? selectedSeriesId;
  final int? selectedGameId;
  final String searchQuery;
  final String selectedBookingStatus;
  final ScrimBookingCountsEntity bookingCounts;
  final int sessionsPage;
  final int sessionsLastPage;
  final bool isLoadingMoreSessions;
  final int bookingsPage;
  final int bookingsLastPage;
  final bool isLoadingMoreBookings;
  final bool isLoading;
  final bool isMutating;
  final String? errorMessage;

  bool get hasMoreSessions => sessionsPage < sessionsLastPage;
  bool get hasMoreBookings => bookingsPage < bookingsLastPage;

  PlayerScrimState copyWith({
    List<ScrimSeriesEntity>? series,
    List<ScrimSessionEntity>? sessions,
    List<ScrimBookingEntity>? bookings,
    List<ScrimGameFilterEntity>? games,
    int? selectedTab,
    String? selectedDate,
    bool clearSelectedDate = false,
    int? selectedSeriesId,
    bool clearSelectedSeriesId = false,
    int? selectedGameId,
    bool clearSelectedGameId = false,
    String? searchQuery,
    String? selectedBookingStatus,
    ScrimBookingCountsEntity? bookingCounts,
    int? sessionsPage,
    int? sessionsLastPage,
    bool? isLoadingMoreSessions,
    int? bookingsPage,
    int? bookingsLastPage,
    bool? isLoadingMoreBookings,
    bool? isLoading,
    bool? isMutating,
    String? errorMessage,
    bool clearError = false,
  }) =>
      PlayerScrimState(
        series: series ?? this.series,
        sessions: sessions ?? this.sessions,
        bookings: bookings ?? this.bookings,
        games: games ?? this.games,
        selectedTab: selectedTab ?? this.selectedTab,
        selectedDate:
            clearSelectedDate ? null : (selectedDate ?? this.selectedDate),
        selectedSeriesId: clearSelectedSeriesId
            ? null
            : (selectedSeriesId ?? this.selectedSeriesId),
        selectedGameId: clearSelectedGameId
            ? null
            : (selectedGameId ?? this.selectedGameId),
        searchQuery: searchQuery ?? this.searchQuery,
        selectedBookingStatus:
            selectedBookingStatus ?? this.selectedBookingStatus,
        bookingCounts: bookingCounts ?? this.bookingCounts,
        sessionsPage: sessionsPage ?? this.sessionsPage,
        sessionsLastPage: sessionsLastPage ?? this.sessionsLastPage,
        isLoadingMoreSessions:
            isLoadingMoreSessions ?? this.isLoadingMoreSessions,
        bookingsPage: bookingsPage ?? this.bookingsPage,
        bookingsLastPage: bookingsLastPage ?? this.bookingsLastPage,
        isLoadingMoreBookings:
            isLoadingMoreBookings ?? this.isLoadingMoreBookings,
        isLoading: isLoading ?? this.isLoading,
        isMutating: isMutating ?? this.isMutating,
        errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      );

  @override
  List<Object?> get props => [
        series,
        sessions,
        bookings,
        games,
        selectedTab,
        selectedDate,
        selectedSeriesId,
        selectedGameId,
        searchQuery,
        selectedBookingStatus,
        bookingCounts,
        sessionsPage,
        sessionsLastPage,
        isLoadingMoreSessions,
        bookingsPage,
        bookingsLastPage,
        isLoadingMoreBookings,
        isLoading,
        isMutating,
        errorMessage,
      ];
}

class PlayerScrimController extends Notifier<PlayerScrimState> {
  static String todayIso() => PlayerScrimFormatters.isoDate(DateTime.now());

  @override
  PlayerScrimState build() => PlayerScrimState(selectedDate: todayIso());

  void selectTab(int index) => state = state.copyWith(selectedTab: index);

  int _readMetaInt(Map<String, dynamic> res, String key, int fallback) {
    final p = res['pagination'];
    if (p is Map) {
      final v = p[key];
      if (v is int) return v;
      if (v is num) return v.toInt();
      if (v is String) return int.tryParse(v) ?? fallback;
    }
    return fallback;
  }

  Map<String, dynamic> _sessionsParams(int page) => {
        'page': page,
        'per_page': 15,
        if (state.selectedDate != null && state.selectedDate!.isNotEmpty)
          'date': state.selectedDate,
        if (state.selectedSeriesId != null)
          'scrim_series_id': state.selectedSeriesId,
        if (state.selectedGameId != null) 'game_id': state.selectedGameId,
        if (state.searchQuery.trim().isNotEmpty) 'q': state.searchQuery.trim(),
      };

  Map<String, dynamic> _seriesParams() => {
        if (state.selectedGameId != null) 'game_id': state.selectedGameId,
        if (state.searchQuery.trim().isNotEmpty) 'q': state.searchQuery.trim(),
      };

  Future<void> selectDate(String? date) async {
    state = state.copyWith(
      selectedDate: date,
      clearSelectedDate: date == null,
      isLoading: true,
      clearError: true,
    );
    await _reloadSessions();
  }

  Future<void> selectGame(int? gameId) async {
    state = state.copyWith(
      selectedGameId: gameId,
      clearSelectedGameId: gameId == null,
      isLoading: true,
      clearError: true,
    );
    await _reloadSeriesAndSessions();
  }

  Future<void> updateSearch(String query) async {
    state = state.copyWith(
      searchQuery: query,
      isLoading: true,
      clearError: true,
    );
    await _reloadSeriesAndSessions();
  }

  Future<void> clearFilters() async {
    state = state.copyWith(
      searchQuery: '',
      clearSelectedGameId: true,
      clearSelectedSeriesId: true,
      clearSelectedDate: true,
      isLoading: true,
      clearError: true,
    );
    await _reloadSeriesAndSessions();
  }

  Future<void> filterBySeries(int? seriesId) async {
    state = state.copyWith(
      selectedTab: 0,
      selectedSeriesId: seriesId,
      clearSelectedSeriesId: seriesId == null,
      clearSelectedDate: seriesId != null,
      isLoading: true,
      clearError: true,
    );
    await _reloadSessions();
  }

  Future<void> _reloadSeriesAndSessions() async {
    final api = ref.read(apiClientProvider);
    try {
      final results = await Future.wait([
        api.post(ApiConstants.playerScrims, data: _seriesParams()),
        api.post(ApiConstants.playerScrimsSessions, data: _sessionsParams(1)),
      ]);
      final metaGames = results[0]['meta'] is Map
          ? (results[0]['meta'] as Map)['games']
          : null;
      state = state.copyWith(
        series: PlayerScrimParser.parseSeries(results[0]['data']),
        games: metaGames != null
            ? PlayerScrimParser.parseGames(metaGames)
            : state.games,
        sessions: PlayerScrimParser.parseSessions(results[1]['data']),
        sessionsPage: _readMetaInt(results[1], 'current_page', 1),
        sessionsLastPage: _readMetaInt(results[1], 'last_page', 1),
        isLoading: false,
      );
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load scrims.',
      );
    }
  }

  Future<void> _reloadSessions() async {
    try {
      final res = await ref.read(apiClientProvider).post(
            ApiConstants.playerScrimsSessions,
            data: _sessionsParams(1),
          );
      state = state.copyWith(
        sessions: PlayerScrimParser.parseSessions(res['data']),
        sessionsPage: _readMetaInt(res, 'current_page', 1),
        sessionsLastPage: _readMetaInt(res, 'last_page', 1),
        isLoading: false,
      );
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load slots.',
      );
    }
  }

  Future<void> selectBookingStatus(String status) async {
    state = state.copyWith(
      selectedBookingStatus: status,
      isLoading: true,
      clearError: true,
    );
    try {
      final res = await ref.read(apiClientProvider).post(
        ApiConstants.playerScrimsBookings,
        data: {'page': 1, 'per_page': 15, 'status': status},
      );
      state = state.copyWith(
        bookings: PlayerScrimParser.parseBookings(res['data']),
        bookingCounts: PlayerScrimParser.parseCounts(res['counts']),
        bookingsPage: _readMetaInt(res, 'current_page', 1),
        bookingsLastPage: _readMetaInt(res, 'last_page', 1),
        isLoading: false,
      );
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load bookings.',
      );
    }
  }

  Future<Map<String, dynamic>?> lookupBooking({
    int? seriesId,
    required String referenceCode,
  }) async {
    final res = await ref.read(apiClientProvider).post(
      ApiConstants.playerScrimsLookup,
      data: {
        if (seriesId != null) 'scrim_series_id': seriesId,
        'reference_code': referenceCode.trim().toUpperCase(),
      },
    );
    final data = res['data'];
    return data is Map<String, dynamic> ? data : null;
  }

  Future<void> fetchAll({bool refresh = false}) async {
    if (!await ref.read(networkInfoProvider).isConnected) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'No internet connection. Please check your network.',
      );
      return;
    }

    state = state.copyWith(
      isLoading: !refresh || state.series.isEmpty,
      clearError: true,
    );
    final api = ref.read(apiClientProvider);

    try {
      final results = await Future.wait([
        api.post(ApiConstants.playerScrims, data: _seriesParams()),
        api.post(ApiConstants.playerScrimsSessions, data: _sessionsParams(1)),
        api.post(
          ApiConstants.playerScrimsBookings,
          data: {
            'page': 1,
            'per_page': 15,
            'status': state.selectedBookingStatus,
          },
        ),
      ]);

      final metaGames = results[0]['meta'] is Map
          ? (results[0]['meta'] as Map)['games']
          : null;

      state = state.copyWith(
        series: PlayerScrimParser.parseSeries(results[0]['data']),
        games: metaGames != null
            ? PlayerScrimParser.parseGames(metaGames)
            : state.games,
        sessions: PlayerScrimParser.parseSessions(results[1]['data']),
        sessionsPage: _readMetaInt(results[1], 'current_page', 1),
        sessionsLastPage: _readMetaInt(results[1], 'last_page', 1),
        bookings: PlayerScrimParser.parseBookings(results[2]['data']),
        bookingCounts: PlayerScrimParser.parseCounts(results[2]['counts']),
        bookingsPage: _readMetaInt(results[2], 'current_page', 1),
        bookingsLastPage: _readMetaInt(results[2], 'last_page', 1),
        isLoading: false,
      );
    } on ApiException catch (e) {
      appLogger.e('Fetch scrims failed', error: e);
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (e, st) {
      appLogger.e('Unexpected scrims error', error: e, stackTrace: st);
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load scrims.',
      );
    }
  }

  Future<void> loadMoreSessions() async {
    if (state.isLoadingMoreSessions ||
        !state.hasMoreSessions ||
        state.isLoading) {
      return;
    }

    state = state.copyWith(isLoadingMoreSessions: true);
    try {
      final res = await ref.read(apiClientProvider).post(
            ApiConstants.playerScrimsSessions,
            data: _sessionsParams(state.sessionsPage + 1),
          );
      final incoming = PlayerScrimParser.parseSessions(res['data']);
      final existing = state.sessions.map((e) => e.id).toSet();
      state = state.copyWith(
        sessions: [
          ...state.sessions,
          ...incoming.where((e) => !existing.contains(e.id)),
        ],
        sessionsPage: _readMetaInt(res, 'current_page', state.sessionsPage),
        sessionsLastPage:
            _readMetaInt(res, 'last_page', state.sessionsLastPage),
        isLoadingMoreSessions: false,
      );
    } catch (_) {
      state = state.copyWith(isLoadingMoreSessions: false);
    }
  }

  Future<void> loadMoreBookings() async {
    if (state.isLoadingMoreBookings ||
        !state.hasMoreBookings ||
        state.isLoading) {
      return;
    }

    state = state.copyWith(isLoadingMoreBookings: true);
    try {
      final res = await ref.read(apiClientProvider).post(
        ApiConstants.playerScrimsBookings,
        data: {
          'page': state.bookingsPage + 1,
          'per_page': 15,
          'status': state.selectedBookingStatus,
        },
      );
      final incoming = PlayerScrimParser.parseBookings(res['data']);
      final existing = state.bookings.map((e) => e.id).toSet();
      state = state.copyWith(
        bookings: [
          ...state.bookings,
          ...incoming.where((e) => !existing.contains(e.id)),
        ],
        bookingsPage: _readMetaInt(res, 'current_page', state.bookingsPage),
        bookingsLastPage:
            _readMetaInt(res, 'last_page', state.bookingsLastPage),
        isLoadingMoreBookings: false,
      );
    } catch (_) {
      state = state.copyWith(isLoadingMoreBookings: false);
    }
  }

  Future<(bool ok, String message)> bookPayload(
    Map<String, dynamic> payload,
  ) async {
    state = state.copyWith(isMutating: true);
    try {
      final res = await ref.read(apiClientProvider).post(
            ApiConstants.playerScrimsBook,
            data: payload,
          );
      state = state.copyWith(isMutating: false);
      await fetchAll(refresh: true);
      final msg =
          res['message'] as String? ?? 'Scrim slot booked successfully!';
      return (true, msg);
    } on ApiException catch (e) {
      state = state.copyWith(isMutating: false);
      final msg =
          e.fieldErrors.isNotEmpty ? e.fieldErrors.values.first : e.message;
      return (false, msg);
    } catch (_) {
      state = state.copyWith(isMutating: false);
      return (false, 'Failed to book scrim slot.');
    }
  }

  Future<(bool ok, String message)> cancelBooking(int bookingId) async {
    state = state.copyWith(isMutating: true);
    try {
      await ref.read(apiClientProvider).post(
        ApiConstants.playerScrimsBookingsCancel,
        data: {'booking_id': bookingId},
      );
      state = state.copyWith(isMutating: false);
      await fetchAll(refresh: true);
      return (true, 'Booking cancelled.');
    } on ApiException catch (e) {
      state = state.copyWith(isMutating: false);
      return (false, e.message);
    } catch (_) {
      state = state.copyWith(isMutating: false);
      return (false, 'Failed to cancel booking.');
    }
  }

  Future<List<ScrimStandingRowEntity>> fetchStandings(int sessionId) async {
    final res = await ref.read(apiClientProvider).post(
      ApiConstants.playerScrimsStandings,
      data: {'session_id': sessionId},
    );
    final data = res['data'] as Map<String, dynamic>? ?? const {};
    return PlayerScrimParser.parseStandings(data);
  }

  Future<ScrimRoomResponseEntity> fetchRoom(int sessionId) async {
    final res = await ref.read(apiClientProvider).post(
      ApiConstants.playerScrimsRoom,
      data: {'session_id': sessionId},
    );
    return PlayerScrimParser.parseRoomResponse(res);
  }

  Future<ScrimSeriesDetailPayload> fetchSeriesDetail(
    int seriesId, {
    String? date,
    String period = 'all',
    String? from,
    String? to,
  }) async {
    final res = await ref.read(apiClientProvider).post(
      ApiConstants.playerScrimsSeriesShow,
      data: {
        'scrim_series_id': seriesId,
        if (date != null && date.isNotEmpty) 'date': date,
        'period': period,
        if (from != null && from.isNotEmpty) 'from': from,
        if (to != null && to.isNotEmpty) 'to': to,
      },
    );
    final data = res['data'] as Map<String, dynamic>? ?? const {};
    return PlayerScrimParser.parseSeriesDetail(data);
  }

  Future<List<ScrimStandingRowEntity>> fetchSeriesStandings(
    int seriesId, {
    String period = 'all',
    String? from,
    String? to,
  }) async {
    final res = await ref.read(apiClientProvider).post(
      ApiConstants.playerScrimsSeriesStandings,
      data: {
        'scrim_series_id': seriesId,
        'period': period,
        if (from != null && from.isNotEmpty) 'from': from,
        if (to != null && to.isNotEmpty) 'to': to,
      },
    );
    final data = res['data'] as Map<String, dynamic>? ?? const {};
    return PlayerScrimParser.parseCumulativeStandings(data);
  }

  Future<(bool ok, String message, ScrimPollEntity? poll)> votePoll({
    required int seriesId,
    required int pollId,
    required List<int> optionIds,
  }) async {
    try {
      final res = await ref.read(apiClientProvider).post(
        ApiConstants.playerScrimsPollsVote,
        data: {
          'scrim_series_id': seriesId,
          'poll_id': pollId,
          'option_ids': optionIds,
        },
      );
      final raw = res['data'];
      final poll = raw is Map
          ? PlayerScrimParser.parsePoll(Map<String, dynamic>.from(raw))
          : null;
      return (
        true,
        res['message'] as String? ?? 'Your vote has been recorded!',
        poll,
      );
    } on ApiException catch (e) {
      return (false, e.message, null);
    } catch (_) {
      return (false, 'Could not record vote. Please try again.', null);
    }
  }

  Future<(bool ok, String message)> submitMatchProof({
    required int matchId,
    required int teamId,
    required String type, // 'proof' | 'dispute'
    int? claimedRank,
    int? claimedKills,
    String? reason,
    required List<String> imagePaths,
  }) async {
    state = state.copyWith(isMutating: true);
    try {
      final files = <MultipartFile>[];
      for (final path in imagePaths) {
        files.add(await MultipartFile.fromFile(path));
      }
      final form = FormData.fromMap({
        'match_id': matchId,
        'team_id': teamId,
        'type': type,
        if (claimedRank != null) 'claimed_rank': claimedRank,
        if (claimedKills != null) 'claimed_kills': claimedKills,
        if (reason != null && reason.trim().isNotEmpty)
          'reason': reason.trim(),
        'images[]': files,
      });
      final res = await ref.read(apiClientProvider).post(
            ApiConstants.playerMatchesSubmissions,
            data: form,
          );
      state = state.copyWith(isMutating: false);
      return (
        true,
        res['message'] as String? ?? 'Proof submitted successfully!',
      );
    } on ApiException catch (e) {
      state = state.copyWith(isMutating: false);
      final msg =
          e.fieldErrors.isNotEmpty ? e.fieldErrors.values.first : e.message;
      return (false, msg);
    } catch (_) {
      state = state.copyWith(isMutating: false);
      return (false, 'Failed to submit proof. Please try again.');
    }
  }
}

final playerScrimControllerProvider =
    NotifierProvider<PlayerScrimController, PlayerScrimState>(
  PlayerScrimController.new,
  dependencies: [],
);
