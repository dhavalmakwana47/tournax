import 'package:equatable/equatable.dart';

class OrgScrimGameEntity extends Equatable {
  const OrgScrimGameEntity({required this.id, required this.name});
  final int id;
  final String name;

  @override
  List<Object?> get props => [id, name];
}

class OrgScrimMetaEntity extends Equatable {
  const OrgScrimMetaEntity({
    this.games = const [],
    this.modes = const ['solo', 'duo', 'squad'],
    this.daysOfWeek = const ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'],
  });

  final List<OrgScrimGameEntity> games;
  final List<String> modes;
  final List<String> daysOfWeek;

  @override
  List<Object?> get props => [games, modes, daysOfWeek];
}

class OrgScrimSlotEntity extends Equatable {
  const OrgScrimSlotEntity({
    this.id,
    required this.label,
    required this.startTime,
    required this.endTime,
    this.capacity,
    this.isActive = true,
  });

  final int? id;
  final String label;
  final String startTime;
  final String endTime;
  final int? capacity;
  final bool isActive;

  @override
  List<Object?> get props =>
      [id, label, startTime, endTime, capacity, isActive];
}

class OrgScrimSeriesEntity extends Equatable {
  const OrgScrimSeriesEntity({
    required this.id,
    required this.name,
    this.slug,
    this.description,
    required this.mode,
    required this.status,
    this.startDate,
    this.endDate,
    this.daysOfWeek = const [],
    this.matchesPerSession = 3,
    this.maxTeamsPerSlot = 20,
    this.maxPlayersPerTeam = 4,
    this.autoConfirm = false,
    this.gameId,
    this.gameName,
    this.slots = const [],
  });

  final int id;
  final String name;
  final String? slug;
  final String? description;
  final String mode;
  final String status;
  final String? startDate;
  final String? endDate;
  final List<String> daysOfWeek;
  final int matchesPerSession;
  final int maxTeamsPerSlot;
  final int maxPlayersPerTeam;
  final bool autoConfirm;
  final int? gameId;
  final String? gameName;
  final List<OrgScrimSlotEntity> slots;

  @override
  List<Object?> get props => [
        id,
        name,
        slug,
        description,
        mode,
        status,
        startDate,
        endDate,
        daysOfWeek,
        matchesPerSession,
        maxTeamsPerSlot,
        maxPlayersPerTeam,
        autoConfirm,
        gameId,
        gameName,
        slots,
      ];
}

class OrgScrimBookingEntity extends Equatable {
  const OrgScrimBookingEntity({
    required this.id,
    this.referenceCode,
    required this.status,
    this.slot,
    this.rejectionReason,
    this.teamId,
    this.teamName,
    this.teamShortName,
  });

  final int id;
  final String? referenceCode;
  final String status;
  final int? slot;
  final String? rejectionReason;
  final int? teamId;
  final String? teamName;
  final String? teamShortName;

  @override
  List<Object?> get props => [
        id,
        referenceCode,
        status,
        slot,
        rejectionReason,
        teamId,
        teamName,
        teamShortName,
      ];
}

class OrgScrimMatchEntity extends Equatable {
  const OrgScrimMatchEntity({
    required this.id,
    this.matchNumber,
    this.name,
    this.status,
    this.roomPublished = false,
    this.roomId,
    this.roomPassword,
  });

  final int id;
  final int? matchNumber;
  final String? name;
  final String? status;
  final bool roomPublished;
  final String? roomId;
  final String? roomPassword;

  @override
  List<Object?> get props =>
      [id, matchNumber, name, status, roomPublished, roomId, roomPassword];
}

class OrgScrimStandingEntity extends Equatable {
  const OrgScrimStandingEntity({
    this.rank = 0,
    this.points = 0,
    this.kills = 0,
    this.wins = 0,
    this.teamName,
  });

  final int rank;
  final int points;
  final int kills;
  final int wins;
  final String? teamName;

  @override
  List<Object?> get props => [rank, points, kills, wins, teamName];
}

class OrgScrimSessionEntity extends Equatable {
  const OrgScrimSessionEntity({
    required this.id,
    this.sessionDate,
    required this.status,
    this.slotLabel,
    this.capacity = 0,
    this.pendingCount = 0,
    this.confirmedCount = 0,
    this.bookings = const [],
    this.matches = const [],
    this.standings = const [],
  });

  final int id;
  final String? sessionDate;
  final String status;
  final String? slotLabel;
  final int capacity;
  final int pendingCount;
  final int confirmedCount;
  final List<OrgScrimBookingEntity> bookings;
  final List<OrgScrimMatchEntity> matches;
  final List<OrgScrimStandingEntity> standings;

  @override
  List<Object?> get props => [
        id,
        sessionDate,
        status,
        slotLabel,
        capacity,
        pendingCount,
        confirmedCount,
        bookings,
        matches,
        standings,
      ];
}

abstract final class OrganizerScrimParser {
  static int _int(dynamic v, [int fallback = 0]) {
    if (v == null) return fallback;
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v.trim()) ?? fallback;
    return fallback;
  }

  static int? _intOrNull(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v.trim());
    return null;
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

  static OrgScrimMetaEntity parseMeta(Map<String, dynamic> data) =>
      OrgScrimMetaEntity(
        games: _list(data['games'])
            .map(
              (g) => OrgScrimGameEntity(
                id: _int(g['id']),
                name: _str(g['name']) ?? 'Game',
              ),
            )
            .toList(),
        modes: (data['modes'] is List)
            ? (data['modes'] as List).map((e) => e.toString()).toList()
            : const ['solo', 'duo', 'squad'],
        daysOfWeek: (data['days_of_week'] is List)
            ? (data['days_of_week'] as List).map((e) => e.toString()).toList()
            : const ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'],
      );

  static OrgScrimSeriesEntity parseSeries(Map<String, dynamic> s) {
    final g = _map(s['game']);
    return OrgScrimSeriesEntity(
      id: _int(s['id']),
      name: _str(s['name']) ?? 'Scrim Series',
      slug: _str(s['slug']),
      description: _str(s['description']),
      mode: _str(s['mode']) ?? 'squad',
      status: _str(s['status']) ?? 'draft',
      startDate: _str(s['start_date']),
      endDate: _str(s['end_date']),
      daysOfWeek: (s['days_of_week'] is List)
          ? (s['days_of_week'] as List).map((e) => e.toString()).toList()
          : const [],
      matchesPerSession: _int(s['matches_per_session'], 3),
      maxTeamsPerSlot: _int(s['max_teams_per_slot'], 20),
      maxPlayersPerTeam: _int(s['max_players_per_team'], 4),
      autoConfirm: _bool(s['auto_confirm_bookings']),
      gameId: _intOrNull(g?['id']),
      gameName: _str(g?['name']),
      slots: _list(s['slots'])
          .map(
            (sl) => OrgScrimSlotEntity(
              id: _intOrNull(sl['id']),
              label: _str(sl['label']) ?? 'Slot',
              startTime: _str(sl['start_time']) ?? '20:00',
              endTime: _str(sl['end_time']) ?? '22:00',
              capacity: _intOrNull(sl['capacity']),
              isActive: sl.containsKey('is_active') ? _bool(sl['is_active']) : true,
            ),
          )
          .toList(),
    );
  }

  static OrgScrimSessionEntity parseSession(Map<String, dynamic> s) {
    final slot = _map(s['slot']);
    return OrgScrimSessionEntity(
      id: _int(s['id']),
      sessionDate: _str(s['session_date']),
      status: _str(s['status']) ?? 'open',
      slotLabel: _str(slot?['label']),
      capacity: _int(slot?['capacity']),
      pendingCount: _int(s['pending_count']),
      confirmedCount: _int(s['confirmed_count']),
      bookings: _list(s['bookings'])
          .map(
            (b) => OrgScrimBookingEntity(
              id: _int(b['id']),
              referenceCode: _str(b['reference_code']),
              status: _str(b['status']) ?? 'pending',
              slot: _intOrNull(b['slot']),
              rejectionReason: _str(b['rejection_reason']),
              teamId: _intOrNull(_map(b['team'])?['id']),
              teamName: _str(_map(b['team'])?['name']),
              teamShortName: _str(_map(b['team'])?['short_name']),
            ),
          )
          .toList(),
      matches: _list(s['matches'])
          .map(
            (m) => OrgScrimMatchEntity(
              id: _int(m['id']),
              matchNumber: _intOrNull(m['match_number']),
              name: _str(m['name']),
              status: _str(m['status']),
              roomPublished: _bool(m['room_published']),
              roomId: _str(m['room_id']),
              roomPassword: _str(m['room_password']),
            ),
          )
          .toList(),
      standings: _list(s['standings'])
          .map(
            (r) => OrgScrimStandingEntity(
              rank: _int(r['rank']),
              points: _int(r['points']),
              kills: _int(r['kills']),
              wins: _int(r['wins']),
              teamName: _str(_map(r['team'])?['name']),
            ),
          )
          .toList(),
    );
  }
}
