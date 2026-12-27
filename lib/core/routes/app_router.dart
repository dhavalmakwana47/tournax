import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/splash/presentation/pages/splash_page.dart';
import '../../features/authentication/presentation/pages/login_page.dart';
import '../../features/authentication/presentation/pages/register_page.dart';
import '../../features/authentication/presentation/pages/otp_verification_page.dart';
import '../../features/authentication/presentation/pages/forgot_password_page.dart';
import '../../features/authentication/presentation/pages/forgot_password_otp_page.dart';
import '../../features/authentication/presentation/pages/reset_password_page.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/profile/domain/entities/profile_entity.dart';
import '../../features/profile/presentation/pages/edit_profile_page.dart';
import '../../features/profile/presentation/pages/settings_page.dart';
import '../../features/tournament/domain/entities/tournament_entity.dart';
import '../../features/tournament/domain/entities/match_entity.dart';
import '../../features/tournament/presentation/pages/tournament_list_page.dart';
import '../../features/tournament/presentation/pages/create_tournament_page.dart';
import '../../features/tournament/presentation/pages/team_list_page.dart';
import '../../features/tournament/presentation/pages/add_team_page.dart';
import '../../features/tournament/presentation/pages/add_player_page.dart';
import '../../features/tournament/presentation/pages/player_list_page.dart';
import '../../features/tournament/presentation/pages/edit_team_page.dart';
import '../../features/tournament/presentation/pages/edit_player_page.dart';
import '../../features/tournament/presentation/pages/stage_list_page.dart';
import '../../features/tournament/presentation/pages/create_stage_page.dart';
import '../../features/tournament/presentation/pages/edit_stage_page.dart';
import '../../features/tournament/presentation/pages/edit_tournament_page.dart';
import '../../features/tournament/presentation/pages/group_list_page.dart';
import '../../features/tournament/presentation/pages/create_group_page.dart';
import '../../features/tournament/presentation/pages/edit_group_page.dart';
import '../../features/tournament/presentation/pages/round_list_page.dart';
import '../../features/tournament/presentation/pages/edit_round_page.dart';
import '../../features/tournament/presentation/pages/point_system_page.dart';
import '../../features/tournament/presentation/pages/match_list_page.dart';
import '../../features/tournament/presentation/pages/leaderboard_page.dart';
import '../../features/tournament/presentation/pages/group_team_list_page.dart';
import '../../features/tournament/presentation/pages/match_team_list_page.dart';
import '../../features/template_renderer/presentation/pages/slot_list_generator_page.dart';
import '../../features/template_renderer/presentation/pages/leaderboard_generator_page.dart';
import '../../features/tournament/presentation/pages/player/player_tournament_detail_page.dart';
import '../../features/player_requests/presentation/pages/tournament_apply_page.dart';
import '../../features/player_requests/presentation/pages/player_requests_page.dart';
import '../../features/player_squads/presentation/pages/player_squads_page.dart';
import '../../features/player_matches/presentation/pages/player_matches_page.dart';
import '../../features/player_matches/presentation/pages/player_match_detail_page.dart';
import '../../features/player_stats/presentation/pages/player_stats_page.dart';
import '../../features/player_stats/presentation/pages/public_player_profile_page.dart';
import '../../features/player_calendar/presentation/pages/player_calendar_page.dart';
import '../../features/player_scrims/presentation/pages/player_scrims_page.dart';
import '../../features/profile/presentation/pages/change_password_page.dart';
import '../../features/profile/presentation/pages/help_support_page.dart';
import '../../features/profile/presentation/pages/about_tournax_page.dart';
import '../../features/organizer_scrims/presentation/pages/organizer_scrims_page.dart';
import '../../features/organizer_scrims/presentation/pages/organizer_scrim_detail_page.dart';
import '../../features/organizer_dashboard/presentation/pages/organizer_organization_page.dart';
import '../../features/organizer_dashboard/presentation/pages/organizer_subscription_page.dart';
import 'route_args.dart';

abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String login = '/login';
  static const String register = '/register';
  static const String otpVerification = '/otp-verification';
  static const String forgotPassword = '/forgot-password';
  static const String forgotPasswordOtp = '/forgot-password-otp';
  static const String resetPassword = '/reset-password';
  static const String home = '/home';
  static const String settings = '/settings';
  static const String editProfile = '/edit-profile';
  static const String tournaments = '/tournaments';
  static const String createTournament = '/tournaments/create';
  static const String teamList = '/tournaments/teams';
  static const String addTeam = '/tournaments/teams/add';
  static const String playerList = '/tournaments/teams/players';
  static const String addPlayer = '/tournaments/teams/players/add';
  static const String editTeam = '/tournaments/teams/edit';
  static const String editPlayer = '/tournaments/teams/players/edit';
  static const String stageList = '/tournaments/stages';
  static const String createStage = '/tournaments/stages/create';
  static const String editStage = '/tournaments/stages/edit';
  static const String roundList = '/tournaments/rounds';
  static const String editRound = '/tournaments/rounds/edit';
  static const String groupList = '/tournaments/groups';
  static const String createGroup = '/tournaments/groups/create';
  static const String editGroup = '/tournaments/groups/edit';
  static const String editTournament = '/tournaments/edit';
  static const String pointSystem = '/tournaments/groups/point-system';
  static const String matchList = '/tournaments/groups/matches';
  static const String leaderboard = '/tournaments/leaderboard';
  static const String groupTeamList = '/tournaments/groups/teams';
  static const String matchTeamList = '/tournaments/groups/matches/teams';
  static const String slotListGenerator = '/tournaments/groups/matches/slot-list-generator';
  static const String leaderboardGenerator = '/tournaments/leaderboard-generator';
  static const String playerTournamentDetail = '/player/tournaments/detail';
  static const String playerTournamentApply = '/player/tournaments/apply';
  static const String playerRequests = '/player/requests';
  static const String playerSquads = '/player/squads';
  static const String playerMatches = '/player/matches';
  static const String playerMatchDetail = '/player/matches/detail';
  static const String playerCalendar = '/player/calendar';
  static const String playerStats = '/player/stats';
  static const String publicPlayerProfile = '/players/profile';
  static const String playerScrims = '/player/scrims';
  static const String changePassword = '/change-password';
  static const String helpSupport = '/help-support';
  static const String aboutTournax = '/about-tournax';
  static const String organizerScrims = '/organizer/scrims';
  static const String organizerScrimDetail = '/organizer/scrims/detail';
  static const String organizerOrganization = '/organizer/organization';
  static const String organizerSubscription = '/organizer/subscription';
}

class AuthNotifier extends ChangeNotifier {
  AuthNotifier(String? initialToken) : _token = initialToken;

  String? _token;
  bool get isAuthenticated => _token != null && _token!.isNotEmpty;

  void setToken(String? token) {
    _token = token;
    notifyListeners();
  }
}

late final AuthNotifier authNotifier;

final _publicRoutes = {
  AppRoutes.splash,
  AppRoutes.login,
  AppRoutes.register,
  AppRoutes.otpVerification,
  AppRoutes.forgotPassword,
  AppRoutes.forgotPasswordOtp,
  AppRoutes.resetPassword,
};

GoRouter buildRouter(Ref ref, String? initialToken) {
  authNotifier = AuthNotifier(initialToken);

  return GoRouter(
    initialLocation: authNotifier.isAuthenticated ? AppRoutes.home : AppRoutes.login,
    refreshListenable: authNotifier,
    redirect: (context, state) {
      final isPublic = _publicRoutes.contains(state.matchedLocation);
      if (authNotifier.isAuthenticated && isPublic) return AppRoutes.home;
      if (!authNotifier.isAuthenticated && !isPublic) return AppRoutes.login;
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        name: AppRoutes.splash,
        builder: (context, state) => SplashPage(
          onComplete: () {
            if (authNotifier.isAuthenticated) {
              context.go(AppRoutes.home);
            } else {
              context.go(AppRoutes.login);
            }
          },
        ),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: AppRoutes.login,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: AppRoutes.register,
        name: AppRoutes.register,
        builder: (context, state) => const RegisterPage(),
      ),
      GoRoute(
        path: AppRoutes.otpVerification,
        name: AppRoutes.otpVerification,
        builder: (context, state) => OtpVerificationPage(
          email: state.extra as String,
        ),
      ),
      GoRoute(
        path: AppRoutes.home,
        name: AppRoutes.home,
        builder: (context, state) => const HomePage(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        name: AppRoutes.forgotPassword,
        builder: (context, state) => const ForgotPasswordPage(),
      ),
      GoRoute(
        path: AppRoutes.forgotPasswordOtp,
        name: AppRoutes.forgotPasswordOtp,
        builder: (context, state) => const ForgotPasswordOtpPage(),
      ),
      GoRoute(
        path: AppRoutes.resetPassword,
        name: AppRoutes.resetPassword,
        builder: (context, state) => const ResetPasswordPage(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        name: AppRoutes.settings,
        builder: (context, state) => const SettingsPage(),
      ),
      GoRoute(
        path: AppRoutes.editProfile,
        name: AppRoutes.editProfile,
        builder: (context, state) => EditProfilePage(
          profile: state.extra as ProfileEntity,
        ),
      ),
      GoRoute(
        path: AppRoutes.tournaments,
        name: AppRoutes.tournaments,
        builder: (context, state) => const TournamentListPage(),
      ),
      GoRoute(
        path: AppRoutes.createTournament,
        name: AppRoutes.createTournament,
        builder: (context, state) => const CreateTournamentPage(),
      ),
      GoRoute(
        path: AppRoutes.teamList,
        name: AppRoutes.teamList,
        builder: (context, state) => TeamListPage(
          tournament: state.extra as TournamentEntity,
        ),
      ),
      GoRoute(
        path: AppRoutes.addTeam,
        name: AppRoutes.addTeam,
        builder: (context, state) => AddTeamPage(
          tournament: state.extra as TournamentEntity,
        ),
      ),
      GoRoute(
        path: AppRoutes.playerList,
        name: AppRoutes.playerList,
        builder: (context, state) {
          final args = state.extra as PlayerListArgs;
          return PlayerListPage(
            tournament: args.tournament,
            team: args.team,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.addPlayer,
        name: AppRoutes.addPlayer,
        builder: (context, state) {
          final args = state.extra as AddPlayerArgs;
          return AddPlayerPage(
            tournament: args.tournament,
            team: args.team,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.editTeam,
        name: AppRoutes.editTeam,
        builder: (context, state) {
          final args = state.extra as EditTeamArgs;
          return EditTeamPage(
            tournament: args.tournament,
            team: args.team,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.editPlayer,
        name: AppRoutes.editPlayer,
        builder: (context, state) {
          final args = state.extra as EditPlayerArgs;
          return EditPlayerPage(
            tournament: args.tournament,
            team: args.team,
            player: args.player,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.stageList,
        name: AppRoutes.stageList,
        builder: (context, state) {
          final args = state.extra as StageArgs;
          return StageListPage(
            tournament: args.tournament,
            isOrganizer: args.isOrganizer,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.createStage,
        name: AppRoutes.createStage,
        builder: (context, state) => CreateStagePage(
          tournament: (state.extra as StageArgs).tournament,
        ),
      ),
      GoRoute(
        path: AppRoutes.editStage,
        name: AppRoutes.editStage,
        builder: (context, state) {
          final args = state.extra as EditStageArgs;
          return EditStagePage(
            tournament: args.tournament,
            stageId: args.stageId,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.roundList,
        name: AppRoutes.roundList,
        builder: (context, state) {
          final args = state.extra as RoundArgs;
          return RoundListPage(
            tournament: args.tournament,
            stageId: args.stageId,
            isOrganizer: args.isOrganizer,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.editRound,
        name: AppRoutes.editRound,
        builder: (context, state) {
          final args = state.extra as EditRoundArgs;
          return EditRoundPage(
            tournament: args.tournament,
            stageId: args.stageId,
            roundId: args.roundId,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.groupList,
        name: AppRoutes.groupList,
        builder: (context, state) {
          final args = state.extra as GroupArgs;
          return GroupListPage(
            tournament: args.tournament,
            roundId: args.roundId,
            isOrganizer: args.isOrganizer,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.createGroup,
        name: AppRoutes.createGroup,
        builder: (context, state) {
          final args = state.extra as GroupArgs;
          return CreateGroupPage(
            tournament: args.tournament,
            roundId: args.roundId,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.editGroup,
        name: AppRoutes.editGroup,
        builder: (context, state) {
          final args = state.extra as EditGroupArgs;
          return EditGroupPage(
            tournament: args.tournament,
            roundId: args.roundId,
            groupId: args.groupId,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.pointSystem,
        name: AppRoutes.pointSystem,
        builder: (context, state) {
          final args = state.extra as PointSystemArgs;
          return PointSystemPage(
            tournament: args.tournament,
            groupId: args.groupId,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.matchList,
        name: AppRoutes.matchList,
        builder: (context, state) {
          final args = state.extra as MatchArgs;
          return MatchListPage(
            tournament: args.tournament,
            group: args.group,
            isOrganizer: args.isOrganizer,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.groupTeamList,
        name: AppRoutes.groupTeamList,
        builder: (context, state) {
          final args = state.extra as GroupTeamListArgs;
          return GroupTeamListPage(
            tournament: args.tournament,
            roundId: args.roundId,
            group: args.group,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.matchTeamList,
        name: AppRoutes.matchTeamList,
        builder: (context, state) {
          final args = state.extra as MatchTeamListArgs;
          return MatchTeamListPage(
            tournament: args.tournament,
            group: args.group,
            match: args.match,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.slotListGenerator,
        name: AppRoutes.slotListGenerator,
        builder: (context, state) {
          final args = state.extra as SlotListGeneratorArgs;
          return SlotListGeneratorPage(
            tournament: args.tournament,
            group: args.group,
            match: args.match,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.leaderboardGenerator,
        name: AppRoutes.leaderboardGenerator,
        builder: (context, state) {
          final args = state.extra as LeaderboardGeneratorArgs;
          return LeaderboardGeneratorPage(
            tournament: args.tournament,
            args: args.args,
            items: args.items,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.leaderboard,
        name: AppRoutes.leaderboard,
        builder: (context, state) => LeaderboardPage(
          args: state.extra as LeaderboardArgs,
        ),
      ),
      GoRoute(
        path: AppRoutes.editTournament,
        name: AppRoutes.editTournament,
        builder: (context, state) => EditTournamentPage(
          tournamentId: (state.extra as EditTournamentArgs).tournamentId,
        ),
      ),
      GoRoute(
        path: AppRoutes.playerTournamentDetail,
        name: AppRoutes.playerTournamentDetail,
        builder: (context, state) => PlayerTournamentDetailPage(
          tournament: state.extra as TournamentEntity,
        ),
      ),
      GoRoute(
        path: AppRoutes.playerTournamentApply,
        name: AppRoutes.playerTournamentApply,
        builder: (context, state) {
          final args = state.extra as TournamentApplyArgs;
          return TournamentApplyPage(
            tournamentId: args.tournamentId,
            tournamentName: args.tournamentName,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.playerRequests,
        name: AppRoutes.playerRequests,
        builder: (context, state) => Scaffold(
          appBar: AppBar(title: const Text('Tournament Registrations')),
          body: const PlayerRequestsPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.playerSquads,
        name: AppRoutes.playerSquads,
        builder: (context, state) => Scaffold(
          appBar: AppBar(title: const Text('My Squads')),
          body: const PlayerSquadsPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.playerMatches,
        name: AppRoutes.playerMatches,
        builder: (context, state) {
          final args = state.extra is PlayerMatchesArgs
              ? state.extra as PlayerMatchesArgs
              : null;
          return PlayerMatchesPage(
            tournamentId: args?.tournamentId,
            tournamentName: args?.tournamentName,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.playerMatchDetail,
        name: AppRoutes.playerMatchDetail,
        builder: (context, state) => PlayerMatchDetailPage(
          matchId: state.extra as int,
        ),
      ),
      GoRoute(
        path: AppRoutes.playerCalendar,
        name: AppRoutes.playerCalendar,
        builder: (context, state) => const PlayerCalendarPage(),
      ),
      GoRoute(
        path: AppRoutes.playerStats,
        name: AppRoutes.playerStats,
        builder: (context, state) => const PlayerStatsPage(),
      ),
      GoRoute(
        path: AppRoutes.publicPlayerProfile,
        name: AppRoutes.publicPlayerProfile,
        builder: (context, state) => PublicPlayerProfilePage(
          username: state.extra as String,
        ),
      ),
      GoRoute(
        path: AppRoutes.playerScrims,
        name: AppRoutes.playerScrims,
        builder: (context, state) => const PlayerScrimsPage(),
      ),
      GoRoute(
        path: AppRoutes.changePassword,
        name: AppRoutes.changePassword,
        builder: (context, state) => const ChangePasswordPage(),
      ),
      GoRoute(
        path: AppRoutes.helpSupport,
        name: AppRoutes.helpSupport,
        builder: (context, state) => const HelpSupportPage(),
      ),
      GoRoute(
        path: AppRoutes.aboutTournax,
        name: AppRoutes.aboutTournax,
        builder: (context, state) => const AboutTournaxPage(),
      ),
      GoRoute(
        path: AppRoutes.organizerScrims,
        name: AppRoutes.organizerScrims,
        builder: (context, state) => const OrganizerScrimsPage(),
      ),
      GoRoute(
        path: AppRoutes.organizerScrimDetail,
        name: AppRoutes.organizerScrimDetail,
        builder: (context, state) => OrganizerScrimDetailPage(
          seriesId: state.extra as int,
        ),
      ),
      GoRoute(
        path: AppRoutes.organizerOrganization,
        name: AppRoutes.organizerOrganization,
        builder: (context, state) => const OrganizerOrganizationPage(),
      ),
      GoRoute(
        path: AppRoutes.organizerSubscription,
        name: AppRoutes.organizerSubscription,
        builder: (context, state) => const OrganizerSubscriptionPage(),
      ),
    ],
  );
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final initialToken = ref.read(initialTokenProvider);
  return buildRouter(ref, initialToken);
});

final initialTokenProvider = Provider<String?>((ref) => null);
