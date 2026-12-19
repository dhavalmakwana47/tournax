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
    this.isLoading = false,
    this.isMutating = false,
    this.errorMessage,
  });

  final List<ScrimSeriesEntity> series;
  final List<ScrimSessionEntity> sessions;
  final List<ScrimBookingEntity> bookings;
  final int selectedTab;
  final bool isLoading;
  final bool isMutating;
  final String? errorMessage;

  PlayerScrimState copyWith({
    List<ScrimSeriesEntity>? series,
    List<ScrimSessionEntity>? sessions,
    List<ScrimBookingEntity>? bookings,
    int? selectedTab,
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
        isLoading,
        isMutating,
        errorMessage,
      ];
}

class PlayerScrimController extends Notifier<PlayerScrimState> {
  @override
  PlayerScrimState build() => const PlayerScrimState();

  void selectTab(int index) => state = state.copyWith(selectedTab: index);

  Future<void> fetchAll({bool refresh = false}) async {
    if (!await ref.read(networkInfoProvider).isConnected) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'No internet connection. Please check your network.',
      );
      return;
    }

    state = state.copyWith(isLoading: !refresh || state.series.isEmpty, clearError: true);
    final api = ref.read(apiClientProvider);

    try {
      final results = await Future.wait([
        api.post(ApiConstants.playerScrims),
        api.post(ApiConstants.playerScrimsSessions),
        api.post(ApiConstants.playerScrimsBookings),
      ]);

      state = state.copyWith(
        series: PlayerScrimParser.parseSeries(results[0]['data']),
        sessions: PlayerScrimParser.parseSessions(results[1]['data']),
        bookings: PlayerScrimParser.parseBookings(results[2]['data']),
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

  Future<(bool ok, String message)> book({
    required int sessionId,
    required int teamId,
  }) async {
    state = state.copyWith(isMutating: true);
    try {
      await ref.read(apiClientProvider).post(
        ApiConstants.playerScrimsBook,
        data: {'session_id': sessionId, 'team_id': teamId},
      );
      state = state.copyWith(isMutating: false);
      await fetchAll(refresh: true);
      return (true, 'Scrim slot booked successfully!');
    } on ApiException catch (e) {
      state = state.copyWith(isMutating: false);
      return (false, e.message);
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
