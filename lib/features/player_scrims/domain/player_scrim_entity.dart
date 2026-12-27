import 'package:equatable/equatable.dart';

class ScrimGameFilterEntity extends Equatable {
  const ScrimGameFilterEntity({required this.id, required this.name});

  final int id;
  final String name;

  @override
  List<Object?> get props => [id, name];
}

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
    this.slug,
    this.description,
    this.mode,
    this.gameId,
    this.gameName,
    this.organizerName,
    this.daysOfWeek = const [],
    this.matchesPerSession = 0,
    this.maxTeamsPerSlot = 0,
    this.maxPlayersPerTeam = 4,
    this.openSessionsCount = 0,
    this.autoConfirm = false,
    this.whatsappNumber,
    this.slots = const [],
  });

  final int id;
  final String name;
  final String? slug;
  final String? description;
  final String? mode;
  final int? gameId;
  final String? gameName;
  final String? organizerName;
  final List<String> daysOfWeek;
  final int matchesPerSession;
  final int maxTeamsPerSlot;
  final int maxPlayersPerTeam;
  final int openSessionsCount;
  final bool autoConfirm;
  final String? whatsappNumber;
  final List<ScrimSlotTemplateEntity> slots;

  @override
  List<Object?> get props => [
        id,
        name,
        slug,
        description,
        mode,
        gameId,
        gameName,
        organizerName,
        daysOfWeek,
        matchesPerSession,
        maxTeamsPerSlot,
        maxPlayersPerTeam,
        openSessionsCount,
        autoConfirm,
        whatsappNumber,
        slots,
      ];
}

class ScrimOrgLinkEntity extends Equatable {
  const ScrimOrgLinkEntity({required this.title, required this.url});

  final String title;
  final String url;

  @override
  List<Object?> get props => [title, url];
}

class ScrimOrganizerEntity extends Equatable {
  const ScrimOrganizerEntity({
    this.name,
    this.organizationName,
    this.contactEmail,
    this.description,
    this.logoUrl,
    this.links = const [],
  });

  final String? name;
  final String? organizationName;
  final String? contactEmail;
  final String? description;
  final String? logoUrl;
  final List<ScrimOrgLinkEntity> links;

  String get displayName =>
      (organizationName != null && organizationName!.isNotEmpty)
          ? organizationName!
          : (name ?? 'Organizer');

  @override
  List<Object?> get props => [
        name,
        organizationName,
        contactEmail,
        description,
        logoUrl,
        links,
      ];
}

class ScrimPointRuleEntity extends Equatable {
  const ScrimPointRuleEntity({
    required this.placement,
    required this.placementPoints,
  });

  final int placement;
  final int placementPoints;

  @override
  List<Object?> get props => [placement, placementPoints];
}

class ScrimPointSystemEntity extends Equatable {
  const ScrimPointSystemEntity({
    required this.id,
    required this.name,
    this.killPoint = 1,
    this.rules = const [],
  });

  final int id;
  final String name;
  final double killPoint;
  final List<ScrimPointRuleEntity> rules;

  @override
  List<Object?> get props => [id, name, killPoint, rules];
}

class ScrimConfirmedTeamEntity extends Equatable {
  const ScrimConfirmedTeamEntity({
    required this.bookingId,
    this.slotNumber,
    required this.teamId,
    required this.name,
    this.shortName,
    this.playersCount = 0,
  });

  final int bookingId;
  final int? slotNumber;
  final int teamId;
  final String name;
  final String? shortName;
  final int playersCount;

  @override
  List<Object?> get props =>
      [bookingId, slotNumber, teamId, name, shortName, playersCount];
}

class ScrimDetailSlotEntity extends Equatable {
  const ScrimDetailSlotEntity({
    required this.id,
    required this.status,
    required this.bookable,
    this.notBookableReason,
    required this.slotLabel,
    this.startsAt,
    this.endsAt,
    this.sessionDate,
    this.confirmedCount = 0,
    this.pendingCount = 0,
    this.capacity = 0,
    this.spotsLeft = 0,
    this.bookingOpensLabel,
    this.bookingClosesLabel,
    this.hasStandings = false,
    this.standings = const [],
    this.participants = const [],
  });

  final int id;
  final String status;
  final bool bookable;
  final String? notBookableReason;
  final String slotLabel;
  final String? startsAt;
  final String? endsAt;
  final String? sessionDate;
  final int confirmedCount;
  final int pendingCount;
  final int capacity;
  final int spotsLeft;
  final String? bookingOpensLabel;
  final String? bookingClosesLabel;
  final bool hasStandings;
  final List<ScrimStandingRowEntity> standings;
  final List<ScrimConfirmedTeamEntity> participants;

  double get fillRatio =>
      capacity <= 0 ? 0.0 : (confirmedCount / capacity).clamp(0.0, 1.0);

  @override
  List<Object?> get props => [
        id,
        status,
        bookable,
        notBookableReason,
        slotLabel,
        startsAt,
        endsAt,
        sessionDate,
        confirmedCount,
        pendingCount,
        capacity,
        spotsLeft,
        bookingOpensLabel,
        bookingClosesLabel,
        hasStandings,
        standings,
        participants,
      ];
}

class ScrimPollOptionEntity extends Equatable {
  const ScrimPollOptionEntity({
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

class ScrimPollEntity extends Equatable {
  const ScrimPollEntity({
    required this.id,
    required this.title,
    this.description,
    this.scopeLabel,
    this.voterScope = 'public',
    this.allowMultiple = false,
    this.maxSelections,
    this.status = 'active',
    this.isOpen = true,
    this.totalVotes = 0,
    this.canVote = true,
    this.cannotVoteReason,
    this.userVotedOptionIds = const [],
    this.options = const [],
  });

  final int id;
  final String title;
  final String? description;
  final String? scopeLabel;
  final String voterScope;
  final bool allowMultiple;
  final int? maxSelections;
  final String status;
  final bool isOpen;
  final int totalVotes;
  final bool canVote;
  final String? cannotVoteReason;
  final List<int> userVotedOptionIds;
  final List<ScrimPollOptionEntity> options;

  bool get hasVoted => userVotedOptionIds.isNotEmpty;

  @override
  List<Object?> get props => [
        id,
        title,
        description,
        scopeLabel,
        voterScope,
        allowMultiple,
        maxSelections,
        status,
        isOpen,
        totalVotes,
        canVote,
        cannotVoteReason,
        userVotedOptionIds,
        options,
      ];
}

class ScrimSeriesDetailPayload extends Equatable {
  const ScrimSeriesDetailPayload({
    required this.series,
    this.organizer,
    this.pointSystem,
    this.publicUrl,
    this.date,
    this.sessionDates = const [],
    this.slots = const [],
    this.standings = const [],
    this.polls = const [],
  });

  final ScrimSeriesEntity series;
  final ScrimOrganizerEntity? organizer;
  final ScrimPointSystemEntity? pointSystem;
  final String? publicUrl;
  final String? date;
  final List<String> sessionDates;
  final List<ScrimDetailSlotEntity> slots;
  final List<ScrimStandingRowEntity> standings;
  final List<ScrimPollEntity> polls;

  @override
  List<Object?> get props => [
        series,
        organizer,
        pointSystem,
        publicUrl,
        date,
        sessionDates,
        slots,
        standings,
        polls,
      ];
}

class ScrimSessionMyBookingEntity extends Equatable {
  const ScrimSessionMyBookingEntity({
    required this.id,
    required this.referenceCode,
    required this.status,
    this.teamName,
  });

  final int id;
  final String referenceCode;
  final String status;
  final String? teamName;

  @override
  List<Object?> get props => [id, referenceCode, status, teamName];
}

class ScrimBookingCountsEntity extends Equatable {
  const ScrimBookingCountsEntity({
    this.all = 0,
    this.pending = 0,
    this.confirmed = 0,
    this.waitlisted = 0,
    this.rejected = 0,
    this.cancelled = 0,
  });

  final int all;
  final int pending;
  final int confirmed;
  final int waitlisted;
  final int rejected;
  final int cancelled;

  @override
  List<Object?> get props =>
      [all, pending, confirmed, waitlisted, rejected, cancelled];
}

class ScrimSessionEntity extends Equatable {
  const ScrimSessionEntity({
    required this.id,
    this.sessionDate,
    this.status,
    this.startsAt,
    this.endsAt,
    this.slotStartTime,
    this.slotEndTime,
    this.confirmedCount = 0,
    this.capacity = 0,
    this.spotsLeft = 0,
    this.isFull = false,
    this.isBookable = true,
    this.bookingOpensAt,
    this.bookingClosesAt,
    this.myBooking,
    this.seriesId,
    this.seriesName,
    this.seriesSlug,
    this.seriesMode,
    this.gameId,
    this.gameName,
    this.slotLabel,
    this.maxPlayersPerTeam = 4,
    this.whatsappNumber,
    this.matchesCount = 0,
    this.nextMatchLabel,
  });

  final int id;
  final String? sessionDate;
  final String? status;
  final String? startsAt;
  final String? endsAt;
  final String? slotStartTime;
  final String? slotEndTime;
  final int confirmedCount;
  final int capacity;
  final int spotsLeft;
  final bool isFull;
  final bool isBookable;
  final String? bookingOpensAt;
  final String? bookingClosesAt;
  final ScrimSessionMyBookingEntity? myBooking;
  final int? seriesId;
  final String? seriesName;
  final String? seriesSlug;
  final String? seriesMode;
  final int? gameId;
  final String? gameName;
  final String? slotLabel;
  final int maxPlayersPerTeam;
  final String? whatsappNumber;
  final int matchesCount;
  final String? nextMatchLabel;

  double get fillRatio =>
      capacity <= 0 ? 0.0 : (confirmedCount / capacity).clamp(0.0, 1.0);

  @override
  List<Object?> get props => [
        id,
        sessionDate,
        status,
        startsAt,
        endsAt,
        slotStartTime,
        slotEndTime,
        confirmedCount,
        capacity,
        spotsLeft,
        isFull,
        isBookable,
        bookingOpensAt,
        bookingClosesAt,
        myBooking,
        seriesId,
        seriesName,
        seriesSlug,
        seriesMode,
        gameId,
        gameName,
        slotLabel,
        maxPlayersPerTeam,
        whatsappNumber,
        matchesCount,
        nextMatchLabel,
      ];
}

class ScrimBookingEntity extends Equatable {
  const ScrimBookingEntity({
    required this.id,
    required this.referenceCode,
    required this.status,
    this.slot,
    this.rejectionReason,
    this.hasStandings = false,
    this.hasPublishedRoom = false,
    this.hasMatches = false,
    this.matchesCount = 0,
    this.teamId,
    this.teamName,
    this.teamShortName,
    this.sessionId,
    this.sessionDate,
    this.sessionStatus,
    this.startsAt,
    this.endsAt,
    this.slotStartTime,
    this.slotEndTime,
    this.seriesId,
    this.seriesName,
    this.seriesSlug,
    this.gameName,
    this.slotLabel,
    this.createdAt,
  });

  final int id;
  final String referenceCode;
  final String status;
  final int? slot;
  final String? rejectionReason;
  final bool hasStandings;
  final bool hasPublishedRoom;
  final bool hasMatches;
  final int matchesCount;
  final int? teamId;
  final String? teamName;
  final String? teamShortName;
  final int? sessionId;
  final String? sessionDate;
  final String? sessionStatus;
  final String? startsAt;
  final String? endsAt;
  final String? slotStartTime;
  final String? slotEndTime;
  final int? seriesId;
  final String? seriesName;
  final String? seriesSlug;
  final String? gameName;
  final String? slotLabel;
  final String? createdAt;

  @override
  List<Object?> get props => [
        id,
        referenceCode,
        status,
        slot,
        rejectionReason,
        hasStandings,
        hasPublishedRoom,
        hasMatches,
        matchesCount,
        teamId,
        teamName,
        teamShortName,
        sessionId,
        sessionDate,
        sessionStatus,
        startsAt,
        endsAt,
        slotStartTime,
        slotEndTime,
        seriesId,
        seriesName,
        seriesSlug,
        gameName,
        slotLabel,
        createdAt,
      ];
}

class ScrimStandingRowEntity extends Equatable {
  const ScrimStandingRowEntity({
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

class ScrimRoomMatchEntity extends Equatable {
  const ScrimRoomMatchEntity({
    required this.id,
    this.matchNumber,
    this.name,
    this.map,
    this.scheduledAt,
    this.status,
    this.roomPublished = false,
    this.roomId,
    this.roomPassword,
    this.roomPublishedAt,
  });

  final int id;
  final int? matchNumber;
  final String? name;
  final String? map;
  final String? scheduledAt;
  final String? status;
  final bool roomPublished;
  final String? roomId;
  final String? roomPassword;
  final String? roomPublishedAt;

  @override
  List<Object?> get props => [
        id,
        matchNumber,
        name,
        map,
        scheduledAt,
        status,
        roomPublished,
        roomId,
        roomPassword,
        roomPublishedAt,
      ];
}

class ScrimRoomResponseEntity extends Equatable {
  const ScrimRoomResponseEntity({
    this.teamId,
    this.teamName,
    this.slot,
    this.matches = const [],
  });

  final int? teamId;
  final String? teamName;
  final int? slot;
  final List<ScrimRoomMatchEntity> matches;

  @override
  List<Object?> get props => [teamId, teamName, slot, matches];
}

abstract final class PlayerScrimFormatters {
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  static String isoDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String time12h(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';
    final s = raw.trim();
    // Already formatted like "8:00 PM"
    if (s.toUpperCase().contains('AM') || s.toUpperCase().contains('PM')) {
      return s;
    }
    final m = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(s);
    if (m != null) {
      final h24 = int.tryParse(m.group(1)!) ?? 0;
      final min = m.group(2)!;
      final period = h24 >= 12 ? 'PM' : 'AM';
      final h12 = h24 % 12 == 0 ? 12 : h24 % 12;
      return '$h12:$min $period';
    }
    final dt = DateTime.tryParse(s.replaceFirst(' ', 'T'))?.toLocal();
    if (dt == null) return s;
    final h24 = dt.hour;
    final min = dt.minute.toString().padLeft(2, '0');
    final period = h24 >= 12 ? 'PM' : 'AM';
    final h12 = h24 % 12 == 0 ? 12 : h24 % 12;
    return '$h12:$min $period';
  }

  static String timeRange(String? start, String? end) {
    final s = time12h(start);
    final e = time12h(end);
    if (s.isEmpty && e.isEmpty) return '';
    if (e.isEmpty) return s;
    if (s.isEmpty) return e;
    return '$s – $e';
  }

  static String shortDate(String? iso) {
    if (iso == null || iso.trim().isEmpty) return '';
    final d = DateTime.tryParse(iso.trim());
    if (d == null) return iso.trim();
    return '${d.day} ${_months[d.month - 1]} ${d.year}';
  }

  static String chipDate(String iso) {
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

  static String dateTimeShort(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';
    final dt = DateTime.tryParse(raw.trim().replaceFirst(' ', 'T'))?.toLocal();
    if (dt == null) return raw.trim();
    return '${dt.day} ${_months[dt.month - 1]}, ${time12h('${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}')}';
  }

  static String daysSummary(List<String> days) {
    if (days.isEmpty) return 'Flexible schedule';
    final lower = days.map((e) => e.toLowerCase()).toSet();
    if (lower.length >= 7) return 'Daily';
    if (lower.length == 5 &&
        lower.containsAll({'mon', 'tue', 'wed', 'thu', 'fri'})) {
      return 'Weekdays';
    }
    if (lower.length == 2 && lower.containsAll({'sat', 'sun'})) {
      return 'Weekends';
    }
    return days
        .map((d) =>
            d.length >= 3 ? d.substring(0, 3).toUpperCase() : d.toUpperCase())
        .join(' · ');
  }
}

abstract final class PlayerScrimParser {
  static int _int(dynamic v, [int fallback = 0]) {
    if (v == null) return fallback;
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v.trim()) ?? fallback;
    return fallback;
  }

  static double _double(dynamic v, [double fallback = 0]) {
    if (v == null) return fallback;
    if (v is double) return v;
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v.trim()) ?? fallback;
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

  static List<ScrimGameFilterEntity> parseGames(dynamic raw) => _list(raw)
      .map(
        (g) => ScrimGameFilterEntity(
          id: _int(g['id']),
          name: _str(g['name']) ?? 'Game',
        ),
      )
      .where((g) => g.id > 0)
      .toList();

  static ScrimSeriesEntity parseSingleSeries(Map<String, dynamic> s) {
    final game = _map(s['game']);
    final org = _map(_map(s['organizer'])?['organization']);
    return ScrimSeriesEntity(
      id: _int(s['id']),
      name: _str(s['name']) ?? 'Scrim Series',
      slug: _str(s['slug']),
      description: _str(s['description']),
      mode: _str(s['mode']),
      gameId: _intOrNull(game?['id']),
      gameName: _str(game?['name']),
      organizerName: _str(s['organizer_name']) ??
          _str(org?['name']) ??
          _str(_map(s['organizer'])?['name']),
      daysOfWeek: (s['days_of_week'] is List)
          ? (s['days_of_week'] as List).map((e) => e.toString()).toList()
          : const [],
      matchesPerSession: _int(s['matches_per_session']),
      maxTeamsPerSlot: _int(s['max_teams_per_slot']),
      maxPlayersPerTeam: _int(s['max_players_per_team'], 4),
      openSessionsCount: _int(s['open_sessions_count']),
      autoConfirm: _bool(s['auto_confirm_bookings']),
      whatsappNumber: _str(s['whatsapp_number']),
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
    );
  }

  static List<ScrimSeriesEntity> parseSeries(dynamic data) =>
      _list(data).map(parseSingleSeries).toList();

  static ScrimSeriesDetailPayload parseSeriesDetail(Map<String, dynamic> data) {
    final sMap = _map(data['series']) ?? const {};
    final orgWrapper = _map(sMap['organizer']);
    final orgMap = _map(orgWrapper?['organization']);
    final psMap = _map(sMap['point_system']);
    final standingsWrapper = _map(data['series_standings']);

    return ScrimSeriesDetailPayload(
      series: parseSingleSeries(sMap),
      publicUrl: _str(sMap['public_url']),
      date: _str(data['date']),
      sessionDates: (data['session_dates'] is List)
          ? (data['session_dates'] as List).map((e) => e.toString()).toList()
          : const [],
      organizer: orgWrapper != null
          ? ScrimOrganizerEntity(
              name: _str(orgWrapper['name']),
              organizationName: _str(orgMap?['name']),
              contactEmail: _str(orgMap?['contact_email']),
              description: _str(orgMap?['description']),
              logoUrl: _str(orgMap?['logo_url']),
              links: _list(orgMap?['links'])
                  .map(
                    (l) => ScrimOrgLinkEntity(
                      title: _str(l['title']) ?? 'Link',
                      url: _str(l['url']) ?? '',
                    ),
                  )
                  .where((l) => l.url.isNotEmpty)
                  .toList(),
            )
          : null,
      pointSystem: psMap != null
          ? ScrimPointSystemEntity(
              id: _int(psMap['id']),
              name: _str(psMap['name']) ?? 'Scoring Rules',
              killPoint: _double(psMap['kill_point'], 1),
              rules: _list(psMap['rules'])
                  .map(
                    (r) => ScrimPointRuleEntity(
                      placement: _int(r['placement']),
                      placementPoints: _int(r['placement_points']),
                    ),
                  )
                  .toList(),
            )
          : null,
      slots: _list(data['sessions']).map((sl) {
        return ScrimDetailSlotEntity(
          id: _int(sl['id']),
          status: _str(sl['status']) ?? 'open',
          bookable: _bool(sl['bookable']),
          notBookableReason: _str(sl['not_bookable_reason']),
          slotLabel: _str(sl['slot_label']) ?? 'Slot',
          startsAt: _str(sl['starts_at']),
          endsAt: _str(sl['ends_at']),
          sessionDate: _str(sl['session_date']),
          confirmedCount: _int(sl['confirmed_count']),
          pendingCount: _int(sl['pending_count']),
          capacity: _int(sl['capacity']),
          spotsLeft: _int(sl['spots_left']),
          bookingOpensLabel: _str(sl['booking_opens_label']),
          bookingClosesLabel: _str(sl['booking_closes_label']),
          hasStandings: _bool(sl['has_standings']),
          standings: _list(sl['standings']).map(_parseStandingRow).toList(),
          participants: _list(sl['participants'])
              .map(
                (p) => ScrimConfirmedTeamEntity(
                  bookingId: _int(p['booking_id']),
                  slotNumber: _intOrNull(p['slot_number']),
                  teamId: _int(p['team_id']),
                  name: _str(p['name']) ?? 'Team',
                  shortName: _str(p['short_name']),
                  playersCount:
                      p['players'] is List ? (p['players'] as List).length : 0,
                ),
              )
              .toList(),
        );
      }).toList(),
      standings: standingsWrapper != null
          ? parseCumulativeStandings(standingsWrapper)
          : const [],
      polls: _list(data['polls']).map(parsePoll).toList(),
    );
  }

  static ScrimPollEntity parsePoll(Map<String, dynamic> p) {
    final votedIds = (p['user_voted_option_ids'] is List)
        ? (p['user_voted_option_ids'] as List)
            .map((e) => _int(e))
            .where((id) => id > 0)
            .toList()
        : const <int>[];
    return ScrimPollEntity(
      id: _int(p['id']),
      title: _str(p['title']) ?? 'Poll',
      description: _str(p['description']),
      scopeLabel: _str(p['scope_label']),
      voterScope: _str(p['voter_scope']) ?? 'public',
      allowMultiple: _bool(p['allow_multiple']),
      maxSelections: _intOrNull(p['max_selections']),
      status: _str(p['status']) ?? 'active',
      isOpen: p.containsKey('is_open') ? _bool(p['is_open']) : true,
      totalVotes: _int(p['total_votes']),
      canVote: p.containsKey('can_vote') ? _bool(p['can_vote']) : true,
      cannotVoteReason: _str(p['cannot_vote_reason']),
      userVotedOptionIds: votedIds,
      options: _list(p['options'])
          .map(
            (o) => ScrimPollOptionEntity(
              id: _int(o['id']),
              label: _str(o['label']) ?? 'Option',
              votesCount: _int(o['votes_count']),
              percentage: _double(o['percentage']),
            ),
          )
          .toList(),
    );
  }

  static List<ScrimSessionEntity> parseSessions(dynamic data) => _list(data)
      .map((s) {
        final seriesMap = _map(s['series']);
        final gameMap = _map(seriesMap?['game']);
        final slotMap = _map(s['slot']);
        final myBookingMap = _map(s['my_booking']);
        return ScrimSessionEntity(
          id: _int(s['id']),
          sessionDate: _str(s['session_date']),
          status: _str(s['status']),
          startsAt: _str(s['starts_at']),
          endsAt: _str(s['ends_at']),
          slotStartTime: _str(slotMap?['start_time']),
          slotEndTime: _str(slotMap?['end_time']),
          confirmedCount: _int(s['confirmed_count']),
          capacity: _int(s['capacity']),
          spotsLeft: _int(s['spots_left']),
          isFull: _bool(s['is_full']),
          isBookable: s.containsKey('is_bookable')
              ? _bool(s['is_bookable'])
              : !_bool(s['is_full']),
          bookingOpensAt: _str(s['booking_opens_at']),
          bookingClosesAt: _str(s['booking_closes_at']),
          myBooking: myBookingMap != null
              ? ScrimSessionMyBookingEntity(
                  id: _int(myBookingMap['id']),
                  referenceCode: _str(myBookingMap['reference_code']) ?? '',
                  status: _str(myBookingMap['status']) ?? 'pending',
                  teamName: _str(myBookingMap['team_name']),
                )
              : null,
          seriesId: _intOrNull(seriesMap?['id']),
          seriesName: _str(seriesMap?['name']),
          seriesSlug: _str(seriesMap?['slug']),
          seriesMode: _str(seriesMap?['mode']),
          gameId: _intOrNull(gameMap?['id']),
          gameName: _str(gameMap?['name']),
          slotLabel: _str(slotMap?['label']),
          maxPlayersPerTeam: _int(seriesMap?['max_players_per_team'], 4),
          whatsappNumber: _str(seriesMap?['whatsapp_number']),
          matchesCount: _int(s['matches_count']),
          nextMatchLabel: _str(s['next_match_label']),
        );
      })
      .toList();

  static List<ScrimBookingEntity> parseBookings(dynamic data) => _list(data)
      .map((b) {
        final teamMap = _map(b['team']);
        final sessionMap = _map(b['session']);
        final seriesMap = _map(sessionMap?['series']);
        final slotMap = _map(sessionMap?['slot']);
        return ScrimBookingEntity(
          id: _int(b['id']),
          referenceCode: _str(b['reference_code']) ?? 'SCRIM',
          status: _str(b['status']) ?? 'pending',
          slot: _intOrNull(b['slot']),
          rejectionReason: _str(b['rejection_reason']),
          hasStandings: _bool(b['has_standings']),
          hasPublishedRoom: _bool(b['has_published_room']),
          hasMatches: _bool(b['has_matches']),
          matchesCount: _int(b['matches_count']),
          teamId: _intOrNull(teamMap?['id']),
          teamName: _str(teamMap?['name']),
          teamShortName: _str(teamMap?['short_name']),
          sessionId: _intOrNull(sessionMap?['id']),
          sessionDate: _str(sessionMap?['session_date']),
          sessionStatus: _str(sessionMap?['status']),
          startsAt: _str(sessionMap?['starts_at']),
          endsAt: _str(sessionMap?['ends_at']),
          slotStartTime: _str(slotMap?['start_time']),
          slotEndTime: _str(slotMap?['end_time']),
          seriesId: _intOrNull(seriesMap?['id']),
          seriesName: _str(seriesMap?['name']),
          seriesSlug: _str(seriesMap?['slug']),
          gameName: _str(_map(seriesMap?['game'])?['name']),
          slotLabel: _str(slotMap?['label']),
          createdAt: _str(b['created_at']),
        );
      })
      .toList();

  static ScrimStandingRowEntity _parseStandingRow(Map<String, dynamic> r) {
    final teamMap = _map(r['team']);
    return ScrimStandingRowEntity(
      rank: _int(r['rank']),
      points: _int(r['points']),
      kills: _int(r['kills']),
      wins: _int(r['wins']),
      matches: _int(r['matches']),
      placementPoints: _int(r['placement_points']),
      killPoints: _int(r['kill_points']),
      sessionsPlayed: _int(r['sessions_played']),
      teamName: _str(teamMap?['name']) ?? _str(r['team_name']),
      teamShortName: _str(teamMap?['short_name']) ?? _str(r['short_name']),
    );
  }

  static List<ScrimStandingRowEntity> parseStandings(
    Map<String, dynamic> data,
  ) =>
      _list(data['standings']).map(_parseStandingRow).toList();

  static List<ScrimStandingRowEntity> parseCumulativeStandings(
    Map<String, dynamic> data,
  ) =>
      _list(data['rows'] ?? data['standings']).map(_parseStandingRow).toList();

  static ScrimBookingCountsEntity parseCounts(dynamic raw) {
    final c = _map(raw) ?? const {};
    return ScrimBookingCountsEntity(
      all: _int(c['all']),
      pending: _int(c['pending']),
      confirmed: _int(c['confirmed']),
      waitlisted: _int(c['waitlisted']),
      rejected: _int(c['rejected']),
      cancelled: _int(c['cancelled']),
    );
  }

  static ScrimRoomResponseEntity parseRoomResponse(Map<String, dynamic> res) {
    final meta = _map(res['meta']);
    return ScrimRoomResponseEntity(
      teamId: _intOrNull(meta?['team_id']),
      teamName: _str(meta?['team_name']),
      slot: _intOrNull(meta?['slot']),
      matches: _list(res['data'])
          .map(
            (m) => ScrimRoomMatchEntity(
              id: _int(m['id']),
              matchNumber: _intOrNull(m['match_number']),
              name: _str(m['name']),
              map: _str(m['map']),
              scheduledAt: _str(m['scheduled_at']),
              status: _str(m['status']),
              roomPublished: _bool(m['room_published']),
              roomId: _str(m['room_id']),
              roomPassword: _str(m['room_password']),
              roomPublishedAt: _str(m['room_published_at']),
            ),
          )
          .toList(),
    );
  }
}
