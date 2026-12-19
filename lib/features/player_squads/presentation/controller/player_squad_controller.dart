import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/utils/app_logger.dart';
import '../../../player_dashboard/presentation/controller/player_dashboard_controller.dart';
import '../../domain/entities/player_squad_entity.dart';

class PlayerSquadState extends Equatable {
  const PlayerSquadState({
    this.overview,
    this.isLoading = false,
    this.isRefreshing = false,
    this.isMutating = false,
    this.errorMessage,
    this.selectedTab = 0,
  });

  final PlayerSquadsOverviewEntity? overview;
  final bool isLoading;
  final bool isRefreshing;
  final bool isMutating;
  final String? errorMessage;
  final int selectedTab;

  PlayerSquadState copyWith({
    PlayerSquadsOverviewEntity? overview,
    bool? isLoading,
    bool? isRefreshing,
    bool? isMutating,
    String? errorMessage,
    bool clearError = false,
    int? selectedTab,
  }) =>
      PlayerSquadState(
        overview: overview ?? this.overview,
        isLoading: isLoading ?? this.isLoading,
        isRefreshing: isRefreshing ?? this.isRefreshing,
        isMutating: isMutating ?? this.isMutating,
        errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
        selectedTab: selectedTab ?? this.selectedTab,
      );

  @override
  List<Object?> get props => [
        overview,
        isLoading,
        isRefreshing,
        isMutating,
        errorMessage,
        selectedTab,
      ];
}

class PlayerSquadController extends Notifier<PlayerSquadState> {
  @override
  PlayerSquadState build() => const PlayerSquadState();

  void selectTab(int index) => state = state.copyWith(selectedTab: index);

  Future<void> fetch({bool refresh = false}) async {
    final hasData = state.overview != null;
    state = state.copyWith(
      isLoading: !hasData,
      isRefreshing: refresh && hasData,
      clearError: true,
    );

    try {
      final overview =
          await ref.read(playerSquadRepositoryProvider).getSquadsOverview();
      state = state.copyWith(
        overview: overview,
        isLoading: false,
        isRefreshing: false,
      );
    } on ApiException catch (e) {
      appLogger.e('Fetch player squads failed', error: e);
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        errorMessage: e.message,
      );
    } catch (e, st) {
      appLogger.e('Unexpected fetch squads error', error: e, stackTrace: st);
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        errorMessage: 'Failed to load squads.',
      );
    }
  }

  Future<String?> savePreset({
    int? presetId,
    required Map<String, dynamic> payload,
  }) async {
    state = state.copyWith(isMutating: true);
    try {
      final repo = ref.read(playerSquadRepositoryProvider);
      if (presetId != null) {
        await repo.updatePreset({...payload, 'preset_id': presetId});
      } else {
        await repo.createPreset(payload);
      }
      state = state.copyWith(isMutating: false);
      await fetch(refresh: true);
      return null;
    } on ApiException catch (e) {
      state = state.copyWith(isMutating: false);
      return e.fieldErrors.isNotEmpty ? e.fieldErrors.values.first : e.message;
    } catch (_) {
      state = state.copyWith(isMutating: false);
      return 'Failed to save squad preset.';
    }
  }

  Future<String?> deletePreset(int presetId) async {
    state = state.copyWith(isMutating: true);
    try {
      await ref.read(playerSquadRepositoryProvider).deletePreset(presetId);
      state = state.copyWith(isMutating: false);
      await fetch(refresh: true);
      return null;
    } on ApiException catch (e) {
      state = state.copyWith(isMutating: false);
      return e.message;
    } catch (_) {
      state = state.copyWith(isMutating: false);
      return 'Failed to delete preset.';
    }
  }

  Future<(bool ok, String message)> claimSlot(String token) async {
    state = state.copyWith(isMutating: true);
    try {
      final msg =
          await ref.read(playerSquadRepositoryProvider).claimSlot(token);
      state = state.copyWith(isMutating: false);
      await fetch(refresh: true);
      ref.read(playerDashboardControllerProvider.notifier).fetch(refresh: true);
      return (true, msg);
    } on ApiException catch (e) {
      state = state.copyWith(isMutating: false);
      return (false, e.message);
    } catch (_) {
      state = state.copyWith(isMutating: false);
      return (false, 'Failed to claim roster slot.');
    }
  }

  Future<(String? token, String? error)> generateClaimToken({
    required int teamId,
    required int playerId,
  }) async {
    state = state.copyWith(isMutating: true);
    try {
      final token = await ref
          .read(playerSquadRepositoryProvider)
          .generateClaimToken(teamId: teamId, playerId: playerId);
      state = state.copyWith(isMutating: false);
      await fetch(refresh: true);
      return (token, null);
    } on ApiException catch (e) {
      state = state.copyWith(isMutating: false);
      return (null, e.message);
    } catch (_) {
      state = state.copyWith(isMutating: false);
      return (null, 'Failed to generate claim code.');
    }
  }

  Future<List<SearchedPlayerEntity>> searchPlayers(String query) async {
    if (query.trim().length < 2) return const [];
    try {
      return await ref.read(playerSquadRepositoryProvider).searchPlayers(query);
    } catch (_) {
      return const [];
    }
  }

  Future<String?> upsertGameProfile(Map<String, dynamic> payload) async {
    state = state.copyWith(isMutating: true);
    try {
      await ref
          .read(playerSquadRepositoryProvider)
          .upsertGameProfile(payload);
      state = state.copyWith(isMutating: false);
      await fetch(refresh: true);
      ref.read(playerDashboardControllerProvider.notifier).fetch(refresh: true);
      return null;
    } on ApiException catch (e) {
      state = state.copyWith(isMutating: false);
      return e.fieldErrors.isNotEmpty ? e.fieldErrors.values.first : e.message;
    } catch (_) {
      state = state.copyWith(isMutating: false);
      return 'Failed to save Game UID.';
    }
  }

  Future<String?> deleteGameProfile(int profileId) async {
    state = state.copyWith(isMutating: true);
    try {
      await ref
          .read(playerSquadRepositoryProvider)
          .deleteGameProfile(profileId);
      state = state.copyWith(isMutating: false);
      await fetch(refresh: true);
      ref.read(playerDashboardControllerProvider.notifier).fetch(refresh: true);
      return null;
    } on ApiException catch (e) {
      state = state.copyWith(isMutating: false);
      return e.message;
    } catch (_) {
      state = state.copyWith(isMutating: false);
      return 'Failed to delete Game UID.';
    }
  }
}

final playerSquadControllerProvider =
    NotifierProvider<PlayerSquadController, PlayerSquadState>(
  PlayerSquadController.new,
  dependencies: [],
);
