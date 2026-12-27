import '../../domain/entities/participation_request_entity.dart';

abstract final class ParticipationRequestModel {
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
    return val.map(_asMap).whereType<Map<String, dynamic>>().toList();
  }

  static ParticipationTrackerEntity parseTracker(Map<String, dynamic> data) {
    final counts = _asMap(data['counts']) ?? const <String, dynamic>{};
    final pagination = _asMap(data['pagination']) ?? const <String, dynamic>{};

    return ParticipationTrackerEntity(
      counts: ParticipationCountsEntity(
        all: _toInt(counts['all']),
        pending: _toInt(counts['pending']),
        approved: _toInt(counts['approved']),
        rejected: _toInt(counts['rejected']),
      ),
      requests: _asMapList(data['requests']).map(parseRequest).toList(),
      currentPage: _toInt(pagination['current_page'], 1),
      lastPage: _toInt(pagination['last_page'], 1),
      total: _toInt(pagination['total']),
    );
  }

  static ParticipationRequestEntity parseRequest(Map<String, dynamic> json) {
    final approvedTeam = _asMap(json['approved_team']);
    final tournament = _asMap(json['tournament']);
    final players = _asMapList(json['players'])
        .map(parsePlayer)
        .toList();

    return ParticipationRequestEntity(
      id: _toIntOrNull(json['id']),
      referenceCode: _toStringOrNull(json['reference_code']) ?? 'REQ',
      teamName: _toStringOrNull(json['team_name']) ?? 'Team',
      shortName: _toStringOrNull(json['short_name']),
      country: _toStringOrNull(json['country']),
      captainName: _toStringOrNull(json['captain_name']),
      captainEmail: _toStringOrNull(json['captain_email']),
      players: players,
      playerCount: _toInt(json['player_count'], players.length),
      status: _toStringOrNull(json['status']) ?? 'pending',
      statusLabel: _toStringOrNull(json['status_label']),
      rejectionReason: _toStringOrNull(json['rejection_reason']),
      reviewedAt: _toStringOrNull(json['reviewed_at']),
      submittedAt: _toStringOrNull(json['submitted_at']),
      isRegistrationOpen: _toBool(json['is_registration_open']),
      approvedTeamId: _toIntOrNull(approvedTeam?['id']),
      approvedTeamName: _toStringOrNull(approvedTeam?['name']),
      tournamentId: _toIntOrNull(tournament?['id']),
      tournamentName: _toStringOrNull(tournament?['name']),
      tournamentSlug: _toStringOrNull(tournament?['slug']),
      tournamentGame: _toStringOrNull(tournament?['game']),
      tournamentMode: _toStringOrNull(tournament?['mode']),
      tournamentStatus: _toStringOrNull(tournament?['status']),
    );
  }

  static ParticipationPlayerEntity parsePlayer(Map<String, dynamic> json) {
    final rawRole = _toStringOrNull(json['role'])?.toLowerCase();
    return ParticipationPlayerEntity(
      userId: _toIntOrNull(json['user_id']),
      username: _toStringOrNull(json['username']),
      name: _toStringOrNull(json['name']) ?? '',
      gameUid: _toStringOrNull(json['game_uid']),
      role: rawRole ?? 'fragger',
      country: _toStringOrNull(json['country']),
    );
  }

  static RegistrationFormEntity parseForm(Map<String, dynamic> data) {
    final tournament = _asMap(data['tournament']) ?? const <String, dynamic>{};
    final summary =
        _asMap(data['registration_summary']) ?? const <String, dynamic>{};
    final defaultProfile = _asMap(data['default_game_profile']);

    return RegistrationFormEntity(
      tournamentId: _toInt(tournament['id']),
      tournamentName: _toStringOrNull(tournament['name']) ?? 'Tournament',
      tournamentSlug: _toStringOrNull(tournament['slug']),
      whatsappNumber: _toStringOrNull(tournament['whatsapp_number']),
      gameId: _toIntOrNull(tournament['game_id']),
      game: _toStringOrNull(tournament['game']),
      mode: _toStringOrNull(tournament['mode']),
      status: _toStringOrNull(tournament['status']),
      maxTeams: _toInt(tournament['max_teams']),
      maxPlayersPerTeam: _toInt(tournament['max_players_per_team'], 4),
      summary: RegistrationSummaryEntity(
        state: _toStringOrNull(summary['state']) ?? 'closed',
        isOpen: _toBool(summary['is_open']),
        publicLabel: _toStringOrNull(summary['public_label']),
        formEnabled: _toBool(summary['form_enabled']),
        hasWindow: _toBool(summary['has_window']),
        registrationStart: _toStringOrNull(summary['registration_start']),
        registrationEnd: _toStringOrNull(summary['registration_end']),
        maxTeams: _toInt(summary['max_teams']),
        joinedTeamsCount: _toInt(summary['joined_teams_count']),
        remainingSlots: _toInt(summary['remaining_slots']),
        maxPlayersPerTeam: _toInt(summary['max_players_per_team'], 4),
        allowSubstitute: _toBool(summary['allow_substitute']),
      ),
      playerRoles: _asMapList(data['player_roles'])
          .map(
            (r) => PlayerRoleOptionEntity(
              value: _toStringOrNull(r['value']) ?? 'fragger',
              label: _toStringOrNull(r['label']) ?? 'Fragger',
            ),
          )
          .toList(),
      savedLineups: _asMapList(data['saved_lineups'])
          .map(
            (l) => SavedLineupOptionEntity(
              key: _toStringOrNull(l['key']) ?? '',
              label: _toStringOrNull(l['label']) ?? 'Saved Preset',
              teamName: _toStringOrNull(l['team_name']) ?? '',
              shortName: _toStringOrNull(l['short_name']),
              country: _toStringOrNull(l['country']),
              captainName: _toStringOrNull(l['captain_name']),
              captainEmail: _toStringOrNull(l['captain_email']),
              captainPhone: _toStringOrNull(l['captain_phone']),
              isDefault: _toBool(l['is_default']),
              players: _asMapList(l['players']).map(parsePlayer).toList(),
            ),
          )
          .toList(),
      defaultGameProfile: defaultProfile != null
          ? DefaultGameProfileEntity(
              inGameName: _toStringOrNull(defaultProfile['in_game_name']),
              gameUid: _toStringOrNull(defaultProfile['game_uid']),
              preferredRole: _toStringOrNull(defaultProfile['preferred_role']),
            )
          : null,
    );
  }

  static ParticipationLookupResultEntity parseLookup(
    Map<String, dynamic> data,
  ) {
    final reqJson = _asMap(data['request']);
    return ParticipationLookupResultEntity(
      found: _toBool(data['found']),
      query: _toStringOrNull(data['query']) ?? '',
      request: reqJson != null ? parseRequest(reqJson) : null,
    );
  }
}
