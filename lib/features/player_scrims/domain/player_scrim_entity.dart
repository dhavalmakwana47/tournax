import 'package:equatable/equatable.dart';

class ScrimSlotTemplateEntity extends Equatable {
  const ScrimSlotTemplateEntity({
    required this.id,
    required this.label,
    this.startTime,
    this.endTime,
    this.capacity = 0,
  });

  final int id;
  final String label;
  final String? startTime;
  final String? endTime;
  final int capacity;

  @override
  List<Object?> get props => [id, label, startTime, endTime, capacity];
}

class ScrimSeriesEntity extends Equatable {
  const ScrimSeriesEntity({
    required this.id,
    required this.name,
    this.mode,
    this.gameName,
    this.daysOfWeek = const [],
    this.matchesPerSession = 0,
    this.maxTeamsPerSlot = 0,
    this.autoConfirm = false,
    this.slots = const [],
  });

  final int id;
  final String name;
  final String? mode;
  final String? gameName;
  final List<String> daysOfWeek;
  final int matchesPerSession;
  final int maxTeamsPerSlot;
  final bool autoConfirm;
  final List<ScrimSlotTemplateEntity> slots;

  @override
  List<Object?> get props => [
        id,
        name,
        mode,
        gameName,
        daysOfWeek,
        matchesPerSession,
        maxTeamsPerSlot,
        autoConfirm,
        slots,
      ];
}

class ScrimSessionEntity extends Equatable {
  const ScrimSessionEntity({
    required this.id,
    this.sessionDate,
    this.status,
    this.confirmedCount = 0,
    this.capacity = 0,
    this.spotsLeft = 0,
    this.isFull = false,
    this.seriesName,
    this.seriesMode,
    this.gameName,
    this.slotLabel,
  });

  final int id;
  final String? sessionDate;
  final String? status;
  final int confirmedCount;
  final int capacity;
  final int spotsLeft;
  final bool isFull;
  final String? seriesName;
  final String? seriesMode;
  final String? gameName;
  final String? slotLabel;

  @override
  List<Object?> get props => [
        id,
        sessionDate,
        status,
        confirmedCount,
        capacity,
        spotsLeft,
        isFull,
        seriesName,
        seriesMode,
        gameName,
        slotLabel,
      ];
}

class ScrimBookingEntity extends Equatable {
  const ScrimBookingEntity({
    required this.id,
    required this.referenceCode,
    required this.status,
    this.rejectionReason,
    this.hasStandings = false,
    this.hasPublishedRoom = false,
    this.teamName,
    this.teamShortName,
    this.sessionId,
    this.sessionDate,
    this.sessionStatus,
    this.seriesName,
    this.gameName,
    this.slotLabel,
  });

  final int id;
  final String referenceCode;
  final String status;
  final String? rejectionReason;
  final bool hasStandings;
  final bool hasPublishedRoom;
  final String? teamName;
  final String? teamShortName;
  final int? sessionId;
  final String? sessionDate;
  final String? sessionStatus;
  final String? seriesName;
  final String? gameName;
  final String? slotLabel;

  @override
  List<Object?> get props => [
        id,
        referenceCode,
        status,
        rejectionReason,
        hasStandings,
        hasPublishedRoom,
        teamName,
        teamShortName,
        sessionId,
        sessionDate,
        sessionStatus,
        seriesName,
        gameName,
        slotLabel,
      ];
}

class ScrimStandingRowEntity extends Equatable {
  const ScrimStandingRowEntity({
    this.rank = 0,
    this.points = 0,
    this.kills = 0,
    this.wins = 0,
    this.matches = 0,
    this.teamName,
    this.teamShortName,
  });

  final int rank;
  final int points;
  final int kills;
  final int wins;
  final int matches;
  final String? teamName;
  final String? teamShortName;

  @override
  List<Object?> get props =>
      [rank, points, kills, wins, matches, teamName, teamShortName];
}

class ScrimRoomMatchEntity extends Equatable {
  const ScrimRoomMatchEntity({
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

abstract final class PlayerScrimParser {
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

  static List<ScrimSeriesEntity> parseSeries(dynamic data) => _list(data)
      .map(
        (s) => ScrimSeriesEntity(
          id: _int(s['id']),
          name: _str(s['name']) ?? 'Scrim Series',
          mode: _str(s['mode']),
          gameName: _str(_map(s['game'])?['name']),
          daysOfWeek: (s['days_of_week'] is List)
              ? (s['days_of_week'] as List)
                  .map((e) => e.toString())
                  .toList()
              : const [],
          matchesPerSession: _int(s['matches_per_session']),
          maxTeamsPerSlot: _int(s['max_teams_per_slot']),
          autoConfirm: _bool(s['auto_confirm_bookings']),
          slots: _list(s['slots'])
              .map(
                (sl) => ScrimSlotTemplateEntity(
                  id: _int(sl['id']),
                  label: _str(sl['label']) ?? 'Slot',
                  startTime: _str(sl['start_time']),
                  endTime: _str(sl['end_time']),
                  capacity: _int(sl['capacity']),
                ),
              )
              .toList(),
        ),
      )
      .toList();

  static List<ScrimSessionEntity> parseSessions(dynamic data) => _list(data)
      .map(
        (s) => ScrimSessionEntity(
          id: _int(s['id']),
          sessionDate: _str(s['session_date']),
          status: _str(s['status']),
          confirmedCount: _int(s['confirmed_count']),
          capacity: _int(s['capacity']),
          spotsLeft: _int(s['spots_left']),
          isFull: _bool(s['is_full']),
          seriesName: _str(_map(s['series'])?['name']),
          seriesMode: _str(_map(s['series'])?['mode']),
          gameName: _str(_map(_map(s['series'])?['game'])?['name']),
          slotLabel: _str(_map(s['slot'])?['label']),
        ),
      )
      .toList();

  static List<ScrimBookingEntity> parseBookings(dynamic data) => _list(data)
      .map(
        (b) => ScrimBookingEntity(
          id: _int(b['id']),
          referenceCode: _str(b['reference_code']) ?? 'SCRIM',
          status: _str(b['status']) ?? 'pending',
          rejectionReason: _str(b['rejection_reason']),
          hasStandings: _bool(b['has_standings']),
          hasPublishedRoom: _bool(b['has_published_room']),
          teamName: _str(_map(b['team'])?['name']),
          teamShortName: _str(_map(b['team'])?['short_name']),
          sessionId: _intOrNull(_map(b['session'])?['id']),
          sessionDate: _str(_map(b['session'])?['session_date']),
          sessionStatus: _str(_map(b['session'])?['status']),
          seriesName: _str(_map(_map(b['session'])?['series'])?['name']),
          gameName:
              _str(_map(_map(_map(b['session'])?['series'])?['game'])?['name']),
          slotLabel: _str(_map(_map(b['session'])?['slot'])?['label']),
        ),
      )
      .toList();

  static List<ScrimStandingRowEntity> parseStandings(Map<String, dynamic> data) =>
      _list(data['standings'])
          .map(
            (r) => ScrimStandingRowEntity(
              rank: _int(r['rank']),
              points: _int(r['points']),
              kills: _int(r['kills']),
              wins: _int(r['wins']),
              matches: _int(r['matches']),
              teamName: _str(_map(r['team'])?['name']),
              teamShortName: _str(_map(r['team'])?['short_name']),
            ),
          )
          .toList();

  static List<ScrimRoomMatchEntity> parseRooms(dynamic data) => _list(data)
      .map(
        (m) => ScrimRoomMatchEntity(
          id: _int(m['id']),
          matchNumber: _intOrNull(m['match_number']),
          name: _str(m['name']),
          status: _str(m['status']),
          roomPublished: _bool(m['room_published']),
          roomId: _str(m['room_id']),
          roomPassword: _str(m['room_password']),
        ),
      )
      .toList();
}
