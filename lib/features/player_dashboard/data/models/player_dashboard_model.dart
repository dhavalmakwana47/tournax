import '../../domain/entities/player_dashboard_entity.dart';

abstract final class PlayerDashboardModel {
  static int _toInt(dynamic val, [int fallback = 0]) {
    if (val == null) return fallback;
    if (val is int) return val;
    if (val is num) return val.toInt();
    if (val is String) return int.tryParse(val.trim()) ?? fallback;
    return fallback;
  }

  static int? _toIntOrNull(dynamic val) {
    if (val == null) return null;
    if (val is int) return val;
    if (val is num) return val.toInt();
    if (val is String) return int.tryParse(val.trim());
    return null;
  }

  static double? _toDoubleOrNull(dynamic val) {
    if (val == null) return null;
    if (val is double) return val;
    if (val is num) return val.toDouble();
    if (val is String) return double.tryParse(val.trim());
    return null;
  }

  static bool _toBool(dynamic val) {
    if (val is bool) return val;
    if (val is num) return val != 0;
    if (val is String) {
      final s = val.trim().toLowerCase();
      return s == 'true' || s == '1';
    }
    return false;
  }

  static String? _toStringOrNull(dynamic val) {
    if (val == null) return null;
    final s = val.toString().trim();
    return s.isEmpty ? null : s;
  }

  static Map<String, dynamic>? _asMap(dynamic val) =>
      val is Map<String, dynamic>
          ? val
          : (val is Map ? Map<String, dynamic>.from(val) : null);

  static List<Map<String, dynamic>> _asMapList(dynamic val) {
    if (val is! List) return const [];
    return val
        .map(_asMap)
        .whereType<Map<String, dynamic>>()
        .toList();
  }

  static PlayerDashboardEntity fromJson(Map<String, dynamic> data) {
    final kpisJson = _asMap(data['kpis']) ?? const <String, dynamic>{};
    final nextMatchJson = _asMap(data['next_match']);

    return PlayerDashboardEntity(
      kpis: DashboardKpisEntity(
        activeTournaments: _toInt(kpisJson['active_tournaments']),
        matchesPlayed: _toInt(kpisJson['matches_played']),
        totalKills: _toInt(kpisJson['total_kills']),
        totalDamage: _toInt(kpisJson['total_damage']),
        avgFinish: _toDoubleOrNull(kpisJson['avg_finish']),
        pendingApplications: _toInt(kpisJson['pending_applications']),
        approvedApplications: _toInt(kpisJson['approved_applications']),
      ),
      nextMatch: nextMatchJson != null ? _parseNextMatch(nextMatchJson) : null,
      joinedTournaments: _asMapList(data['joined_tournaments'])
          .map(_parseJoinedTournament)
          .toList(),
      squads: _asMapList(data['squads']).map(_parseSquad).toList(),
      recentApplications: _asMapList(data['recent_applications'])
          .map(_parseApplication)
          .toList(),
      gameProfiles: _asMapList(data['game_profiles'])
          .map(_parseGameProfile)
          .toList(),
    );
  }

  static DashboardNextMatchEntity _parseNextMatch(Map<String, dynamic> json) {
    final room = _asMap(json['room_access']) ?? const <String, dynamic>{};
    final tournament = _asMap(json['tournament']);

    return DashboardNextMatchEntity(
      id: _toIntOrNull(json['id']),
      name: _toStringOrNull(json['name']),
      matchNumber: _toIntOrNull(json['match_number']),
      map: _toStringOrNull(json['map']),
      status: _toStringOrNull(json['status']),
      scheduledAt: _toStringOrNull(json['scheduled_at']),
      scheduledLabel: _toStringOrNull(json['scheduled_label']),
      relativeTime: _toStringOrNull(json['relative_time']),
      lobbyGroup: _toStringOrNull(json['lobby_group']),
      roundName: _toStringOrNull(json['round_name']),
      stageName: _toStringOrNull(json['stage_name']),
      teamsCount: _toInt(json['teams_count']),
      teamId: _toIntOrNull(json['team_id']),
      teamName: _toStringOrNull(json['team_name']),
      teamShortName: _toStringOrNull(json['team_short_name']),
      assignedSlot: _toStringOrNull(json['assigned_slot']),
      assignedLane: _toStringOrNull(json['assigned_lane']),
      roomAccess: DashboardRoomAccessEntity(
        checkInRequired: _toBool(room['check_in_required']),
        entryStatus: _toStringOrNull(room['entry_status']),
        isCheckedIn: _toBool(room['is_checked_in']),
        canCheckIn: _toBool(room['can_check_in']),
        roomPublished: _toBool(room['room_published']),
        canViewRoom: _toBool(room['can_view_room']),
        roomId: _toStringOrNull(room['room_id']),
        roomPassword: _toStringOrNull(room['room_password']),
        roomPublishedAt: _toStringOrNull(room['room_published_at']),
      ),
      tournamentId: _toIntOrNull(tournament?['id']),
      tournamentName: _toStringOrNull(tournament?['name']),
      tournamentGame: _toStringOrNull(tournament?['game']),
      tournamentMode: _toStringOrNull(tournament?['mode']),
    );
  }

  static DashboardJoinedTournamentEntity _parseJoinedTournament(
    Map<String, dynamic> json,
  ) {
    final standing = _asMap(json['standing']);

    return DashboardJoinedTournamentEntity(
      id: _toIntOrNull(json['id']),
      name: _toStringOrNull(json['name']),
      slug: _toStringOrNull(json['slug']),
      game: _toStringOrNull(json['game']),
      mode: _toStringOrNull(json['mode']),
      status: _toStringOrNull(json['status']),
      statusLabel: _toStringOrNull(json['status_label']),
      teamId: _toIntOrNull(json['team_id']),
      teamName: _toStringOrNull(json['team_name']),
      teamShortName: _toStringOrNull(json['team_short_name']),
      entryStatus: _toStringOrNull(json['entry_status']),
      checkInEnabled: _toBool(json['check_in_enabled']),
      isCheckedIn: _toBool(json['is_checked_in']),
      canCheckIn: _toBool(json['can_check_in']),
      startDate: _toStringOrNull(json['start_date']),
      standing: standing != null
          ? DashboardStandingEntity(
              rank: _toInt(standing['rank']),
              points: _toInt(standing['points']),
              kills: _toInt(standing['kills']),
              wins: _toInt(standing['wins']),
              matches: _toInt(standing['matches']),
            )
          : null,
    );
  }

  static DashboardSquadEntity _parseSquad(Map<String, dynamic> json) {
    return DashboardSquadEntity(
      id: _toIntOrNull(json['id']),
      name: _toStringOrNull(json['name']),
      shortName: _toStringOrNull(json['short_name']),
      country: _toStringOrNull(json['country']),
      myRole: _toStringOrNull(json['my_role']),
      myIgn: _toStringOrNull(json['my_ign']),
      myGameUid: _toStringOrNull(json['my_game_uid']),
      members: _asMapList(json['members'])
          .map(
            (m) => DashboardSquadMemberEntity(
              id: _toIntOrNull(m['id']),
              name: _toStringOrNull(m['name']),
              gameUid: _toStringOrNull(m['game_uid']),
              role: _toStringOrNull(m['role']),
              status: _toStringOrNull(m['status']),
              isCurrentUser: _toBool(m['is_current_user']),
            ),
          )
          .toList(),
    );
  }

  static DashboardApplicationEntity _parseApplication(
    Map<String, dynamic> json,
  ) {
    final approvedTeam = _asMap(json['approved_team']);
    final tournament = _asMap(json['tournament']);

    return DashboardApplicationEntity(
      id: _toIntOrNull(json['id']),
      referenceCode: _toStringOrNull(json['reference_code']),
      teamName: _toStringOrNull(json['team_name']),
      shortName: _toStringOrNull(json['short_name']),
      country: _toStringOrNull(json['country']),
      captainName: _toStringOrNull(json['captain_name']),
      status: _toStringOrNull(json['status']),
      statusLabel: _toStringOrNull(json['status_label']),
      rejectionReason: _toStringOrNull(json['rejection_reason']),
      submittedAt: _toStringOrNull(json['submitted_at']),
      isRegistrationOpen: _toBool(json['is_registration_open']),
      playerCount: _toInt(json['player_count']),
      approvedTeamName: _toStringOrNull(approvedTeam?['name']),
      tournamentId: _toIntOrNull(tournament?['id']),
      tournamentName: _toStringOrNull(tournament?['name']),
      tournamentGame: _toStringOrNull(tournament?['game']),
      tournamentMode: _toStringOrNull(tournament?['mode']),
      tournamentStatus: _toStringOrNull(tournament?['status']),
    );
  }

  static DashboardGameProfileEntity _parseGameProfile(
    Map<String, dynamic> json,
  ) {
    return DashboardGameProfileEntity(
      id: _toIntOrNull(json['id']),
      gameId: _toIntOrNull(json['game_id']),
      gameName: _toStringOrNull(json['game_name']),
      gameSlug: _toStringOrNull(json['game_slug']),
      inGameName: _toStringOrNull(json['in_game_name']),
      gameUid: _toStringOrNull(json['game_uid']),
      preferredRole: _toStringOrNull(json['preferred_role']),
      updatedAt: _toStringOrNull(json['updated_at']),
    );
  }
}
