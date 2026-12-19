import 'package:equatable/equatable.dart';

class OrganizerMatchStatsEntity extends Equatable {
  const OrganizerMatchStatsEntity({
    this.live = 0,
    this.scheduled = 0,
    this.completed = 0,
    this.total = 0,
  });

  final int live;
  final int scheduled;
  final int completed;
  final int total;

  @override
  List<Object?> get props => [live, scheduled, completed, total];
}

class OrganizerDashboardStatsEntity extends Equatable {
  const OrganizerDashboardStatsEntity({
    this.totalTournaments = 0,
    this.activeTournaments = 0,
    this.totalEnrolledTeams = 0,
    this.pendingRequestsCount = 0,
    this.openRegistrationsCount = 0,
    this.matchStats = const OrganizerMatchStatsEntity(),
  });

  final int totalTournaments;
  final int activeTournaments;
  final int totalEnrolledTeams;
  final int pendingRequestsCount;
  final int openRegistrationsCount;
  final OrganizerMatchStatsEntity matchStats;

  @override
  List<Object?> get props => [
        totalTournaments,
        activeTournaments,
        totalEnrolledTeams,
        pendingRequestsCount,
        openRegistrationsCount,
        matchStats,
      ];
}

class OrganizerOrgSummaryEntity extends Equatable {
  const OrganizerOrgSummaryEntity({
    this.configured = false,
    this.name,
    this.logoUrl,
    this.completionPercent = 0,
  });

  final bool configured;
  final String? name;
  final String? logoUrl;
  final int completionPercent;

  @override
  List<Object?> get props => [configured, name, logoUrl, completionPercent];
}

class OrganizerRequestPlayerEntity extends Equatable {
  const OrganizerRequestPlayerEntity({
    required this.name,
    this.gameUid,
    this.role,
  });

  final String name;
  final String? gameUid;
  final String? role;

  @override
  List<Object?> get props => [name, gameUid, role];
}

class OrganizerParticipationRequestEntity extends Equatable {
  const OrganizerParticipationRequestEntity({
    required this.id,
    required this.tournamentId,
    this.referenceCode,
    required this.teamName,
    this.shortName,
    this.country,
    this.captainName,
    this.captainEmail,
    this.captainPhone,
    this.players = const [],
    required this.status,
    this.rejectionReason,
    this.reviewedByName,
    this.createdAt,
    this.tournamentName,
  });

  final int id;
  final int tournamentId;
  final String? referenceCode;
  final String teamName;
  final String? shortName;
  final String? country;
  final String? captainName;
  final String? captainEmail;
  final String? captainPhone;
  final List<OrganizerRequestPlayerEntity> players;
  final String status;
  final String? rejectionReason;
  final String? reviewedByName;
  final String? createdAt;
  final String? tournamentName;

  @override
  List<Object?> get props => [
        id,
        tournamentId,
        referenceCode,
        teamName,
        shortName,
        country,
        captainName,
        captainEmail,
        captainPhone,
        players,
        status,
        rejectionReason,
        reviewedByName,
        createdAt,
        tournamentName,
      ];
}

class OrganizerRequestCountsEntity extends Equatable {
  const OrganizerRequestCountsEntity({
    this.all = 0,
    this.pending = 0,
    this.approved = 0,
    this.rejected = 0,
  });

  final int all;
  final int pending;
  final int approved;
  final int rejected;

  @override
  List<Object?> get props => [all, pending, approved, rejected];
}

class OrganizerTournamentOptionEntity extends Equatable {
  const OrganizerTournamentOptionEntity({
    required this.id,
    required this.name,
  });

  final int id;
  final String name;

  @override
  List<Object?> get props => [id, name];
}

class OrganizerDashboardEntity extends Equatable {
  const OrganizerDashboardEntity({
    required this.stats,
    this.pendingRequests = const [],
    this.organization = const OrganizerOrgSummaryEntity(),
  });

  final OrganizerDashboardStatsEntity stats;
  final List<OrganizerParticipationRequestEntity> pendingRequests;
  final OrganizerOrgSummaryEntity organization;

  @override
  List<Object?> get props => [stats, pendingRequests, organization];
}

class OrganizerRequestsPayloadEntity extends Equatable {
  const OrganizerRequestsPayloadEntity({
    this.counts = const OrganizerRequestCountsEntity(),
    this.tournaments = const [],
    this.requests = const [],
  });

  final OrganizerRequestCountsEntity counts;
  final List<OrganizerTournamentOptionEntity> tournaments;
  final List<OrganizerParticipationRequestEntity> requests;

  @override
  List<Object?> get props => [counts, tournaments, requests];
}

abstract final class OrganizerDashboardParser {
  static int _int(dynamic v, [int fallback = 0]) {
    if (v == null) return fallback;
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v.trim()) ?? fallback;
    return fallback;
  }

  static bool _bool(dynamic v) {
    if (v is bool) return v;
    if (v is num) return v != 0;
    if (v is String) return v.toLowerCase() == 'true' || v == '1';
    return false;
  }

  static String? _str(dynamic v) {
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }

  static Map<String, dynamic>? _map(dynamic v) =>
      v is Map<String, dynamic> ? v : (v is Map ? Map<String, dynamic>.from(v) : null);

  static List<Map<String, dynamic>> _list(dynamic v) =>
      v is List ? v.map(_map).whereType<Map<String, dynamic>>().toList() : const [];

  static OrganizerDashboardEntity parseDashboard(Map<String, dynamic> data) {
    final s = _map(data['stats']) ?? const {};
    final m = _map(s['match_stats']) ?? const {};
    final org = _map(data['organization_summary']) ?? const {};

    return OrganizerDashboardEntity(
      stats: OrganizerDashboardStatsEntity(
        totalTournaments: _int(s['total_tournaments']),
        activeTournaments: _int(s['active_tournaments']),
        totalEnrolledTeams: _int(s['total_enrolled_teams']),
        pendingRequestsCount: _int(s['pending_requests_count']),
        openRegistrationsCount: _int(s['open_registrations_count']),
        matchStats: OrganizerMatchStatsEntity(
          live: _int(m['live']),
          scheduled: _int(m['scheduled']),
          completed: _int(m['completed']),
          total: _int(m['total']),
        ),
      ),
      pendingRequests: _list(data['pending_requests']).map(parseRequest).toList(),
      organization: OrganizerOrgSummaryEntity(
        configured: _bool(org['configured']),
        name: _str(org['name']),
        logoUrl: _str(org['logo_url']),
        completionPercent: _int(org['completion_percent']),
      ),
    );
  }

  static OrganizerRequestsPayloadEntity parseRequestsPayload(
    Map<String, dynamic> data,
  ) {
    final c = _map(data['counts']) ?? const {};
    return OrganizerRequestsPayloadEntity(
      counts: OrganizerRequestCountsEntity(
        all: _int(c['all']),
        pending: _int(c['pending']),
        approved: _int(c['approved']),
        rejected: _int(c['rejected']),
      ),
      tournaments: _list(data['tournaments'])
          .map(
            (t) => OrganizerTournamentOptionEntity(
              id: _int(t['id']),
              name: _str(t['name']) ?? 'Tournament',
            ),
          )
          .toList(),
      requests: _list(data['requests']).map(parseRequest).toList(),
    );
  }

  static OrganizerParticipationRequestEntity parseRequest(
    Map<String, dynamic> j,
  ) {
    final t = _map(j['tournament']);
    return OrganizerParticipationRequestEntity(
      id: _int(j['id']),
      tournamentId: _int(j['tournament_id']),
      referenceCode: _str(j['reference_code']),
      teamName: _str(j['team_name']) ?? 'Team',
      shortName: _str(j['short_name']),
      country: _str(j['country']),
      captainName: _str(j['captain_name']),
      captainEmail: _str(j['captain_email']),
      captainPhone: _str(j['captain_phone']),
      players: _list(j['players'])
          .map(
            (p) => OrganizerRequestPlayerEntity(
              name: _str(p['name']) ?? 'Player',
              gameUid: _str(p['game_uid']),
              role: _str(p['role']),
            ),
          )
          .toList(),
      status: _str(j['status']) ?? 'pending',
      rejectionReason: _str(j['rejection_reason']),
      reviewedByName: _str(j['reviewed_by_name']),
      createdAt: _str(j['created_at']),
      tournamentName: _str(t?['name']),
    );
  }
}
