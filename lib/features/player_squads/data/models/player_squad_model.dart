import '../../domain/entities/player_squad_entity.dart';

abstract final class PlayerSquadModel {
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

  static PlayerSquadsOverviewEntity parseOverview(Map<String, dynamic> data) {
    return PlayerSquadsOverviewEntity(
      teams: _asMapList(data['teams']).map(parseTeam).toList(),
      presets: _asMapList(data['presets']).map(parsePreset).toList(),
      games: _asMapList(data['games'])
          .map(
            (g) => SquadGameOptionEntity(
              id: _toInt(g['id']),
              name: _toStringOrNull(g['name']) ?? 'Game',
              slug: _toStringOrNull(g['slug']),
            ),
          )
          .toList(),
      playerRoles: _asMapList(data['player_roles'])
          .map(
            (r) => SquadRoleOptionEntity(
              value: _toStringOrNull(r['value']) ?? 'fragger',
              label: _toStringOrNull(r['label']) ?? 'Fragger',
            ),
          )
          .toList(),
      maxPresets: _toInt(data['max_presets'], 5),
      gameProfiles:
          _asMapList(data['game_profiles']).map(parseGameProfile).toList(),
    );
  }

  static SquadTeamEntity parseTeam(Map<String, dynamic> json) {
    final members = _asMapList(json['members'])
        .map(
          (m) => SquadTeamMemberEntity(
            id: _toInt(m['id']),
            userId: _toIntOrNull(m['user_id']),
            username: _toStringOrNull(m['username']),
            name: _toStringOrNull(m['name']) ?? 'Player',
            gameUid: _toStringOrNull(m['game_uid']),
            role: _toStringOrNull(m['role']),
            status: _toStringOrNull(m['status']),
            isLinked: _toBool(m['is_linked']),
            isCurrentUser: _toBool(m['is_current_user']),
            claimToken: _toStringOrNull(m['claim_token']),
          ),
        )
        .toList();

    return SquadTeamEntity(
      id: _toInt(json['id']),
      name: _toStringOrNull(json['name']) ?? 'Team',
      shortName: _toStringOrNull(json['short_name']),
      country: _toStringOrNull(json['country']),
      isOwner: _toBool(json['is_owner']),
      canManageInvites: _toBool(json['can_manage_invites']),
      myRole: _toStringOrNull(json['my_role']),
      memberCount: _toInt(json['member_count'], members.length),
      linkedMemberCount: _toInt(json['linked_member_count']),
      tournaments: _asMapList(json['tournaments'])
          .map(
            (t) => SquadTeamTournamentEntity(
              id: _toInt(t['id']),
              name: _toStringOrNull(t['name']) ?? 'Tournament',
              slug: _toStringOrNull(t['slug']),
              game: _toStringOrNull(t['game']),
              status: _toStringOrNull(t['status']),
              registrationStatus: _toStringOrNull(t['registration_status']),
            ),
          )
          .toList(),
      members: members,
    );
  }

  static SquadPresetEntity parsePreset(Map<String, dynamic> json) {
    final players = _asMapList(json['players'])
        .map(
          (p) => SquadPresetPlayerEntity(
            userId: _toIntOrNull(p['user_id']),
            username: _toStringOrNull(p['username']),
            name: _toStringOrNull(p['name']) ?? '',
            gameUid: _toStringOrNull(p['game_uid']) ?? '',
            role: _toStringOrNull(p['role']) ?? 'fragger',
            country: _toStringOrNull(p['country']),
          ),
        )
        .toList();

    return SquadPresetEntity(
      id: _toInt(json['id']),
      name: _toStringOrNull(json['name']) ?? 'Preset',
      shortName: _toStringOrNull(json['short_name']),
      country: _toStringOrNull(json['country']),
      captainName: _toStringOrNull(json['captain_name']),
      captainEmail: _toStringOrNull(json['captain_email']),
      captainPhone: _toStringOrNull(json['captain_phone']),
      gameId: _toIntOrNull(json['game_id']),
      gameName: _toStringOrNull(json['game_name']),
      isDefault: _toBool(json['is_default']),
      players: players,
      playersCount: _toInt(json['players_count'], players.length),
      updatedAt: _toStringOrNull(json['updated_at']),
    );
  }

  static SquadGameProfileEntity parseGameProfile(Map<String, dynamic> json) {
    return SquadGameProfileEntity(
      id: _toInt(json['id']),
      gameId: _toInt(json['game_id']),
      gameName: _toStringOrNull(json['game_name']) ?? 'Game',
      gameSlug: _toStringOrNull(json['game_slug']),
      inGameName: _toStringOrNull(json['in_game_name']) ?? '',
      gameUid: _toStringOrNull(json['game_uid']) ?? '',
      preferredRole: _toStringOrNull(json['preferred_role']) ?? 'igl',
      updatedAt: _toStringOrNull(json['updated_at']),
    );
  }

  static SearchedPlayerEntity parseSearchedPlayer(Map<String, dynamic> json) {
    final profilesRaw = json['game_profiles'];
    final gameProfiles = profilesRaw is List
        ? profilesRaw
            .whereType<Map>()
            .map((raw) {
              final p = Map<String, dynamic>.from(raw);
              return SearchedPlayerGameProfileEntity(
                gameId: _toInt(p['game_id']),
                gameName: _toStringOrNull(p['game_name']),
                inGameName: _toStringOrNull(p['in_game_name']),
                gameUid: _toStringOrNull(p['game_uid']),
                preferredRole: _toStringOrNull(p['preferred_role']),
              );
            })
            .toList()
        : const <SearchedPlayerGameProfileEntity>[];

    return SearchedPlayerEntity(
      id: _toInt(json['id']),
      name: _toStringOrNull(json['name']) ?? '',
      username: _toStringOrNull(json['username']) ?? '',
      email: _toStringOrNull(json['email']),
      avatar: _toStringOrNull(json['avatar']),
      gameProfiles: gameProfiles,
    );
  }
}
