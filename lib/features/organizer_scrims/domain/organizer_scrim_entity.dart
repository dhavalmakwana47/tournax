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
    this.pointSystems = const [],
  });

  final List<OrgScrimGameEntity> games;
  final List<String> modes;
  final List<String> daysOfWeek;
  final List<Map<String, dynamic>> pointSystems;

  @override
  List<Object?> get props => [games, modes, daysOfWeek, pointSystems];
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
    this.whatsappNumber,
    required this.mode,
    required this.status,
    this.startDate,
    this.endDate,
    this.daysOfWeek = const [],
    this.matchesPerSession = 3,
    this.maxTeamsPerSlot = 20,
    this.maxPlayersPerTeam = 4,
    this.autoConfirm = false,
    this.bookingOpensHoursBefore,
    this.bookingClosesMinutesBefore,
    this.gameId,
    this.gameName,
    this.pointSystemId,
    this.tournamentId,
    this.slots = const [],
    this.sessionsCount,
    this.bookingsCount,
    this.createdAt,
  });

  final int id;
  final String name;
  final String? slug;
  final String? description;
  final String? whatsappNumber;
  final String mode;
  final String status;
  final String? startDate;
  final String? endDate;
  final List<String> daysOfWeek;
  final int matchesPerSession;
  final int maxTeamsPerSlot;
  final int maxPlayersPerTeam;
  final bool autoConfirm;
  final int? bookingOpensHoursBefore;
  final int? bookingClosesMinutesBefore;
  final int? gameId;
  final String? gameName;
  final int? pointSystemId;
  final int? tournamentId;
  final List<OrgScrimSlotEntity> slots;
  final int? sessionsCount;
  final int? bookingsCount;
  final String? createdAt;

  bool get isActive => status.toLowerCase() == 'active';
  bool get isDraft => status.toLowerCase() == 'draft';
  bool get isPaused => status.toLowerCase() == 'paused';
  bool get isClosed => status.toLowerCase() == 'closed';

  int get activeSlotsCount => slots.where((s) => s.isActive).length;

  @override
  List<Object?> get props => [
        id,
        name,
        slug,
        description,
        whatsappNumber,
        mode,
        status,
        startDate,
        endDate,
        daysOfWeek,
        matchesPerSession,
        maxTeamsPerSlot,
        maxPlayersPerTeam,
        autoConfirm,
        bookingOpensHoursBefore,
        bookingClosesMinutesBefore,
        gameId,
        gameName,
        pointSystemId,
        tournamentId,
        slots,
        sessionsCount,
        bookingsCount,
        createdAt,
      ];
}

class OrgScrimPlayerEntity extends Equatable {
  const OrgScrimPlayerEntity({
    required this.id,
    required this.name,
    this.gameUid,
    this.role,
    this.country,
  });

  final int id;
  final String name;
  final String? gameUid;
  final String? role;
  final String? country;

  @override
  List<Object?> get props => [id, name, gameUid, role, country];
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
    this.players = const [],
    this.createdAt,
  });

  final int id;
  final String? referenceCode;
  final String status;
  final int? slot;
  final String? rejectionReason;
  final int? teamId;
  final String? teamName;
  final String? teamShortName;
  final List<OrgScrimPlayerEntity> players;
  final String? createdAt;

  bool get isPending =>
      status.toLowerCase() == 'pending' || status.toLowerCase() == 'waitlisted';
  bool get isConfirmed => status.toLowerCase() == 'confirmed';
  bool get isRejected => status.toLowerCase() == 'rejected';
  bool get isCancelled => status.toLowerCase() == 'cancelled';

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
        players,
        createdAt,
      ];
}

class OrgScrimMatchEntity extends Equatable {
  const OrgScrimMatchEntity({
    required this.id,
    this.matchNumber,
    this.name,
    this.map,
    this.status,
    this.roomPublished = false,
    this.roomId,
    this.roomPassword,
    this.scheduledAt,
    this.submissionsCount = 0,
    this.pendingProofsCount = 0,
  });

  final int id;
  final int? matchNumber;
  final String? name;
  final String? map;
  final String? status;
  final bool roomPublished;
  final String? roomId;
  final String? roomPassword;
  final String? scheduledAt;
  final int submissionsCount;
  final int pendingProofsCount;

  bool get hasRoom =>
      (roomId != null && roomId!.isNotEmpty) ||
      (roomPassword != null && roomPassword!.isNotEmpty);

  @override
  List<Object?> get props => [
        id,
        matchNumber,
        name,
        map,
        status,
        roomPublished,
        roomId,
        roomPassword,
        scheduledAt,
        submissionsCount,
        pendingProofsCount,
      ];
}

class OrgScrimStandingEntity extends Equatable {
  const OrgScrimStandingEntity({
    this.rank = 0,
    this.points = 0,
    this.kills = 0,
    this.wins = 0,
    this.matches = 0,
    this.placementPoints = 0,
    this.killPoints = 0,
    this.sessionsPlayed = 0,
    this.teamName,
    this.teamShortName,
  });

  final int rank;
  final int points;
  final int kills;
  final int wins;
  final int matches;
  final int placementPoints;
  final int killPoints;
  final int sessionsPlayed;
  final String? teamName;
  final String? teamShortName;

  @override
  List<Object?> get props => [
        rank,
        points,
        kills,
        wins,
        matches,
        placementPoints,
        killPoints,
        sessionsPlayed,
        teamName,
        teamShortName,
      ];
}

class OrgScrimPendingRequestEntity extends Equatable {
  const OrgScrimPendingRequestEntity({
    required this.id,
    this.referenceCode,
    required this.status,
    this.rejectionReason,
    this.createdAt,
    this.teamId,
    this.teamName,
    this.teamShortName,
    this.bookerName,
    this.bookerEmail,
    this.sessionId,
    this.sessionDate,
    this.slotLabel,
    this.startsAt,
    this.endsAt,
    this.players = const [],
  });

  final int id;
  final String? referenceCode;
  final String status;
  final String? rejectionReason;
  final String? createdAt;
  final int? teamId;
  final String? teamName;
  final String? teamShortName;
  final String? bookerName;
  final String? bookerEmail;
  final int? sessionId;
  final String? sessionDate;
  final String? slotLabel;
  final String? startsAt;
  final String? endsAt;
  final List<OrgScrimPlayerEntity> players;

  bool get isPending =>
      status.toLowerCase() == 'pending' || status.toLowerCase() == 'waitlisted';

  @override
  List<Object?> get props => [
        id,
        referenceCode,
        status,
        rejectionReason,
        createdAt,
        teamId,
        teamName,
        teamShortName,
        bookerName,
        bookerEmail,
        sessionId,
        sessionDate,
        slotLabel,
        startsAt,
        endsAt,
        players,
      ];
}

class OrgScrimPollOptionEntity extends Equatable {
  const OrgScrimPollOptionEntity({
    required this.id,
    required this.label,
    this.votesCount = 0,
    this.percentage = 0,
  });

  final int id;
  final String label;
  final int votesCount;
  final double percentage;

  @override
  List<Object?> get props => [id, label, votesCount, percentage];
}

class OrgScrimPollEntity extends Equatable {
  const OrgScrimPollEntity({
    required this.id,
    required this.title,
    this.description,
    required this.scope,
    this.scopeLabel,
    required this.voterScope,
    this.allowMultiple = false,
    this.maxSelections,
    required this.status,
    this.isOpen = true,
    this.totalVotes = 0,
    this.scrimSessionId,
    this.opensAt,
    this.closesAt,
    this.options = const [],
  });

  final int id;
  final String title;
  final String? description;
  final String scope;
  final String? scopeLabel;
  final String voterScope;
  final bool allowMultiple;
  final int? maxSelections;
  final String status;
  final bool isOpen;
  final int totalVotes;
  final int? scrimSessionId;
  final String? opensAt;
  final String? closesAt;
  final List<OrgScrimPollOptionEntity> options;

  bool get isActive => status.toLowerCase() == 'active';

  @override
  List<Object?> get props => [
        id,
        title,
        description,
        scope,
        scopeLabel,
        voterScope,
        allowMultiple,
        maxSelections,
        status,
        isOpen,
        totalVotes,
        scrimSessionId,
        opensAt,
        closesAt,
        options,
      ];
}

class OrgScrimSessionEntity extends Equatable {
  const OrgScrimSessionEntity({
    required this.id,
    this.slotId,
    this.groupId,
    this.tournamentId,
    this.pointsSystemId,
    this.pointSystemSource,
    this.sessionDate,
    this.bookingOpensAt,
    this.bookingClosesAt,
    this.publicLeaderboardUrl,
    required this.status,
    this.slotLabel,
    this.slotStartTime,
    this.slotEndTime,
    this.capacity = 0,
    this.capacityRaw,
    this.pendingCount = 0,
    this.confirmedCount = 0,
    this.waitlistedCount = 0,
    this.rejectedCount = 0,
    this.bookings = const [],
    this.matches = const [],
    this.standings = const [],
  });

  final int id;
  final int? slotId;
  final int? groupId;
  final int? tournamentId;
  final int? pointsSystemId;
  final String? pointSystemSource;
  final String? sessionDate;
  final String? bookingOpensAt;
  final String? bookingClosesAt;
  final String? publicLeaderboardUrl;
  final String status;
  final String? slotLabel;
  final String? slotStartTime;
  final String? slotEndTime;
  final int capacity;
  final int? capacityRaw;
  final int pendingCount;
  final int confirmedCount;
  final int waitlistedCount;
  final int rejectedCount;
  final List<OrgScrimBookingEntity> bookings;
  final List<OrgScrimMatchEntity> matches;
  final List<OrgScrimStandingEntity> standings;

  bool get isOpen => status.toLowerCase() == 'open';
  bool get isLocked => status.toLowerCase() == 'locked';
  bool get isCompleted => status.toLowerCase() == 'completed';
  bool get isCancelled => status.toLowerCase() == 'cancelled';

  double get fillRatio =>
      capacity <= 0 ? 0.0 : (confirmedCount / capacity).clamp(0.0, 1.0);

  /// Resolves slot timing from the session payload, falling back to the
  /// matching template slot on the parent series if start/end time are omitted.
  (String? start, String? end) resolveTimes(OrgScrimSeriesEntity? series) {
    if (slotStartTime != null && slotStartTime!.isNotEmpty) {
      return (slotStartTime, slotEndTime);
    }
    if (series != null && series.slots.isNotEmpty) {
      final byId = slotId != null
          ? series.slots.where((sl) => sl.id == slotId).firstOrNull
          : null;
      if (byId != null) return (byId.startTime, byId.endTime);

      final labelLower = (slotLabel ?? '').trim().toLowerCase();
      if (labelLower.isNotEmpty) {
        final byLabel = series.slots
            .where((sl) => sl.label.trim().toLowerCase() == labelLower)
            .firstOrNull;
        if (byLabel != null) return (byLabel.startTime, byLabel.endTime);
      }
    }
    return (slotStartTime, slotEndTime);
  }

  @override
  List<Object?> get props => [
        id,
        slotId,
        groupId,
        tournamentId,
        pointsSystemId,
        pointSystemSource,
        sessionDate,
        bookingOpensAt,
        bookingClosesAt,
        publicLeaderboardUrl,
        status,
        slotLabel,
        slotStartTime,
        slotEndTime,
        capacity,
        capacityRaw,
        pendingCount,
        confirmedCount,
        waitlistedCount,
        rejectedCount,
        bookings,
        matches,
        standings,
      ];
}

abstract final class ScrimFormatters {
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  static String normalizeHHMM(String? raw) {
    if (raw == null) return '';
    final m = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(raw.trim());
    if (m == null) return raw.trim();
    final h = (int.tryParse(m.group(1)!) ?? 0).clamp(0, 23);
    final min = (int.tryParse(m.group(2)!) ?? 0).clamp(0, 59);
    return '${h.toString().padLeft(2, '0')}:${min.toString().padLeft(2, '0')}';
  }

  static String formatTime12h(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '--:--';
    final m = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(raw.trim());
    if (m == null) return raw.trim();
    final h24 = int.tryParse(m.group(1)!) ?? 0;
    final min = m.group(2)!;
    final period = h24 >= 12 ? 'PM' : 'AM';
    final h12 = h24 % 12 == 0 ? 12 : h24 % 12;
    return '$h12:$min $period';
  }

  static String formatTimeRange(String? start, String? end) {
    final s = formatTime12h(start);
    final e = formatTime12h(end);
    if (s == '--:--' && e == '--:--') return 'Time TBD';
    if (e == '--:--') return s;
    return '$s – $e';
  }

  static String formatIsoDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String formatShortDate(String? iso) {
    if (iso == null || iso.trim().isEmpty) return '';
    final d = DateTime.tryParse(iso.trim());
    if (d == null) return iso;
    return '${d.day} ${_months[d.month - 1]} ${d.year}';
  }

  static String formatChipDate(String iso) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final d = DateTime.tryParse(iso);
    if (d == null) return iso;
    final dateOnly = DateTime(d.year, d.month, d.day);
    if (dateOnly == today) return 'Today';
    if (dateOnly == tomorrow) return 'Tomorrow';
    return '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]}';
  }

  static String formatDateTimeShort(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';
    final normalized = raw.trim().replaceFirst(' ', 'T');
    final d = DateTime.tryParse(normalized);
    if (d == null) return raw.trim();
    final hh = d.hour.toString().padLeft(2, '0');
    final mm = d.minute.toString().padLeft(2, '0');
    return '${d.day} ${_months[d.month - 1]}, ${formatTime12h('$hh:$mm')}';
  }

  static String formatDateTimeApi(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    final hh = d.hour.toString().padLeft(2, '0');
    final mm = d.minute.toString().padLeft(2, '0');
    return '$y-$m-$day $hh:$mm:00';
  }

  static String formatDaysSummary(List<String> days) {
    if (days.isEmpty) return 'No days';
    final lower = days.map((e) => e.toLowerCase()).toSet();
    if (lower.length >= 7) return 'Daily';
    const weekdays = {'mon', 'tue', 'wed', 'thu', 'fri'};
    const weekends = {'sat', 'sun'};
    if (lower.length == 5 && lower.containsAll(weekdays)) return 'Weekdays';
    if (lower.length == 2 && lower.containsAll(weekends)) return 'Weekends';
    return days.map((d) => d.length >= 3 ? d.substring(0, 3).toUpperCase() : d.toUpperCase()).join(' · ');
  }

  static int? parseMinutes(String hhmm) {
    final m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(hhmm.trim());
    if (m == null) return null;
    final h = int.tryParse(m.group(1)!);
    final min = int.tryParse(m.group(2)!);
    if (h == null || min == null || h < 0 || h > 23 || min < 0 || min > 59) {
      return null;
    }
    return h * 60 + min;
  }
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

  static Map<String, dynamic>? _map(dynamic v) => v is Map<String, dynamic>
      ? v
      : (v is Map ? Map<String, dynamic>.from(v) : null);

  static List<Map<String, dynamic>> _list(dynamic v) => v is List
      ? v.map(_map).whereType<Map<String, dynamic>>().toList()
      : const [];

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
        pointSystems: _list(data['point_systems']),
      );

  static OrgScrimSeriesEntity parseSeries(Map<String, dynamic> s) {
    final g = _map(s['game']);
    return OrgScrimSeriesEntity(
      id: _int(s['id']),
      name: _str(s['name']) ?? 'Scrim Series',
      slug: _str(s['slug']),
      description: _str(s['description']),
      whatsappNumber: _str(s['whatsapp_number']),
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
      bookingOpensHoursBefore: _intOrNull(s['booking_opens_hours_before']),
      bookingClosesMinutesBefore: _intOrNull(s['booking_closes_minutes_before']),
      gameId: _intOrNull(g?['id']) ?? _intOrNull(s['game_id']),
      gameName: _str(g?['name']),
      pointSystemId: _intOrNull(s['points_system_id']) ??
          _intOrNull(s['point_system_id']) ??
          _intOrNull(_map(s['point_system'])?['id']),
      tournamentId: _intOrNull(s['tournament_id']) ??
          _intOrNull(_map(s['tournament'])?['id']),
      sessionsCount: _intOrNull(s['sessions_count']),
      bookingsCount: _intOrNull(s['bookings_count']),
      createdAt: _str(s['created_at']),
      slots: _list(s['slots'])
          .map(
            (sl) => OrgScrimSlotEntity(
              id: _intOrNull(sl['id']),
              label: _str(sl['label']) ?? 'Slot',
              startTime: ScrimFormatters.normalizeHHMM(_str(sl['start_time']) ?? '20:00'),
              endTime: ScrimFormatters.normalizeHHMM(_str(sl['end_time']) ?? '22:00'),
              capacity: _intOrNull(sl['capacity']),
              isActive:
                  sl.containsKey('is_active') ? _bool(sl['is_active']) : true,
            ),
          )
          .toList(),
    );
  }

  static OrgScrimSessionEntity parseSession(Map<String, dynamic> s) {
    final slot = _map(s['slot']);
    final bookings = _list(s['bookings'])
        .map(
          (b) {
            final teamMap = _map(b['team']);
            return OrgScrimBookingEntity(
              id: _int(b['id']),
              referenceCode: _str(b['reference_code']),
              status: _str(b['status']) ?? 'pending',
              slot: _intOrNull(b['slot']),
              rejectionReason: _str(b['rejection_reason']),
              teamId: _intOrNull(teamMap?['id']),
              teamName: _str(teamMap?['name']),
              teamShortName: _str(teamMap?['short_name']),
              players: _list(teamMap?['players'])
                  .map(
                    (p) => OrgScrimPlayerEntity(
                      id: _int(p['id']),
                      name: _str(p['name']) ?? 'Player',
                      gameUid: _str(p['game_uid']),
                      role: _str(p['role']),
                      country: _str(p['country']),
                    ),
                  )
                  .toList(),
              createdAt: _str(b['created_at']),
            );
          },
        )
        .toList();

    final countWaitlisted =
        bookings.where((b) => b.status.toLowerCase() == 'waitlisted').length;
    final countRejected =
        bookings.where((b) => b.status.toLowerCase() == 'rejected').length;

    return OrgScrimSessionEntity(
      id: _int(s['id']),
      slotId: _intOrNull(slot?['id']) ?? _intOrNull(s['scrim_slot_id']) ?? _intOrNull(s['slot_id']),
      groupId: _intOrNull(s['group_id']) ?? _intOrNull(_map(s['group'])?['id']),
      tournamentId: _intOrNull(s['tournament_id']) ??
          _intOrNull(_map(s['tournament'])?['id']),
      pointsSystemId: _intOrNull(s['points_system_id']) ??
          _intOrNull(_map(s['point_system'])?['id']),
      pointSystemSource: _str(s['point_system_source']),
      sessionDate: _str(s['session_date']),
      bookingOpensAt: _str(s['booking_opens_at']),
      bookingClosesAt: _str(s['booking_closes_at']),
      publicLeaderboardUrl: _str(s['public_leaderboard_url']),
      status: _str(s['status']) ?? 'open',
      slotLabel: _str(slot?['label']),
      slotStartTime: _str(slot?['start_time']) ?? _str(s['start_time']),
      slotEndTime: _str(slot?['end_time']) ?? _str(s['end_time']),
      capacity: _int(slot?['capacity'], _int(s['capacity'])),
      capacityRaw: _intOrNull(slot?['capacity_raw']),
      pendingCount: s.containsKey('pending_count')
          ? _int(s['pending_count'])
          : bookings.where((b) => b.status.toLowerCase() == 'pending').length,
      confirmedCount: s.containsKey('confirmed_count')
          ? _int(s['confirmed_count'])
          : bookings.where((b) => b.isConfirmed).length,
      waitlistedCount: s.containsKey('waitlisted_count')
          ? _int(s['waitlisted_count'])
          : countWaitlisted,
      rejectedCount: s.containsKey('rejected_count')
          ? _int(s['rejected_count'])
          : countRejected,
      bookings: bookings,
      matches: _list(s['matches'])
          .map(
            (m) => OrgScrimMatchEntity(
              id: _int(m['id']),
              matchNumber: _intOrNull(m['match_number']),
              name: _str(m['name']),
              map: _str(m['map']),
              status: _str(m['status']),
              roomPublished: _bool(m['room_published']),
              roomId: _str(m['room_id']),
              roomPassword: _str(m['room_password']),
              scheduledAt: _str(m['scheduled_at']),
              submissionsCount: _int(m['submissions_count']),
              pendingProofsCount: _int(m['pending_proofs_count']),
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
              matches: _int(r['matches']),
              placementPoints: _int(r['placement_points']),
              killPoints: _int(r['kill_points']),
              sessionsPlayed: _int(r['sessions_played']),
              teamName: _str(_map(r['team'])?['name']) ?? _str(r['team_name']),
              teamShortName: _str(_map(r['team'])?['short_name']) ??
                  _str(r['team_short_name']),
            ),
          )
          .toList(),
    );
  }

  static OrgScrimPendingRequestEntity parsePendingRequest(
    Map<String, dynamic> r,
  ) {
    final team = _map(r['team']);
    final booker = _map(r['booker']);
    final session = _map(r['session']);
    return OrgScrimPendingRequestEntity(
      id: _int(r['id']),
      referenceCode: _str(r['reference_code']),
      status: _str(r['status']) ?? 'pending',
      rejectionReason: _str(r['rejection_reason']),
      createdAt: _str(r['created_at']),
      teamId: _intOrNull(team?['id']),
      teamName: _str(team?['name']),
      teamShortName: _str(team?['short_name']),
      bookerName: _str(booker?['name']),
      bookerEmail: _str(booker?['email']),
      sessionId: _intOrNull(session?['id']),
      sessionDate: _str(session?['session_date']),
      slotLabel: _str(session?['slot_label']),
      startsAt: _str(session?['starts_at']),
      endsAt: _str(session?['ends_at']),
      players: _list(team?['players'])
          .map(
            (p) => OrgScrimPlayerEntity(
              id: _int(p['id']),
              name: _str(p['name']) ?? 'Player',
              gameUid: _str(p['game_uid']),
              role: _str(p['role']),
              country: _str(p['country']),
            ),
          )
          .toList(),
    );
  }

  static OrgScrimPollEntity parsePoll(Map<String, dynamic> p) {
    double toDouble(dynamic v) {
      if (v is double) return v;
      if (v is num) return v.toDouble();
      if (v is String) return double.tryParse(v.trim()) ?? 0;
      return 0;
    }

    return OrgScrimPollEntity(
      id: _int(p['id']),
      title: _str(p['title']) ?? 'Poll',
      description: _str(p['description']),
      scope: _str(p['scope']) ?? 'scrim_series',
      scopeLabel: _str(p['scope_label']),
      voterScope: _str(p['voter_scope']) ?? 'public',
      allowMultiple: _bool(p['allow_multiple']),
      maxSelections: _intOrNull(p['max_selections']),
      status: _str(p['status']) ?? 'active',
      isOpen: p.containsKey('is_open') ? _bool(p['is_open']) : true,
      totalVotes: _int(p['total_votes']),
      scrimSessionId: _intOrNull(p['scrim_session_id']),
      opensAt: _str(p['opens_at']),
      closesAt: _str(p['closes_at']),
      options: _list(p['options'])
          .map(
            (o) => OrgScrimPollOptionEntity(
              id: _int(o['id']),
              label: _str(o['label']) ?? 'Option',
              votesCount: _int(o['votes_count']),
              percentage: toDouble(o['percentage']),
            ),
          )
          .toList(),
    );
  }
}
