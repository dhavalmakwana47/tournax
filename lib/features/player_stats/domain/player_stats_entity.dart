import 'package:equatable/equatable.dart';

class PlayerTelemetryEntity extends Equatable {
  const PlayerTelemetryEntity({
    this.totalMatches = 0,
    this.totalKills = 0,
    this.totalDamage = 0,
    this.totalAssists = 0,
    this.totalHeadshots = 0,
    this.killsPerMatch = 0,
    this.chickenDinners = 0,
    this.avgPlacement,
    this.mvpCount = 0,
    this.bestTournamentFinish,
  });

  final int totalMatches;
  final int totalKills;
  final int totalDamage;
  final int totalAssists;
  final int totalHeadshots;
  final double killsPerMatch;
  final int chickenDinners;
  final double? avgPlacement;
  final int mvpCount;
  final int? bestTournamentFinish;

  @override
  List<Object?> get props => [
        totalMatches,
        totalKills,
        totalDamage,
        totalAssists,
        totalHeadshots,
        killsPerMatch,
        chickenDinners,
        avgPlacement,
        mvpCount,
        bestTournamentFinish,
      ];
}

class TournamentBreakdownItemEntity extends Equatable {
  const TournamentBreakdownItemEntity({
    this.tournamentId,
    required this.tournamentName,
    this.game,
    this.mode,
    this.status,
    this.teamName,
    this.teamShortName,
    this.rank = 0,
    this.matches = 0,
    this.wins = 0,
    this.kills = 0,
    this.placementPoints = 0,
    this.points = 0,
  });

  final int? tournamentId;
  final String tournamentName;
  final String? game;
  final String? mode;
  final String? status;
  final String? teamName;
  final String? teamShortName;
  final int rank;
  final int matches;
  final int wins;
  final int kills;
  final int placementPoints;
  final int points;

  @override
  List<Object?> get props => [
        tournamentId,
        tournamentName,
        game,
        mode,
        status,
        teamName,
        teamShortName,
        rank,
        matches,
        wins,
        kills,
        placementPoints,
        points,
      ];
}

class MatchHistoryItemEntity extends Equatable {
  const MatchHistoryItemEntity({
    this.id,
    this.matchId,
    this.matchName,
    this.map,
    this.playedAt,
    this.tournamentName,
    this.game,
    this.teamName,
    this.teamPlacement,
    this.kills = 0,
    this.assists = 0,
    this.damage = 0,
    this.headshots = 0,
    this.revives = 0,
  });

  final int? id;
  final int? matchId;
  final String? matchName;
  final String? map;
  final String? playedAt;
  final String? tournamentName;
  final String? game;
  final String? teamName;
  final int? teamPlacement;
  final int kills;
  final int assists;
  final int damage;
  final int headshots;
  final int revives;

  @override
  List<Object?> get props => [
        id,
        matchId,
        matchName,
        map,
        playedAt,
        tournamentName,
        game,
        teamName,
        teamPlacement,
        kills,
        assists,
        damage,
        headshots,
        revives,
      ];
}

class PlayerAwardEntity extends Equatable {
  const PlayerAwardEntity({
    this.id,
    this.type,
    this.label,
    this.value,
    this.tournamentName,
    this.teamName,
  });

  final int? id;
  final String? type;
  final String? label;
  final String? value;
  final String? tournamentName;
  final String? teamName;

  @override
  List<Object?> get props =>
      [id, type, label, value, tournamentName, teamName];
}

class PlayerStatsEntity extends Equatable {
  const PlayerStatsEntity({
    required this.telemetry,
    this.tournamentBreakdown = const [],
    this.recentMatches = const [],
    this.awards = const [],
  });

  final PlayerTelemetryEntity telemetry;
  final List<TournamentBreakdownItemEntity> tournamentBreakdown;
  final List<MatchHistoryItemEntity> recentMatches;
  final List<PlayerAwardEntity> awards;

  @override
  List<Object?> get props =>
      [telemetry, tournamentBreakdown, recentMatches, awards];
}

abstract final class PlayerStatsParser {
  static int _toInt(dynamic v, [int fallback = 0]) {
    if (v == null) return fallback;
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v.trim()) ?? fallback;
    return fallback;
  }

  static int? _toIntOrNull(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v.trim());
    return null;
  }

  static double _toDouble(dynamic v, [double fallback = 0]) {
    if (v == null) return fallback;
    if (v is double) return v;
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v.trim()) ?? fallback;
    return fallback;
  }

  static double? _toDoubleOrNull(dynamic v) {
    if (v == null) return null;
    if (v is double) return v;
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v.trim());
    return null;
  }

  static String? _str(dynamic v) {
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }

  static Map<String, dynamic>? _asMap(dynamic v) =>
      v is Map<String, dynamic> ? v : (v is Map ? Map<String, dynamic>.from(v) : null);

  static List<Map<String, dynamic>> _asList(dynamic v) =>
      v is List ? v.map(_asMap).whereType<Map<String, dynamic>>().toList() : const [];

  static PlayerStatsEntity parse(Map<String, dynamic> data) {
    final t = _asMap(data['telemetry']) ?? const {};
    return PlayerStatsEntity(
      telemetry: PlayerTelemetryEntity(
        totalMatches: _toInt(t['total_matches']),
        totalKills: _toInt(t['total_kills']),
        totalDamage: _toInt(t['total_damage']),
        totalAssists: _toInt(t['total_assists']),
        totalHeadshots: _toInt(t['total_headshots']),
        killsPerMatch: _toDouble(t['kills_per_match']),
        chickenDinners: _toInt(t['chicken_dinners']),
        avgPlacement: _toDoubleOrNull(t['avg_placement']),
        mvpCount: _toInt(t['mvp_count']),
        bestTournamentFinish: _toIntOrNull(t['best_tournament_finish']),
      ),
      tournamentBreakdown: _asList(data['tournament_breakdown'])
          .map(
            (r) => TournamentBreakdownItemEntity(
              tournamentId: _toIntOrNull(r['tournament_id']),
              tournamentName: _str(r['tournament_name']) ?? 'Tournament',
              game: _str(r['game']),
              mode: _str(r['mode']),
              status: _str(r['status']),
              teamName: _str(r['team_name']),
              teamShortName: _str(r['team_short_name']),
              rank: _toInt(r['rank']),
              matches: _toInt(r['matches']),
              wins: _toInt(r['wins']),
              kills: _toInt(r['kills']),
              placementPoints: _toInt(r['placement_points']),
              points: _toInt(r['points']),
            ),
          )
          .toList(),
      recentMatches: _asList(data['recent_matches'])
          .map(
            (r) => MatchHistoryItemEntity(
              id: _toIntOrNull(r['id']),
              matchId: _toIntOrNull(r['match_id']),
              matchName: _str(r['match_name']),
              map: _str(r['map']),
              playedAt: _str(r['played_at']),
              tournamentName: _str(r['tournament_name']),
              game: _str(r['game']),
              teamName: _str(r['team_name']),
              teamPlacement: _toIntOrNull(r['team_placement']),
              kills: _toInt(r['kills']),
              assists: _toInt(r['assists']),
              damage: _toInt(r['damage']),
              headshots: _toInt(r['headshots']),
              revives: _toInt(r['revives']),
            ),
          )
          .toList(),
      awards: _asList(data['awards'])
          .map(
            (r) => PlayerAwardEntity(
              id: _toIntOrNull(r['id']),
              type: _str(r['type']),
              label: _str(r['label']),
              value: _str(r['value']),
              tournamentName: _str(r['tournament_name']),
              teamName: _str(r['team_name']),
            ),
          )
          .toList(),
    );
  }
}
