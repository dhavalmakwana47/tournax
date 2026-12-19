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
    this.selectedTab = 0,
    this.selectedDate,
    this.selectedSeriesId,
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
  final int selectedTab;

  /// `null` means All Upcoming (`>= today`); otherwise `YYYY-MM-DD`.
  final String? selectedDate;
  final int? selectedSeriesId;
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
    int? selectedTab,
    String? selectedDate,
    bool clearSelectedDate = false,
    int? selectedSeriesId,
    bool clearSelectedSeriesId = false,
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
        selectedTab: selectedTab ?? this.selectedTab,
        selectedDate:
            clearSelectedDate ? null : (selectedDate ?? this.selectedDate),
        selectedSeriesId: clearSelectedSeriesId
            ? null
            : (selectedSeriesId ?? this.selectedSeriesId),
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
        selectedTab,
        selectedDate,
        selectedSeriesId,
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
  static String _todayIso() {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  @override
  PlayerScrimState build() => PlayerScrimState(selectedDate: _todayIso());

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

  Future<void> selectDate(String? date) async {
    state = state.copyWith(
      selectedDate: date,
      clearSelectedDate: date == null,
      isLoading: true,
      clearError: true,
    );
    await _reloadSessions();
  }

  Future<void> filterBySeries(int? seriesId) async {
    state = state.copyWith(
      selectedTab: 0,
      selectedSeriesId: seriesId,
      clearSelectedSeriesId: seriesId == null,
      isLoading: true,
      clearError: true,
    );
    await _reloadSessions();
  }

  Future<void> _reloadSessions() async {
    try {
      final res = await ref.read(apiClientProvider).post(
        ApiConstants.playerScrimsSessions,
        data: {
          'page': 1,
          'per_page': 15,
          if (state.selectedDate != null && state.selectedDate!.isNotEmpty)
            'date': state.selectedDate,
          if (state.selectedSeriesId != null)
            'scrim_series_id': state.selectedSeriesId,
        },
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
        errorMessage: 'Failed to load sessions.',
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
    required int seriesId,
    required String referenceCode,
  }) async {
    final res = await ref.read(apiClientProvider).post(
      ApiConstants.playerScrimsLookup,
      data: {
        'scrim_series_id': seriesId,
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
    final date = state.selectedDate;

    try {
      final results = await Future.wait([
        api.post(ApiConstants.playerScrims),
        api.post(
          ApiConstants.playerScrimsSessions,
          data: {
            'page': 1,
            'per_page': 15,
            if (date != null && date.isNotEmpty) 'date': date,
            if (state.selectedSeriesId != null)
              'scrim_series_id': state.selectedSeriesId,
          },
        ),
        api.post(
          ApiConstants.playerScrimsBookings,
          data: {
            'page': 1,
            'per_page': 15,
            'status': state.selectedBookingStatus,
          },
        ),
      ]);

      state = state.copyWith(
        series: PlayerScrimParser.parseSeries(results[0]['data']),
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
      final date = state.selectedDate;
      final res = await ref.read(apiClientProvider).post(
        ApiConstants.playerScrimsSessions,
        data: {
          'page': state.sessionsPage + 1,
          'per_page': 15,
          if (date != null && date.isNotEmpty) 'date': date,
          if (state.selectedSeriesId != null)
            'scrim_series_id': state.selectedSeriesId,
        },
      );
      state = state.copyWith(
        sessions: [
          ...state.sessions,
          ...PlayerScrimParser.parseSessions(res['data']),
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
      state = state.copyWith(
        bookings: [
          ...state.bookings,
          ...PlayerScrimParser.parseBookings(res['data']),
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

  Future<List<ScrimRoomMatchEntity>> fetchRoom(int sessionId) async {
    final res = await ref.read(apiClientProvider).post(
      ApiConstants.playerScrimsRoom,
      data: {'session_id': sessionId},
    );
    return PlayerScrimParser.parseRooms(res['data']);
  }
}

final playerScrimControllerProvider =
    NotifierProvider<PlayerScrimController, PlayerScrimState>(
  PlayerScrimController.new,
  dependencies: [],
);
