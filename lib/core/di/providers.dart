import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import '../api/api_client.dart';
import '../api/dio_client.dart';
import '../network/network_info.dart';
import '../storage/secure_storage_service.dart';
import '../../features/authentication/data/datasource/auth_remote_datasource.dart';
import '../../features/authentication/data/datasource/google_sign_in_service.dart';
import '../../features/authentication/data/repositories/auth_repository_impl.dart';
import '../../features/authentication/domain/repositories/auth_repository.dart';
import '../../features/authentication/domain/usecases/google_login_usecase.dart';
import '../../features/authentication/domain/usecases/login_usecase.dart';
import '../../features/authentication/domain/usecases/logout_usecase.dart';
import '../../features/authentication/domain/usecases/register_usecase.dart';
import '../../features/authentication/domain/usecases/verify_otp_usecase.dart';
import '../../features/authentication/domain/usecases/resend_otp_usecase.dart';
import '../../features/authentication/domain/usecases/forgot_password_usecase.dart';
import '../../features/authentication/domain/usecases/verify_forgot_password_otp_usecase.dart';
import '../../features/authentication/domain/usecases/reset_password_usecase.dart';
import '../../features/profile/data/datasource/profile_remote_datasource.dart';
import '../../features/profile/data/repositories/profile_repository_impl.dart';
import '../../features/profile/domain/repositories/profile_repository.dart';
import '../../features/profile/domain/usecases/get_profile_usecase.dart';
import '../../features/profile/domain/usecases/update_profile_usecase.dart';
import '../../features/profile/domain/usecases/send_delete_account_otp_usecase.dart';
import '../../features/profile/domain/usecases/confirm_delete_account_usecase.dart';
import '../../features/tournament/data/datasource/tournament_remote_datasource.dart';
import '../../features/tournament/data/datasource/team_remote_datasource.dart';
import '../../features/tournament/data/repositories/tournament_repository_impl.dart';
import '../../features/tournament/data/repositories/team_repository_impl.dart';
import '../../features/tournament/domain/repositories/tournament_repository.dart';
import '../../features/tournament/domain/repositories/team_repository.dart';
import '../../features/tournament/domain/usecases/get_tournaments_usecase.dart';
import '../../features/tournament/domain/usecases/create_tournament_usecase.dart';
import '../../features/tournament/domain/usecases/get_tournament_meta_usecase.dart';
import '../../features/tournament/domain/usecases/show_tournament_usecase.dart';
import '../../features/tournament/domain/usecases/update_tournament_usecase.dart';
import '../../features/tournament/domain/usecases/get_teams_usecase.dart';
import '../../features/tournament/domain/usecases/create_team_usecase.dart';
import '../../features/tournament/domain/usecases/get_team_usecase.dart';
import '../../features/tournament/domain/usecases/update_team_usecase.dart';
import '../../features/tournament/domain/usecases/add_player_usecase.dart';
import '../../features/tournament/domain/usecases/get_players_usecase.dart';
import '../../features/tournament/domain/usecases/get_player_usecase.dart';
import '../../features/tournament/domain/usecases/update_player_usecase.dart';
import '../../features/tournament/domain/usecases/delete_team_usecase.dart';
import '../../features/tournament/domain/usecases/delete_player_usecase.dart';
import '../../features/tournament/data/datasource/player_search_datasource.dart';
import '../../features/tournament/data/repositories/player_search_repository_impl.dart';
import '../../features/tournament/domain/repositories/player_search_repository.dart';
import '../../features/tournament/domain/usecases/search_player_usecase.dart';
import '../../features/tournament/data/datasource/stage_remote_datasource.dart';
import '../../features/tournament/data/repositories/stage_repository_impl.dart';
import '../../features/tournament/domain/repositories/stage_repository.dart';
import '../../features/tournament/domain/usecases/get_stages_usecase.dart';
import '../../features/tournament/domain/usecases/create_stage_usecase.dart';
import '../../features/tournament/domain/usecases/show_stage_usecase.dart';
import '../../features/tournament/domain/usecases/update_stage_usecase.dart';
import '../../features/tournament/domain/usecases/delete_stage_usecase.dart';
import '../../features/tournament/data/datasource/group_remote_datasource.dart';
import '../../features/tournament/data/repositories/group_repository_impl.dart';
import '../../features/tournament/domain/repositories/group_repository.dart';
import '../../features/tournament/domain/usecases/get_groups_usecase.dart';
import '../../features/tournament/domain/usecases/create_group_usecase.dart';
import '../../features/tournament/domain/usecases/show_group_usecase.dart';
import '../../features/tournament/domain/usecases/update_group_usecase.dart';
import '../../features/tournament/domain/usecases/delete_group_usecase.dart';
import '../../features/tournament/domain/usecases/add_group_team_usecase.dart';
import '../../features/tournament/domain/usecases/remove_group_team_usecase.dart';
import '../../features/tournament/data/datasource/round_remote_datasource.dart';
import '../../features/tournament/data/repositories/round_repository_impl.dart';
import '../../features/tournament/domain/repositories/round_repository.dart';
import '../../features/tournament/domain/usecases/get_rounds_usecase.dart';
import '../../features/tournament/domain/usecases/create_round_usecase.dart';
import '../../features/tournament/domain/usecases/show_round_usecase.dart';
import '../../features/tournament/domain/usecases/update_round_usecase.dart';
import '../../features/tournament/domain/usecases/delete_round_usecase.dart';
import '../../features/tournament/data/datasource/point_system_remote_datasource.dart';
import '../../features/tournament/data/repositories/point_system_repository_impl.dart';
import '../../features/tournament/domain/repositories/point_system_repository.dart';
import '../../features/tournament/domain/usecases/get_point_systems_usecase.dart';
import '../../features/tournament/domain/usecases/create_point_system_usecase.dart';
import '../../features/tournament/domain/usecases/update_point_system_usecase.dart';
import '../../features/tournament/domain/usecases/delete_point_system_usecase.dart';
import '../../features/tournament/data/datasource/match_remote_datasource.dart';
import '../../features/tournament/data/repositories/match_repository_impl.dart';
import '../../features/tournament/domain/repositories/match_repository.dart';
import '../../features/tournament/domain/usecases/get_matches_usecase.dart';
import '../../features/tournament/domain/usecases/create_match_usecase.dart';
import '../../features/tournament/domain/usecases/update_match_usecase.dart';
import '../../features/tournament/domain/usecases/delete_match_usecase.dart';
import '../../features/tournament/domain/usecases/add_match_team_usecase.dart';
import '../../features/tournament/domain/usecases/remove_match_team_usecase.dart';
import '../../features/tournament/domain/usecases/update_match_slots_usecase.dart';
import '../../features/tournament/domain/usecases/submit_match_results_usecase.dart';
import '../../features/tournament/domain/usecases/get_match_results_usecase.dart';
import '../../features/tournament/domain/usecases/delete_match_results_usecase.dart';
import '../../features/tournament/data/datasource/leaderboard_remote_datasource.dart';
import '../../features/tournament/data/repositories/leaderboard_repository_impl.dart';
import '../../features/tournament/domain/repositories/leaderboard_repository.dart';
import '../../features/tournament/domain/usecases/get_group_leaderboard_usecase.dart';
import '../../features/tournament/domain/usecases/get_round_leaderboard_usecase.dart';
import '../../features/tournament/domain/usecases/get_stage_leaderboard_usecase.dart';
import '../../features/tournament/domain/usecases/get_tournament_leaderboard_usecase.dart';
import '../../features/tournament/domain/usecases/get_match_leaderboard_usecase.dart';
import '../../features/tournament/data/datasource/player_tournament_remote_datasource.dart';
import '../../features/tournament/data/repositories/player_tournament_repository_impl.dart';
import '../../features/tournament/domain/repositories/player_tournament_repository.dart';
import '../../features/tournament/domain/usecases/get_player_tournaments_usecase.dart';
import '../../features/tournament/domain/usecases/get_participated_tournaments_usecase.dart';
import '../../features/tournament/domain/usecases/join_tournament_usecase.dart';
import '../../features/tournament/domain/usecases/leave_tournament_usecase.dart';
import '../../features/player_dashboard/data/datasource/player_dashboard_remote_datasource.dart';
import '../../features/player_dashboard/data/repositories/player_dashboard_repository_impl.dart';
import '../../features/player_dashboard/domain/repositories/player_dashboard_repository.dart';
import '../../features/player_dashboard/domain/usecases/get_player_dashboard_usecase.dart';
import '../../features/player_requests/data/datasource/participation_request_remote_datasource.dart';
import '../../features/player_requests/data/repositories/participation_request_repository_impl.dart';
import '../../features/player_requests/domain/repositories/participation_request_repository.dart';
import '../../features/player_requests/domain/usecases/participation_request_usecases.dart';
import '../../features/player_squads/data/datasource/player_squad_remote_datasource.dart';
import '../../features/player_squads/data/repositories/player_squad_repository_impl.dart';
import '../../features/player_squads/domain/repositories/player_squad_repository.dart';
import '../../features/player_matches/data/datasource/player_match_remote_datasource.dart';
import '../../features/player_matches/data/repositories/player_match_repository_impl.dart';
import '../../features/player_matches/domain/repositories/player_match_repository.dart';

// --- Infrastructure ---

final secureStorageProvider = Provider<SecureStorageService>(
  (ref) => SecureStorageService(
    const FlutterSecureStorage(
      aOptions: AndroidOptions(encryptedSharedPreferences: true),
    ),
  ),
);

final dioClientProvider = Provider<DioClient>(
  (ref) => DioClient(ref.read(secureStorageProvider)),
);

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(ref.read(dioClientProvider)),
);

final networkInfoProvider = Provider<NetworkInfo>(
  (ref) => NetworkInfoImpl(InternetConnection()),
);

/// Reads the current user's role straight from SecureStorage so
/// [HomePage] always gets the correct role immediately — even before
/// the profile API responds.
final userRoleProvider = FutureProvider<String?>((ref) async {
  final storage = ref.read(secureStorageProvider);
  final user = await storage.getUser();
  return user?['role'] as String?;
});

// --- Auth ---

final authRemoteDatasourceProvider = Provider<AuthRemoteDatasource>(
  (ref) => AuthRemoteDatasourceImpl(ref.read(apiClientProvider)),
);

final googleSignInServiceProvider = Provider<GoogleSignInService>(
  (ref) => GoogleSignInServiceImpl(),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepositoryImpl(
    remoteDatasource: ref.read(authRemoteDatasourceProvider),
    googleSignInService: ref.read(googleSignInServiceProvider),
    storageService: ref.read(secureStorageProvider),
    networkInfo: ref.read(networkInfoProvider),
  ),
);

final loginUseCaseProvider = Provider<LoginUseCase>(
  (ref) => LoginUseCase(ref.read(authRepositoryProvider)),
);

final googleLoginUseCaseProvider = Provider<GoogleLoginUseCase>(
  (ref) => GoogleLoginUseCase(ref.read(authRepositoryProvider)),
);

final logoutUseCaseProvider = Provider<LogoutUseCase>(
  (ref) => LogoutUseCase(ref.read(authRepositoryProvider)),
);

final registerUseCaseProvider = Provider<RegisterUseCase>(
  (ref) => RegisterUseCase(ref.read(authRepositoryProvider)),
);

final verifyOtpUseCaseProvider = Provider<VerifyOtpUseCase>(
  (ref) => VerifyOtpUseCase(ref.read(authRepositoryProvider)),
);

final resendOtpUseCaseProvider = Provider<ResendOtpUseCase>(
  (ref) => ResendOtpUseCase(ref.read(authRepositoryProvider)),
);

final forgotPasswordUseCaseProvider = Provider<ForgotPasswordUseCase>(
  (ref) => ForgotPasswordUseCase(ref.read(authRepositoryProvider)),
);

final verifyForgotPasswordOtpUseCaseProvider =
    Provider<VerifyForgotPasswordOtpUseCase>(
  (ref) => VerifyForgotPasswordOtpUseCase(ref.read(authRepositoryProvider)),
);

final resetPasswordUseCaseProvider = Provider<ResetPasswordUseCase>(
  (ref) => ResetPasswordUseCase(ref.read(authRepositoryProvider)),
);

// --- Profile ---

final profileRemoteDatasourceProvider = Provider<ProfileRemoteDatasource>(
  (ref) => ProfileRemoteDatasourceImpl(ref.read(apiClientProvider)),
);

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepositoryImpl(
    remoteDatasource: ref.read(profileRemoteDatasourceProvider),
    networkInfo: ref.read(networkInfoProvider),
  ),
);

final getProfileUseCaseProvider = Provider<GetProfileUseCase>(
  (ref) => GetProfileUseCase(ref.read(profileRepositoryProvider)),
);

final updateProfileUseCaseProvider = Provider<UpdateProfileUseCase>(
  (ref) => UpdateProfileUseCase(ref.read(profileRepositoryProvider)),
);

final sendDeleteAccountOtpUseCaseProvider =
    Provider<SendDeleteAccountOtpUseCase>(
  (ref) => SendDeleteAccountOtpUseCase(ref.read(profileRepositoryProvider)),
);

final confirmDeleteAccountUseCaseProvider =
    Provider<ConfirmDeleteAccountUseCase>(
  (ref) => ConfirmDeleteAccountUseCase(ref.read(profileRepositoryProvider)),
);

// --- Tournament ---

final tournamentRemoteDatasourceProvider =
    Provider<TournamentRemoteDatasource>(
  (ref) => TournamentRemoteDatasourceImpl(ref.read(apiClientProvider)),
);

final tournamentRepositoryProvider = Provider<TournamentRepository>(
  (ref) => TournamentRepositoryImpl(
    remoteDatasource: ref.read(tournamentRemoteDatasourceProvider),
    networkInfo: ref.read(networkInfoProvider),
  ),
);

final getTournamentsUseCaseProvider = Provider<GetTournamentsUseCase>(
  (ref) => GetTournamentsUseCase(ref.read(tournamentRepositoryProvider)),
);

final createTournamentUseCaseProvider = Provider<CreateTournamentUseCase>(
  (ref) => CreateTournamentUseCase(ref.read(tournamentRepositoryProvider)),
);

final getTournamentMetaUseCaseProvider = Provider<GetTournamentMetaUseCase>(
  (ref) => GetTournamentMetaUseCase(ref.read(tournamentRepositoryProvider)),
);

final showTournamentUseCaseProvider = Provider<ShowTournamentUseCase>(
  (ref) => ShowTournamentUseCase(ref.read(tournamentRepositoryProvider)),
);

final updateTournamentUseCaseProvider = Provider<UpdateTournamentUseCase>(
  (ref) => UpdateTournamentUseCase(ref.read(tournamentRepositoryProvider)),
);

// --- Team ---

final teamRemoteDatasourceProvider = Provider<TeamRemoteDatasource>(
  (ref) => TeamRemoteDatasourceImpl(ref.read(apiClientProvider)),
);

final teamRepositoryProvider = Provider<TeamRepository>(
  (ref) => TeamRepositoryImpl(
    remoteDatasource: ref.read(teamRemoteDatasourceProvider),
    networkInfo: ref.read(networkInfoProvider),
  ),
);

final getTeamsUseCaseProvider = Provider<GetTeamsUseCase>(
  (ref) => GetTeamsUseCase(ref.read(teamRepositoryProvider)),
);

final createTeamUseCaseProvider = Provider<CreateTeamUseCase>(
  (ref) => CreateTeamUseCase(ref.read(teamRepositoryProvider)),
);

final getTeamUseCaseProvider = Provider<GetTeamUseCase>(
  (ref) => GetTeamUseCase(ref.read(teamRepositoryProvider)),
);

final updateTeamUseCaseProvider = Provider<UpdateTeamUseCase>(
  (ref) => UpdateTeamUseCase(ref.read(teamRepositoryProvider)),
);

final addPlayerUseCaseProvider = Provider<AddPlayerUseCase>(
  (ref) => AddPlayerUseCase(ref.read(teamRepositoryProvider)),
);

final getPlayersUseCaseProvider = Provider<GetPlayersUseCase>(
  (ref) => GetPlayersUseCase(ref.read(teamRepositoryProvider)),
);

final getPlayerUseCaseProvider = Provider<GetPlayerUseCase>(
  (ref) => GetPlayerUseCase(ref.read(teamRepositoryProvider)),
);

final updatePlayerUseCaseProvider = Provider<UpdatePlayerUseCase>(
  (ref) => UpdatePlayerUseCase(ref.read(teamRepositoryProvider)),
);

final deleteTeamUseCaseProvider = Provider<DeleteTeamUseCase>(
  (ref) => DeleteTeamUseCase(ref.read(teamRepositoryProvider)),
);

final deletePlayerUseCaseProvider = Provider<DeletePlayerUseCase>(
  (ref) => DeletePlayerUseCase(ref.read(teamRepositoryProvider)),
);

// --- Player Search ---

final playerSearchDatasourceProvider = Provider<PlayerSearchDatasource>(
  (ref) => PlayerSearchDatasourceImpl(ref.read(apiClientProvider)),
);

final playerSearchRepositoryProvider = Provider<PlayerSearchRepository>(
  (ref) => PlayerSearchRepositoryImpl(
    datasource: ref.read(playerSearchDatasourceProvider),
    networkInfo: ref.read(networkInfoProvider),
  ),
);

final searchPlayerUseCaseProvider = Provider<SearchPlayerUseCase>(
  (ref) => SearchPlayerUseCase(ref.read(playerSearchRepositoryProvider)),
);

// --- Stage ---

final stageRemoteDatasourceProvider = Provider<StageRemoteDatasource>(
  (ref) => StageRemoteDatasourceImpl(ref.read(apiClientProvider)),
);

final stageRepositoryProvider = Provider<StageRepository>(
  (ref) => StageRepositoryImpl(
    remoteDatasource: ref.read(stageRemoteDatasourceProvider),
    networkInfo: ref.read(networkInfoProvider),
  ),
);

final getStagesUseCaseProvider = Provider<GetStagesUseCase>(
  (ref) => GetStagesUseCase(ref.read(stageRepositoryProvider)),
);

final createStageUseCaseProvider = Provider<CreateStageUseCase>(
  (ref) => CreateStageUseCase(ref.read(stageRepositoryProvider)),
);

final showStageUseCaseProvider = Provider<ShowStageUseCase>(
  (ref) => ShowStageUseCase(ref.read(stageRepositoryProvider)),
);

final updateStageUseCaseProvider = Provider<UpdateStageUseCase>(
  (ref) => UpdateStageUseCase(ref.read(stageRepositoryProvider)),
);

final deleteStageUseCaseProvider = Provider<DeleteStageUseCase>(
  (ref) => DeleteStageUseCase(ref.read(stageRepositoryProvider)),
);

// --- Group ---

final groupRemoteDatasourceProvider = Provider<GroupRemoteDatasource>(
  (ref) => GroupRemoteDatasourceImpl(ref.read(apiClientProvider)),
);

final groupRepositoryProvider = Provider<GroupRepository>(
  (ref) => GroupRepositoryImpl(
    remoteDatasource: ref.read(groupRemoteDatasourceProvider),
    networkInfo: ref.read(networkInfoProvider),
  ),
);

final getGroupsUseCaseProvider = Provider<GetGroupsUseCase>(
  (ref) => GetGroupsUseCase(ref.read(groupRepositoryProvider)),
);

final createGroupUseCaseProvider = Provider<CreateGroupUseCase>(
  (ref) => CreateGroupUseCase(ref.read(groupRepositoryProvider)),
);

final showGroupUseCaseProvider = Provider<ShowGroupUseCase>(
  (ref) => ShowGroupUseCase(ref.read(groupRepositoryProvider)),
);

final updateGroupUseCaseProvider = Provider<UpdateGroupUseCase>(
  (ref) => UpdateGroupUseCase(ref.read(groupRepositoryProvider)),
);

final deleteGroupUseCaseProvider = Provider<DeleteGroupUseCase>(
  (ref) => DeleteGroupUseCase(ref.read(groupRepositoryProvider)),
);

final addGroupTeamUseCaseProvider = Provider<AddGroupTeamUseCase>(
  (ref) => AddGroupTeamUseCase(ref.read(groupRepositoryProvider)),
);

final removeGroupTeamUseCaseProvider = Provider<RemoveGroupTeamUseCase>(
  (ref) => RemoveGroupTeamUseCase(ref.read(groupRepositoryProvider)),
);

// --- Round ---

final roundRemoteDatasourceProvider = Provider<RoundRemoteDatasource>(
  (ref) => RoundRemoteDatasourceImpl(ref.read(apiClientProvider)),
);

final roundRepositoryProvider = Provider<RoundRepository>(
  (ref) => RoundRepositoryImpl(
    remoteDatasource: ref.read(roundRemoteDatasourceProvider),
    networkInfo: ref.read(networkInfoProvider),
  ),
);

final getRoundsUseCaseProvider = Provider<GetRoundsUseCase>(
  (ref) => GetRoundsUseCase(ref.read(roundRepositoryProvider)),
);

final createRoundUseCaseProvider = Provider<CreateRoundUseCase>(
  (ref) => CreateRoundUseCase(ref.read(roundRepositoryProvider)),
);

final deleteRoundUseCaseProvider = Provider<DeleteRoundUseCase>(
  (ref) => DeleteRoundUseCase(ref.read(roundRepositoryProvider)),
);

final showRoundUseCaseProvider = Provider<ShowRoundUseCase>(
  (ref) => ShowRoundUseCase(ref.read(roundRepositoryProvider)),
);

final updateRoundUseCaseProvider = Provider<UpdateRoundUseCase>(
  (ref) => UpdateRoundUseCase(ref.read(roundRepositoryProvider)),
);

// --- Point System ---

final pointSystemRemoteDatasourceProvider = Provider<PointSystemRemoteDatasource>(
  (ref) => PointSystemRemoteDatasourceImpl(ref.read(apiClientProvider)),
);

final pointSystemRepositoryProvider = Provider<PointSystemRepository>(
  (ref) => PointSystemRepositoryImpl(
    remoteDatasource: ref.read(pointSystemRemoteDatasourceProvider),
    networkInfo: ref.read(networkInfoProvider),
  ),
);

final getPointSystemsUseCaseProvider = Provider<GetPointSystemsUseCase>(
  (ref) => GetPointSystemsUseCase(ref.read(pointSystemRepositoryProvider)),
);

final createPointSystemUseCaseProvider = Provider<CreatePointSystemUseCase>(
  (ref) => CreatePointSystemUseCase(ref.read(pointSystemRepositoryProvider)),
);

final updatePointSystemUseCaseProvider = Provider<UpdatePointSystemUseCase>(
  (ref) => UpdatePointSystemUseCase(ref.read(pointSystemRepositoryProvider)),
);

final deletePointSystemUseCaseProvider = Provider<DeletePointSystemUseCase>(
  (ref) => DeletePointSystemUseCase(ref.read(pointSystemRepositoryProvider)),
);

// --- Match ---

final matchRemoteDatasourceProvider = Provider<MatchRemoteDatasource>(
  (ref) => MatchRemoteDatasourceImpl(ref.read(apiClientProvider)),
);

final matchRepositoryProvider = Provider<MatchRepository>(
  (ref) => MatchRepositoryImpl(
    remoteDatasource: ref.read(matchRemoteDatasourceProvider),
    networkInfo: ref.read(networkInfoProvider),
  ),
);

final getMatchesUseCaseProvider = Provider<GetMatchesUseCase>(
  (ref) => GetMatchesUseCase(ref.read(matchRepositoryProvider)),
);

final createMatchUseCaseProvider = Provider<CreateMatchUseCase>(
  (ref) => CreateMatchUseCase(ref.read(matchRepositoryProvider)),
);

final updateMatchUseCaseProvider = Provider<UpdateMatchUseCase>(
  (ref) => UpdateMatchUseCase(ref.read(matchRepositoryProvider)),
);

final deleteMatchUseCaseProvider = Provider<DeleteMatchUseCase>(
  (ref) => DeleteMatchUseCase(ref.read(matchRepositoryProvider)),
);

final addMatchTeamUseCaseProvider = Provider<AddMatchTeamUseCase>(
  (ref) => AddMatchTeamUseCase(ref.read(matchRepositoryProvider)),
);

final removeMatchTeamUseCaseProvider = Provider<RemoveMatchTeamUseCase>(
  (ref) => RemoveMatchTeamUseCase(ref.read(matchRepositoryProvider)),
);

final updateMatchSlotsUseCaseProvider = Provider<UpdateMatchSlotsUseCase>(
  (ref) => UpdateMatchSlotsUseCase(ref.read(matchRepositoryProvider)),
);

final submitMatchResultsUseCaseProvider = Provider<SubmitMatchResultsUseCase>(
  (ref) => SubmitMatchResultsUseCase(ref.read(matchRepositoryProvider)),
);

final getMatchResultsUseCaseProvider = Provider<GetMatchResultsUseCase>(
  (ref) => GetMatchResultsUseCase(ref.read(matchRepositoryProvider)),
);

final deleteMatchResultsUseCaseProvider = Provider<DeleteMatchResultsUseCase>(
  (ref) => DeleteMatchResultsUseCase(ref.read(matchRepositoryProvider)),
);

// --- Leaderboard ---

final leaderboardRemoteDatasourceProvider = Provider<LeaderboardRemoteDatasource>(
  (ref) => LeaderboardRemoteDatasourceImpl(ref.read(apiClientProvider)),
);

final leaderboardRepositoryProvider = Provider<LeaderboardRepository>(
  (ref) => LeaderboardRepositoryImpl(
    remoteDatasource: ref.read(leaderboardRemoteDatasourceProvider),
    networkInfo: ref.read(networkInfoProvider),
  ),
);

final getGroupLeaderboardUseCaseProvider = Provider<GetGroupLeaderboardUseCase>(
  (ref) => GetGroupLeaderboardUseCase(ref.read(leaderboardRepositoryProvider)),
);

final getRoundLeaderboardUseCaseProvider = Provider<GetRoundLeaderboardUseCase>(
  (ref) => GetRoundLeaderboardUseCase(ref.read(leaderboardRepositoryProvider)),
);

final getStageLeaderboardUseCaseProvider = Provider<GetStageLeaderboardUseCase>(
  (ref) => GetStageLeaderboardUseCase(ref.read(leaderboardRepositoryProvider)),
);

final getTournamentLeaderboardUseCaseProvider = Provider<GetTournamentLeaderboardUseCase>(
  (ref) => GetTournamentLeaderboardUseCase(ref.read(leaderboardRepositoryProvider)),
);

final getMatchLeaderboardUseCaseProvider = Provider<GetMatchLeaderboardUseCase>(
  (ref) => GetMatchLeaderboardUseCase(ref.read(leaderboardRepositoryProvider)),
);

// --- Player Tournament ---

final playerTournamentRemoteDatasourceProvider =
    Provider<PlayerTournamentRemoteDatasource>(
  (ref) => PlayerTournamentRemoteDatasourceImpl(ref.read(apiClientProvider)),
);

final playerTournamentRepositoryProvider =
    Provider<PlayerTournamentRepository>(
  (ref) => PlayerTournamentRepositoryImpl(
    remoteDatasource: ref.read(playerTournamentRemoteDatasourceProvider),
    networkInfo: ref.read(networkInfoProvider),
  ),
);

final getPlayerTournamentsUseCaseProvider =
    Provider<GetPlayerTournamentsUseCase>(
  (ref) => GetPlayerTournamentsUseCase(ref.read(playerTournamentRepositoryProvider)),
);

final getParticipatedTournamentsUseCaseProvider =
    Provider<GetParticipatedTournamentsUseCase>(
  (ref) => GetParticipatedTournamentsUseCase(ref.read(playerTournamentRepositoryProvider)),
);

final joinTournamentUseCaseProvider = Provider<JoinTournamentUseCase>(
  (ref) => JoinTournamentUseCase(ref.read(playerTournamentRepositoryProvider)),
);

final leaveTournamentUseCaseProvider = Provider<LeaveTournamentUseCase>(
  (ref) => LeaveTournamentUseCase(ref.read(playerTournamentRepositoryProvider)),
);

// --- Player Dashboard ---

final playerDashboardRemoteDatasourceProvider =
    Provider<PlayerDashboardRemoteDatasource>(
  (ref) => PlayerDashboardRemoteDatasourceImpl(ref.read(apiClientProvider)),
);

final playerDashboardRepositoryProvider = Provider<PlayerDashboardRepository>(
  (ref) => PlayerDashboardRepositoryImpl(
    remoteDatasource: ref.read(playerDashboardRemoteDatasourceProvider),
    networkInfo: ref.read(networkInfoProvider),
  ),
);

final getPlayerDashboardUseCaseProvider = Provider<GetPlayerDashboardUseCase>(
  (ref) => GetPlayerDashboardUseCase(ref.read(playerDashboardRepositoryProvider)),
);

// --- Player Participation Requests ---

final participationRequestRemoteDatasourceProvider =
    Provider<ParticipationRequestRemoteDatasource>(
  (ref) =>
      ParticipationRequestRemoteDatasourceImpl(ref.read(apiClientProvider)),
);

final participationRequestRepositoryProvider =
    Provider<ParticipationRequestRepository>(
  (ref) => ParticipationRequestRepositoryImpl(
    remoteDatasource: ref.read(participationRequestRemoteDatasourceProvider),
    networkInfo: ref.read(networkInfoProvider),
  ),
);

final getParticipationRequestsUseCaseProvider =
    Provider<GetParticipationRequestsUseCase>(
  (ref) => GetParticipationRequestsUseCase(
    ref.read(participationRequestRepositoryProvider),
  ),
);

final getRegistrationFormUseCaseProvider = Provider<GetRegistrationFormUseCase>(
  (ref) => GetRegistrationFormUseCase(
    ref.read(participationRequestRepositoryProvider),
  ),
);

final submitParticipationRequestUseCaseProvider =
    Provider<SubmitParticipationRequestUseCase>(
  (ref) => SubmitParticipationRequestUseCase(
    ref.read(participationRequestRepositoryProvider),
  ),
);

final lookupParticipationRequestUseCaseProvider =
    Provider<LookupParticipationRequestUseCase>(
  (ref) => LookupParticipationRequestUseCase(
    ref.read(participationRequestRepositoryProvider),
  ),
);

// --- Player Squads & Game Profiles ---

final playerSquadRemoteDatasourceProvider =
    Provider<PlayerSquadRemoteDatasource>(
  (ref) => PlayerSquadRemoteDatasourceImpl(ref.read(apiClientProvider)),
);

final playerSquadRepositoryProvider = Provider<PlayerSquadRepository>(
  (ref) => PlayerSquadRepositoryImpl(
    remoteDatasource: ref.read(playerSquadRemoteDatasourceProvider),
    networkInfo: ref.read(networkInfoProvider),
  ),
);

// --- Player Match Center ---

final playerMatchRemoteDatasourceProvider =
    Provider<PlayerMatchRemoteDatasource>(
  (ref) => PlayerMatchRemoteDatasourceImpl(ref.read(apiClientProvider)),
);

final playerMatchRepositoryProvider = Provider<PlayerMatchRepository>(
  (ref) => PlayerMatchRepositoryImpl(
    remoteDatasource: ref.read(playerMatchRemoteDatasourceProvider),
    networkInfo: ref.read(networkInfoProvider),
  ),
);
