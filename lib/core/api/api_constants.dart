abstract final class ApiConstants {
    
//   static const String baseUrl = 'https://tournax.in/api/v1';
  static const String baseUrl = 'http://10.215.142.115:8000/api/v1';

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 15);
  static const Duration sendTimeout = Duration(seconds: 15);

  /// API Key configuration for backend middleware
  static const String apiKeyHeader = 'x-api-key';
  static const String apiKey = 'txx_9f4KqP7mN2vX8aL5RwY1JdEc6HsB3ZnU';

  /// Google OAuth Web Client ID used as `serverClientId` for `google_sign_in`.
  /// Pass via `--dart-define=GOOGLE_SERVER_CLIENT_ID=<your-web-client-id>` or set here.
  /// Must match `GOOGLE_CLIENT_ID` (or `GOOGLE_ANDROID_CLIENT_ID`) in Laravel `.env`.
  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: '325568293709-mr1fceamocdv9j6p9folccgghvaesnas.apps.googleusercontent.com',
  );

  // Public / Shared Auth & Profile Endpoints
  static const String logError = '/log-error';
  static const String supportContact = '/support/contact';
  static const String login = '/login';
  static const String googleAuth = '/auth/google';
  static const String webHandoff = '/auth/web-handoff';
  static const String logout = '/logout';
  static const String register = '/register';
  static const String verifyEmailOtp = '/verify-email-otp';
  static const String resendEmailOtp = '/resend-email-otp';
  static const String profile = '/profile';
  static const String updatePassword = '/profile/password';
  static const String sendDeleteAccountOtp = '/account/delete/send-otp';
  static const String confirmDeleteAccount = '/account/delete/confirm';

  static const String forgotPassword = '/forgot-password';
  static const String verifyForgotPasswordOtp = '/verify-forgot-password-otp';
  static const String resetPassword = '/reset-password';

  // Organizer Endpoints
  static const String organizerDashboard = '/organizer/dashboard';
  static const String organizerOrganization = '/organizer/organization';
  static const String organizerOrganizationUpdate =
      '/organizer/organization/update';
  static const String organizerSubscriptionPlans =
      '/organizer/subscription/plans';
  static const String organizerSubscriptionCurrent =
      '/organizer/subscription/current';
  static const String organizerSubscriptionInitiate =
      '/organizer/subscription/initiate';
  static const String organizerSubscriptionVerify =
      '/organizer/subscription/verify';
  static const String organizerSubscriptionCancel =
      '/organizer/subscription/cancel';
  static const String organizerParticipationRequests =
      '/organizer/participation-requests';
  static const String organizerParticipationRequestsApprove =
      '/organizer/participation-requests/approve';
  static const String organizerParticipationRequestsReject =
      '/organizer/participation-requests/reject';

  static const String organizerScrimsMeta = '/organizer/scrims/meta';
  static const String organizerScrims = '/organizer/scrims';
  static const String organizerScrimsStore = '/organizer/scrims/store';
  static const String organizerScrimsShow = '/organizer/scrims/show';
  static const String organizerScrimsUpdate = '/organizer/scrims/update';
  static const String organizerScrimsActivate = '/organizer/scrims/activate';
  static const String organizerScrimsPause = '/organizer/scrims/pause';
  static const String organizerScrimsClose = '/organizer/scrims/close';
  static const String organizerScrimsStandings = '/organizer/scrims/standings';
  static const String organizerScrimsPointSystemsStore =
      '/organizer/scrims/point-systems/store';
  static const String organizerScrimsPointSystemsUpdate =
      '/organizer/scrims/point-systems/update';
  static const String organizerScrimsGenerateSessions =
      '/organizer/scrims/generate-sessions';
  static const String organizerScrimsSessionsStore =
      '/organizer/scrims/sessions/store';
  static const String organizerScrimsSessionsCustom =
      '/organizer/scrims/sessions/custom';
  static const String organizerScrimsSessionsUpdate =
      '/organizer/scrims/sessions/update';
  static const String organizerScrimsSessionsDelete =
      '/organizer/scrims/sessions/delete';
  static const String organizerScrimsSessionsPointSystem =
      '/organizer/scrims/sessions/point-system';
  static const String organizerScrimsBookingsApprove =
      '/organizer/scrims/bookings/approve';
  static const String organizerScrimsBookingsApproveAll =
      '/organizer/scrims/bookings/approve-all';
  static const String organizerScrimsBookingsReject =
      '/organizer/scrims/bookings/reject';
  static const String organizerScrimsSessionsLock =
      '/organizer/scrims/sessions/lock';
  static const String organizerScrimsSessionsUnlock =
      '/organizer/scrims/sessions/unlock';
  static const String organizerScrimsSessionsMatchStore =
      '/organizer/scrims/sessions/matches/store';
  static const String organizerScrimsSessionsMatchGenerate =
      '/organizer/scrims/sessions/matches/generate';
  static const String organizerScrimsSessionsMatchDelete =
      '/organizer/scrims/sessions/matches/delete';
  static const String organizerScrimsSessionsMatchProofs =
      '/organizer/scrims/sessions/matches/proofs';
  static const String organizerScrimsSessionsMatchProofsReview =
      '/organizer/scrims/sessions/matches/proofs/review';
  static const String organizerScrimsSessionsMatchProofsOcrParse =
      '/organizer/scrims/sessions/matches/proofs/ocr-parse';
  static const String organizerScrimsSessionsUpdateSlots =
      '/organizer/scrims/sessions/update-slots';
  static const String organizerScrimsSessionsImportMatchTeams =
      '/organizer/scrims/sessions/import-match-teams';
  static const String organizerScrimsSessionsRegisterTeam =
      '/organizer/scrims/sessions/register-team';
  static const String organizerScrimsSessionsPublishRoom =
      '/organizer/scrims/sessions/publish-room';
  static const String organizerScrimsPlayersStore =
      '/organizer/scrims/players/store';
  static const String organizerScrimsPlayersUpdate =
      '/organizer/scrims/players/update';
  static const String organizerScrimsPlayersDelete =
      '/organizer/scrims/players/delete';
  static const String organizerScrimsPolls = '/organizer/scrims/polls';
  static const String organizerScrimsPollsStore =
      '/organizer/scrims/polls/store';
  static const String organizerScrimsPollsUpdate =
      '/organizer/scrims/polls/update';
  static const String organizerScrimsPollsStatus =
      '/organizer/scrims/polls/status';
  static const String organizerScrimsPollsDelete =
      '/organizer/scrims/polls/delete';
  static String organizerScrimsTeamImportTemplate(int seriesId) =>
      '/organizer/scrims/$seriesId/teams/import-template';
  static String organizerScrimsSessionTeamsExport(int sessionId) =>
      '/organizer/scrims/sessions/$sessionId/teams/export';
  static String organizerScrimsSessionTeamsImport(int sessionId) =>
      '/organizer/scrims/sessions/$sessionId/teams/import';

  static const String tournaments = '/organizer/tournaments';
  static const String tournamentsMeta = '/organizer/tournaments/meta';
  static const String tournamentsShow = '/organizer/tournaments/show';
  static const String tournamentsUpdate = '/organizer/tournaments/update';
  static const String tournamentsStatus = '/organizer/tournaments/status';
  static const String tournamentsRegistrationToggle =
      '/organizer/tournaments/registration-toggle';
  static const String tournamentsPolls = '/organizer/tournaments/polls';
  static const String tournamentsPollsStore =
      '/organizer/tournaments/polls/store';
  static const String tournamentsPollsUpdate =
      '/organizer/tournaments/polls/update';
  static const String tournamentsPollsStatus =
      '/organizer/tournaments/polls/status';
  static const String tournamentsPollsDelete =
      '/organizer/tournaments/polls/delete';

  static String tournamentTeams(int tournamentId) =>
      '/organizer/tournaments/$tournamentId/teams';

  static String tournamentTeam(int tournamentId, int teamId) =>
      '/organizer/tournaments/$tournamentId/teams/$teamId';

  static String tournamentTeamPlayers(int tournamentId, int teamId) =>
      '/organizer/tournaments/$tournamentId/teams/$teamId/players';

  static String tournamentTeamPlayer(
    int tournamentId,
    int teamId,
    int playerId,
  ) => '/organizer/tournaments/$tournamentId/teams/$teamId/players/$playerId';

  static const String playersSearch = '/organizer/players/search';

  static const String stages = '/organizer/stages';
  static const String stagesList = '/organizer/stages/list';
  static const String stagesShow = '/organizer/stages/show';
  static const String stagesUpdate = '/organizer/stages/update';
  static const String stagesDelete = '/organizer/stages/delete';

  static const String rounds = '/organizer/rounds';
  static const String roundsList = '/organizer/rounds/list';
  static const String roundsShow = '/organizer/rounds/show';
  static const String roundsUpdate = '/organizer/rounds/update';
  static const String roundsDelete = '/organizer/rounds/delete';

  static const String groups = '/organizer/groups';
  static const String groupsGenerate = '/organizer/groups/generate';
  static const String groupsAutoDistribute =
      '/organizer/groups/auto-distribute';
  static const String groupsResetSeeding = '/organizer/groups/reset-seeding';
  static const String groupsList = '/organizer/groups/list';
  static const String groupsShow = '/organizer/groups/show';
  static const String groupsUpdate = '/organizer/groups/update';
  static const String groupsDelete = '/organizer/groups/delete';
  static const String groupsAddTeam = '/organizer/groups/add-team';
  static const String groupsRemoveTeam = '/organizer/groups/remove-team';

  static const String matches = '/organizer/matches';
  static const String matchesGenerate = '/organizer/matches/generate';
  static const String matchesRoundRobin = '/organizer/matches/round-robin';
  static const String matchesRoom = '/organizer/matches/room';
  static const String matchesProofs = '/organizer/matches/proofs';
  static const String matchesProofsReview = '/organizer/matches/proofs/review';
  static const String matchesList = '/organizer/matches/list';
  static const String matchesShow = '/organizer/matches/show';
  static const String matchesUpdate = '/organizer/matches/update';
  static const String matchesDelete = '/organizer/matches/delete';
  static const String matchesAddTeam = '/organizer/matches/add-team';
  static const String matchesRemoveTeam = '/organizer/matches/remove-team';
  static const String matchesUpdateSlots = '/organizer/matches/update-slots';

  static const String leaderboardGroup = '/organizer/leaderboard/group';
  static const String leaderboardRound = '/organizer/leaderboard/round';
  static const String leaderboardStage = '/organizer/leaderboard/stage';
  static const String leaderboardTournament =
      '/organizer/leaderboard/tournament';
  static const String leaderboardMatch = '/organizer/leaderboard/match';

  static const String matchesResultsStore = '/organizer/matches/results';
  static const String matchesResultsShow = '/organizer/matches/results/show';
  static const String matchesResultsDelete =
      '/organizer/matches/results/delete';

  static const String pointSystems = '/organizer/point-systems';
  static const String pointSystemsList = '/organizer/point-systems/list';
  static const String pointSystemsShow = '/organizer/point-systems/show';
  static const String pointSystemsUpdate = '/organizer/point-systems/update';
  static const String pointSystemsDelete = '/organizer/point-systems/delete';

  static const String templates = '/templates';

  // Player Endpoints
  static const String playerDashboard = '/player/dashboard';
  static const String playerTournaments = '/player/tournaments';
  static const String playerTournamentsShow = '/player/tournaments/show';
  static const String playerTournamentsDetail = '/player/tournaments/detail';
  static const String playerTournamentsPollsVote =
      '/player/tournaments/polls/vote';
  static const String playerTournamentsJoin = '/player/tournaments/join';
  static const String playerTournamentsLeave = '/player/tournaments/leave';
  static const String playerTournamentsParticipated =
      '/player/tournaments/participated';

  static const String playerParticipationRequests =
      '/player/participation-requests';
  static const String playerParticipationRequestsForm =
      '/player/participation-requests/form';
  static const String playerParticipationRequestsSubmit =
      '/player/participation-requests/submit';
  static const String playerParticipationRequestsCancel =
      '/player/participation-requests/cancel';
  static const String playerParticipationRequestsLookup =
      '/player/participation-requests/lookup';

  static const String playerSquads = '/player/squads';
  static const String playerSquadsPresets = '/player/squads/presets';
  static const String playerSquadsPresetsUpdate =
      '/player/squads/presets/update';
  static const String playerSquadsPresetsDelete =
      '/player/squads/presets/delete';
  static const String playerSquadsClaim = '/player/squads/claim';
  static const String playerSquadsClaimToken = '/player/squads/claim-token';
  static const String playerPlayersSearch = '/player/players/search';
  static const String playerPublicProfile = '/player/players/profile';

  static const String playerGameProfiles = '/player/game-profiles';
  static const String playerGameProfilesDelete = '/player/game-profiles/delete';

  static const String playerMatches = '/player/matches';
  static const String playerMatchesShow = '/player/matches/show';
  static const String playerMatchesSubmissions = '/player/matches/submissions';
  static const String playerCalendar = '/player/calendar';
  static const String playerTournamentCheckIn = '/player/tournaments/check-in';

  static const String playerStats = '/player/stats';

  static const String playerScrims = '/player/scrims';
  static const String playerScrimsSeriesShow = '/player/scrims/series/show';
  static const String playerScrimsSeriesStandings =
      '/player/scrims/series/standings';
  static const String playerScrimsPollsVote = '/player/scrims/polls/vote';
  static const String playerScrimsSessions = '/player/scrims/sessions';
  static const String playerScrimsLobby = '/player/scrims/lobby';
  static const String playerScrimsBook = '/player/scrims/book';
  static const String playerScrimsBookings = '/player/scrims/bookings';
  static const String playerScrimsBookingsCancel =
      '/player/scrims/bookings/cancel';
  static const String playerScrimsLookup = '/player/scrims/lookup';
  static const String playerScrimsStandings = '/player/scrims/standings';
  static const String playerScrimsRoom = '/player/scrims/room';
}
