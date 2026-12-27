import 'package:equatable/equatable.dart';
import '../../../player_requests/domain/entities/participation_request_entity.dart';
import 'tournament_entity.dart';
import 'tournament_stages_entity.dart';

int _pInt(dynamic val, [int fallback = 0]) {
  if (val == null) return fallback;
  if (val is int) return val;
  if (val is num) return val.toInt();
  if (val is String) return int.tryParse(val.trim()) ?? fallback;
  return fallback;
}

int? _pIntOrNull(dynamic val) {
  if (val == null) return null;
  if (val is int) return val;
  if (val is num) return val.toInt();
  if (val is String) return int.tryParse(val.trim());
  return null;
}

double _pDouble(dynamic val, [double fallback = 0]) {
  if (val == null) return fallback;
  if (val is double) return val;
  if (val is num) return val.toDouble();
  if (val is String) return double.tryParse(val.trim()) ?? fallback;
  return fallback;
}

bool _pBool(dynamic val) {
  if (val is bool) return val;
  if (val is num) return val != 0;
  if (val is String) {
    final s = val.trim().toLowerCase();
    return s == 'true' || s == '1';
  }
  return false;
}

String? _pStr(dynamic val) {
  if (val == null) return null;
  final s = val.toString().trim();
  return s.isEmpty ? null : s;
}

Map<String, dynamic>? _pMap(dynamic val) => val is Map<String, dynamic>
    ? val
    : (val is Map ? Map<String, dynamic>.from(val) : null);

List<Map<String, dynamic>> _pList(dynamic val) {
  if (val is! List) return const [];
  return val.map(_pMap).whereType<Map<String, dynamic>>().toList();
}

class PlayerTournamentGameOption extends Equatable {
  const PlayerTournamentGameOption({
    required this.id,
    required this.name,
    this.slug = '',
  });

  final int id;
  final String name;
  final String slug;

  factory PlayerTournamentGameOption.fromJson(Map<String, dynamic> json) {
    return PlayerTournamentGameOption(
      id: _pInt(json['id']),
      name: _pStr(json['name']) ?? 'Game',
      slug: _pStr(json['slug']) ?? '',
    );
  }

  @override
  List<Object?> get props => [id, name, slug];
}

class PlayerTournamentParticipationSummary extends Equatable {
  const PlayerTournamentParticipationSummary({
    this.isJoined = false,
    this.teamId,
    this.teamStatus,
    this.isCheckedIn = false,
    this.canCheckIn = false,
    this.requestStatus,
    this.referenceCode,
  });

  final bool isJoined;
  final int? teamId;
  final String? teamStatus;
  final bool isCheckedIn;
  final bool canCheckIn;
  final String? requestStatus;
  final String? referenceCode;

  factory PlayerTournamentParticipationSummary.fromJson(
    Map<String, dynamic> json,
  ) {
    return PlayerTournamentParticipationSummary(
      isJoined: _pBool(json['is_joined']),
      teamId: _pIntOrNull(json['team_id']),
      teamStatus: _pStr(json['team_status']),
      isCheckedIn: _pBool(json['is_checked_in']),
      canCheckIn: _pBool(json['can_check_in']),
      requestStatus: _pStr(json['request_status']),
      referenceCode: _pStr(json['reference_code']),
    );
  }

  @override
  List<Object?> get props => [
        isJoined,
        teamId,
        teamStatus,
        isCheckedIn,
        canCheckIn,
        requestStatus,
        referenceCode,
      ];
}

class PlayerTournamentOrgLink extends Equatable {
  const PlayerTournamentOrgLink({required this.title, required this.url});

  final String title;
  final String url;

  factory PlayerTournamentOrgLink.fromJson(Map<String, dynamic> json) {
    return PlayerTournamentOrgLink(
      title: _pStr(json['title']) ?? 'Link',
      url: _pStr(json['url']) ?? '',
    );
  }

  @override
  List<Object?> get props => [title, url];
}

class PlayerTournamentOrganizerInfo extends Equatable {
  const PlayerTournamentOrganizerInfo({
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
  final List<PlayerTournamentOrgLink> links;

  String get displayName => organizationName ?? name ?? 'TournaX Organizer';

  factory PlayerTournamentOrganizerInfo.fromJson(Map<String, dynamic> json) {
    final org = _pMap(json['organization']);
    return PlayerTournamentOrganizerInfo(
      name: _pStr(json['name']),
      organizationName: _pStr(org?['name']),
      contactEmail: _pStr(org?['contact_email']),
      description: _pStr(org?['description']),
      logoUrl: _pStr(org?['logo_url']),
      links: _pList(org?['links'])
          .map(PlayerTournamentOrgLink.fromJson)
          .where((l) => l.url.isNotEmpty)
          .toList(),
    );
  }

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

class PlayerTournamentParticipantPlayer extends Equatable {
  const PlayerTournamentParticipantPlayer({
    required this.id,
    required this.name,
    this.role,
  });

  final int id;
  final String name;
  final String? role;

  factory PlayerTournamentParticipantPlayer.fromJson(Map<String, dynamic> json) {
    return PlayerTournamentParticipantPlayer(
      id: _pInt(json['id']),
      name: _pStr(json['name']) ?? 'Player',
      role: _pStr(json['role']),
    );
  }

  @override
  List<Object?> get props => [id, name, role];
}

class PlayerTournamentParticipant extends Equatable {
  const PlayerTournamentParticipant({
    required this.id,
    required this.name,
    this.shortName,
    this.country,
    this.seed,
    this.status,
    this.registeredAt,
    this.players = const [],
  });

  final int id;
  final String name;
  final String? shortName;
  final String? country;
  final int? seed;
  final String? status;
  final String? registeredAt;
  final List<PlayerTournamentParticipantPlayer> players;

  factory PlayerTournamentParticipant.fromJson(Map<String, dynamic> json) {
    return PlayerTournamentParticipant(
      id: _pInt(json['id']),
      name: _pStr(json['name']) ?? 'Team',
      shortName: _pStr(json['short_name']),
      country: _pStr(json['country']),
      seed: _pIntOrNull(json['seed']),
      status: _pStr(json['status']),
      registeredAt: _pStr(json['registered_at']),
      players: _pList(json['players'])
          .map(PlayerTournamentParticipantPlayer.fromJson)
          .toList(),
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        shortName,
        country,
        seed,
        status,
        registeredAt,
        players,
      ];
}

class PlayerTournamentPointRule extends Equatable {
  const PlayerTournamentPointRule({
    required this.placement,
    required this.placementPoints,
  });

  final int placement;
  final int placementPoints;

  factory PlayerTournamentPointRule.fromJson(Map<String, dynamic> json) {
    return PlayerTournamentPointRule(
      placement: _pInt(json['placement']),
      placementPoints: _pInt(json['placement_points']),
    );
  }

  @override
  List<Object?> get props => [placement, placementPoints];
}

class PlayerTournamentPointSystem extends Equatable {
  const PlayerTournamentPointSystem({
    this.name,
    this.killPoint = 1,
    this.rules = const [],
  });

  final String? name;
  final int killPoint;
  final List<PlayerTournamentPointRule> rules;

  factory PlayerTournamentPointSystem.fromJson(Map<String, dynamic> json) {
    return PlayerTournamentPointSystem(
      name: _pStr(json['name']),
      killPoint: _pInt(json['kill_point'], 1),
      rules: _pList(json['rules'])
          .map(PlayerTournamentPointRule.fromJson)
          .toList(),
    );
  }

  @override
  List<Object?> get props => [name, killPoint, rules];
}

class PlayerTournamentMatchItem extends Equatable {
  const PlayerTournamentMatchItem({
    required this.id,
    this.matchNumber,
    this.name,
    this.map,
    this.scheduledAt,
    this.status,
  });

  final int id;
  final int? matchNumber;
  final String? name;
  final String? map;
  final String? scheduledAt;
  final String? status;

  String get displayName =>
      name ?? (matchNumber != null ? 'Match $matchNumber' : 'Match');

  factory PlayerTournamentMatchItem.fromJson(Map<String, dynamic> json) {
    return PlayerTournamentMatchItem(
      id: _pInt(json['id']),
      matchNumber: _pIntOrNull(json['match_number']),
      name: _pStr(json['name']),
      map: _pStr(json['map']),
      scheduledAt: _pStr(json['scheduled_at']),
      status: _pStr(json['status']),
    );
  }

  @override
  List<Object?> get props => [id, matchNumber, name, map, scheduledAt, status];
}

class PlayerTournamentGroupItem extends Equatable {
  const PlayerTournamentGroupItem({
    required this.id,
    required this.name,
    this.displayOrder,
    this.status,
    this.teamsCount = 0,
    this.matches = const [],
    this.pointSystem,
  });

  final int id;
  final String name;
  final int? displayOrder;
  final String? status;
  final int teamsCount;
  final List<PlayerTournamentMatchItem> matches;
  final PlayerTournamentPointSystem? pointSystem;

  factory PlayerTournamentGroupItem.fromJson(Map<String, dynamic> json) {
    final psJson = _pMap(json['point_system']);
    return PlayerTournamentGroupItem(
      id: _pInt(json['id']),
      name: _pStr(json['name']) ?? 'Group',
      displayOrder: _pIntOrNull(json['display_order']),
      status: _pStr(json['status']),
      teamsCount: _pInt(json['teams_count']),
      matches: _pList(json['matches'])
          .map(PlayerTournamentMatchItem.fromJson)
          .toList(),
      pointSystem: psJson != null
          ? PlayerTournamentPointSystem.fromJson(psJson)
          : null,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        displayOrder,
        status,
        teamsCount,
        matches,
        pointSystem,
      ];
}

class PlayerTournamentRoundItem extends Equatable {
  const PlayerTournamentRoundItem({
    required this.id,
    this.name,
    this.roundNumber,
    this.numberOfGroups,
    this.status,
    this.groups = const [],
  });

  final int id;
  final String? name;
  final int? roundNumber;
  final int? numberOfGroups;
  final String? status;
  final List<PlayerTournamentGroupItem> groups;

  String get displayName =>
      name ?? (roundNumber != null ? 'Round $roundNumber' : 'Round');

  factory PlayerTournamentRoundItem.fromJson(Map<String, dynamic> json) {
    return PlayerTournamentRoundItem(
      id: _pInt(json['id']),
      name: _pStr(json['name']),
      roundNumber: _pIntOrNull(json['round_number']),
      numberOfGroups: _pIntOrNull(json['number_of_groups']),
      status: _pStr(json['status']),
      groups: _pList(json['groups'])
          .map(PlayerTournamentGroupItem.fromJson)
          .toList(),
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        roundNumber,
        numberOfGroups,
        status,
        groups,
      ];
}

class PlayerTournamentQualRule extends Equatable {
  const PlayerTournamentQualRule({
    required this.id,
    this.toStageName,
    this.topN,
    this.minimumPoints,
    this.minimumRank,
    this.ruleType,
  });

  final int id;
  final String? toStageName;
  final int? topN;
  final int? minimumPoints;
  final int? minimumRank;
  final String? ruleType;

  String get summary {
    final parts = <String>[];
    if (topN != null) parts.add('Top $topN');
    if (minimumPoints != null) parts.add('Min $minimumPoints pts');
    if (minimumRank != null) parts.add('Rank ≤ $minimumRank');
    final target = toStageName != null ? ' → $toStageName' : '';
    return '${parts.isEmpty ? (ruleType ?? 'Qualification') : parts.join(' • ')}$target';
  }

  factory PlayerTournamentQualRule.fromJson(Map<String, dynamic> json) {
    return PlayerTournamentQualRule(
      id: _pInt(json['id']),
      toStageName: _pStr(json['to_stage_name']),
      topN: _pIntOrNull(json['top_n']),
      minimumPoints: _pIntOrNull(json['minimum_points']),
      minimumRank: _pIntOrNull(json['minimum_rank']),
      ruleType: _pStr(json['rule_type']),
    );
  }

  @override
  List<Object?> get props => [
        id,
        toStageName,
        topN,
        minimumPoints,
        minimumRank,
        ruleType,
      ];
}

class PlayerTournamentStageItem extends Equatable {
  const PlayerTournamentStageItem({
    required this.id,
    required this.name,
    this.stageType,
    this.order,
    this.status,
    this.qualificationRules = const [],
    this.rounds = const [],
  });

  final int id;
  final String name;
  final String? stageType;
  final int? order;
  final String? status;
  final List<PlayerTournamentQualRule> qualificationRules;
  final List<PlayerTournamentRoundItem> rounds;

  factory PlayerTournamentStageItem.fromJson(Map<String, dynamic> json) {
    return PlayerTournamentStageItem(
      id: _pInt(json['id']),
      name: _pStr(json['name']) ?? 'Stage',
      stageType: _pStr(json['stage_type']),
      order: _pIntOrNull(json['order']),
      status: _pStr(json['status']),
      qualificationRules: _pList(json['qualification_rules'])
          .map(PlayerTournamentQualRule.fromJson)
          .toList(),
      rounds: _pList(json['rounds'])
          .map(PlayerTournamentRoundItem.fromJson)
          .toList(),
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        stageType,
        order,
        status,
        qualificationRules,
        rounds,
      ];
}

class PlayerTournamentStandingRow extends Equatable {
  const PlayerTournamentStandingRow({
    required this.rank,
    required this.teamId,
    required this.teamName,
    this.teamShortName,
    this.matches = 0,
    this.wins = 0,
    this.kills = 0,
    this.placementPoints = 0,
    this.killPoints = 0,
    this.points = 0,
  });

  final int rank;
  final int teamId;
  final String teamName;
  final String? teamShortName;
  final int matches;
  final int wins;
  final int kills;
  final int placementPoints;
  final int killPoints;
  final int points;

  factory PlayerTournamentStandingRow.fromJson(
    Map<String, dynamic> json,
    int fallbackRank,
  ) {
    final pts = _pInt(json['points'] ?? json['total_points']);
    final posPts = _pInt(json['placement_points']);
    final diffPts = pts - posPts;
    final kPts = json['kill_points'] != null
        ? _pInt(json['kill_points'])
        : (diffPts < 0 ? 0 : diffPts);
    return PlayerTournamentStandingRow(
      rank: _pInt(json['rank'], fallbackRank),
      teamId: _pInt(json['team_id']),
      teamName: _pStr(json['team_name']) ?? 'Team',
      teamShortName: _pStr(json['team_short_name']),
      matches: _pInt(json['matches']),
      wins: _pInt(json['wins']),
      kills: _pInt(json['kills']),
      placementPoints: posPts,
      killPoints: kPts,
      points: pts,
    );
  }

  @override
  List<Object?> get props => [
        rank,
        teamId,
        teamName,
        teamShortName,
        matches,
        wins,
        kills,
        placementPoints,
        killPoints,
        points,
      ];
}

class PlayerTournamentPollOption extends Equatable {
  const PlayerTournamentPollOption({
    required this.id,
    required this.label,
    this.teamTag,
    this.votesCount = 0,
    this.percentage = 0,
  });

  final int id;
  final String label;
  final String? teamTag;
  final int votesCount;
  final double percentage;

  factory PlayerTournamentPollOption.fromJson(Map<String, dynamic> json) {
    return PlayerTournamentPollOption(
      id: _pInt(json['id']),
      label: _pStr(json['label']) ?? 'Option',
      teamTag: _pStr(json['team_tag']),
      votesCount: _pInt(json['votes_count']),
      percentage: _pDouble(json['percentage']),
    );
  }

  @override
  List<Object?> get props => [id, label, teamTag, votesCount, percentage];
}

class PlayerTournamentPoll extends Equatable {
  const PlayerTournamentPoll({
    required this.id,
    required this.title,
    this.description,
    this.scopeLabel,
    this.voterScopeLabel,
    this.allowMultiple = false,
    this.maxSelections,
    this.status = 'active',
    this.isOpen = false,
    this.closesAt,
    this.totalVotes = 0,
    this.userVotedOptionIds = const [],
    this.canVote = false,
    this.cannotVoteReason,
    this.options = const [],
  });

  final int id;
  final String title;
  final String? description;
  final String? scopeLabel;
  final String? voterScopeLabel;
  final bool allowMultiple;
  final int? maxSelections;
  final String status;
  final bool isOpen;
  final String? closesAt;
  final int totalVotes;
  final List<int> userVotedOptionIds;
  final bool canVote;
  final String? cannotVoteReason;
  final List<PlayerTournamentPollOption> options;

  factory PlayerTournamentPoll.fromJson(Map<String, dynamic> json) {
    final votedIds = (json['user_voted_option_ids'] is List)
        ? (json['user_voted_option_ids'] as List)
            .map((e) => _pInt(e))
            .where((id) => id > 0)
            .toList()
        : <int>[];
    return PlayerTournamentPoll(
      id: _pInt(json['id']),
      title: _pStr(json['title']) ?? 'Poll',
      description: _pStr(json['description']),
      scopeLabel: _pStr(json['scope_label']),
      voterScopeLabel: _pStr(json['voter_scope_label']),
      allowMultiple: _pBool(json['allow_multiple']),
      maxSelections: _pIntOrNull(json['max_selections']),
      status: _pStr(json['status']) ?? 'active',
      isOpen: _pBool(json['is_open']),
      closesAt: _pStr(json['closes_at']),
      totalVotes: _pInt(json['total_votes']),
      userVotedOptionIds: votedIds,
      canVote: _pBool(json['can_vote']),
      cannotVoteReason: _pStr(json['cannot_vote_reason']),
      options: _pList(json['options'])
          .map(PlayerTournamentPollOption.fromJson)
          .toList(),
    );
  }

  @override
  List<Object?> get props => [
        id,
        title,
        description,
        scopeLabel,
        voterScopeLabel,
        allowMultiple,
        maxSelections,
        status,
        isOpen,
        closesAt,
        totalVotes,
        userVotedOptionIds,
        canVote,
        cannotVoteReason,
        options,
      ];
}

class PlayerMyRegistration extends Equatable {
  const PlayerMyRegistration({
    required this.id,
    required this.referenceCode,
    required this.teamName,
    this.shortName,
    this.playerCount = 0,
    required this.status,
    this.statusLabel,
    this.rejectionReason,
    this.submittedAt,
    this.reviewedAt,
    this.approvedTeamId,
  });

  final int id;
  final String referenceCode;
  final String teamName;
  final String? shortName;
  final int playerCount;
  final String status;
  final String? statusLabel;
  final String? rejectionReason;
  final String? submittedAt;
  final String? reviewedAt;
  final int? approvedTeamId;

  factory PlayerMyRegistration.fromJson(Map<String, dynamic> json) {
    return PlayerMyRegistration(
      id: _pInt(json['id']),
      referenceCode: _pStr(json['reference_code']) ?? 'REQ',
      teamName: _pStr(json['team_name']) ?? 'Team',
      shortName: _pStr(json['short_name']),
      playerCount: _pInt(json['player_count']),
      status: _pStr(json['status']) ?? 'pending',
      statusLabel: _pStr(json['status_label']),
      rejectionReason: _pStr(json['rejection_reason']),
      submittedAt: _pStr(json['submitted_at']),
      reviewedAt: _pStr(json['reviewed_at']),
      approvedTeamId: _pIntOrNull(json['approved_team_id']),
    );
  }

  @override
  List<Object?> get props => [
        id,
        referenceCode,
        teamName,
        shortName,
        playerCount,
        status,
        statusLabel,
        rejectionReason,
        submittedAt,
        reviewedAt,
        approvedTeamId,
      ];
}

class PlayerMyTeamStatus extends Equatable {
  const PlayerMyTeamStatus({
    required this.teamId,
    required this.teamName,
    this.shortName,
    required this.status,
    this.seed,
    this.registeredAt,
    this.checkInEnabled = false,
    this.isCheckedIn = false,
    this.canCheckIn = false,
    this.canLeave = false,
  });

  final int teamId;
  final String teamName;
  final String? shortName;
  final String status;
  final int? seed;
  final String? registeredAt;
  final bool checkInEnabled;
  final bool isCheckedIn;
  final bool canCheckIn;
  final bool canLeave;

  factory PlayerMyTeamStatus.fromJson(Map<String, dynamic> json) {
    return PlayerMyTeamStatus(
      teamId: _pInt(json['team_id']),
      teamName: _pStr(json['team_name']) ?? 'Team',
      shortName: _pStr(json['short_name']),
      status: _pStr(json['status']) ?? 'pending',
      seed: _pIntOrNull(json['seed']),
      registeredAt: _pStr(json['registered_at']),
      checkInEnabled: _pBool(json['check_in_enabled']),
      isCheckedIn: _pBool(json['is_checked_in']),
      canCheckIn: _pBool(json['can_check_in']),
      canLeave: _pBool(json['can_leave']),
    );
  }

  @override
  List<Object?> get props => [
        teamId,
        teamName,
        shortName,
        status,
        seed,
        registeredAt,
        checkInEnabled,
        isCheckedIn,
        canCheckIn,
        canLeave,
      ];
}

class PlayerTournamentAward extends Equatable {
  const PlayerTournamentAward({
    required this.id,
    required this.awardType,
    this.value,
    this.teamName,
    this.teamShortName,
    this.playerName,
  });

  final int id;
  final String awardType;
  final String? value;
  final String? teamName;
  final String? teamShortName;
  final String? playerName;

  String get displayLabel {
    switch (awardType.toLowerCase()) {
      case 'champion':
        return 'Champion';
      case 'runner_up':
        return 'Runner-Up';
      case 'mvp':
        return 'MVP';
      case 'kill_leader':
        return 'Kill Leader';
      case 'best_igl':
        return 'Best IGL';
      default:
        return awardType.replaceAll('_', ' ').toUpperCase();
    }
  }

  factory PlayerTournamentAward.fromJson(Map<String, dynamic> json) {
    return PlayerTournamentAward(
      id: _pInt(json['id']),
      awardType: _pStr(json['award_type']) ?? 'award',
      value: _pStr(json['value']),
      teamName: _pStr(json['team_name']),
      teamShortName: _pStr(json['team_short_name']),
      playerName: _pStr(json['player_name']),
    );
  }

  @override
  List<Object?> get props => [
        id,
        awardType,
        value,
        teamName,
        teamShortName,
        playerName,
      ];
}

class PlayerTournamentFullDetail extends Equatable {
  const PlayerTournamentFullDetail({
    required this.tournament,
    this.registeredTeamsCount = 0,
    this.stagesCount = 0,
    this.whatsappNumber,
    this.registration,
    this.organizer,
    this.participants = const [],
    this.stages = const [],
    this.tournamentStandings = const [],
    this.stageStandings = const {},
    this.roundStandings = const {},
    this.groupStandings = const {},
    this.matchStandings = const {},
    this.polls = const [],
    this.awards = const [],
    this.myRegistration,
    this.myTeam,
  });

  final TournamentEntity tournament;
  final int registeredTeamsCount;
  final int stagesCount;
  final String? whatsappNumber;
  final RegistrationSummaryEntity? registration;
  final PlayerTournamentOrganizerInfo? organizer;
  final List<PlayerTournamentParticipant> participants;
  final List<PlayerTournamentStageItem> stages;
  final List<PlayerTournamentStandingRow> tournamentStandings;
  final Map<String, List<PlayerTournamentStandingRow>> stageStandings;
  final Map<String, List<PlayerTournamentStandingRow>> roundStandings;
  final Map<String, List<PlayerTournamentStandingRow>> groupStandings;
  final Map<String, List<PlayerTournamentStandingRow>> matchStandings;
  final List<PlayerTournamentPoll> polls;
  final List<PlayerTournamentAward> awards;
  final PlayerMyRegistration? myRegistration;
  final PlayerMyTeamStatus? myTeam;

  static List<PlayerTournamentStandingRow> _parseStandingList(dynamic raw) {
    final list = _pList(raw);
    return List.generate(
      list.length,
      (i) => PlayerTournamentStandingRow.fromJson(list[i], i + 1),
    );
  }

  static Map<String, List<PlayerTournamentStandingRow>> _parseStandingMap(
    dynamic raw,
  ) {
    final map = _pMap(raw);
    if (map == null) return const {};
    return map.map((k, v) => MapEntry(k, _parseStandingList(v)));
  }

  factory PlayerTournamentFullDetail.fromJson(Map<String, dynamic> data) {
    final t = _pMap(data['tournament']) ?? const <String, dynamic>{};
    final game = _pMap(t['game']);
    final settings = _pMap(t['settings']) ?? const <String, dynamic>{};
    final reg = _pMap(t['registration']);
    final org = _pMap(t['organizer']);
    final lb = _pMap(data['leaderboards']) ?? const <String, dynamic>{};
    final myReg = _pMap(data['my_registration']);
    final myTeam = _pMap(data['my_team']);
    final stagesRaw = _pList(t['stages']);
    final completedStages = stagesRaw
        .where((s) => (_pStr(s['status']) ?? '').toLowerCase() == 'completed')
        .length;
    final totalStages = _pInt(t['stages_count'], stagesRaw.length);

    final organizerInfo = org != null
        ? PlayerTournamentOrganizerInfo.fromJson(org)
        : null;

    final tournament = TournamentEntity(
      id: _pInt(t['id']),
      name: _pStr(t['name']) ?? 'Tournament',
      slug: _pStr(t['slug']) ?? '',
      mode: _pStr(t['mode']) ?? 'squad',
      tournamentType: _pStr(t['tournament_type']) ?? 'battle_royale',
      status: _pStr(t['status']) ?? 'published',
      maxTeams: _pInt(t['max_teams']),
      maxPlayersPerTeam: _pInt(t['max_players_per_team'], 4),
      description: _pStr(t['description']),
      startDate: _pStr(t['start_date']),
      endDate: _pStr(t['end_date']),
      registrationStart: _pStr(settings['registration_start']),
      registrationEnd: _pStr(settings['registration_end']),
      checkInEnabled: _pBool(settings['check_in_enabled']),
      allowSubstitute: _pBool(settings['allow_substitute']),
      autoQualify: _pBool(settings['auto_qualify']),
      leaderboardType: _pStr(settings['leaderboard_type']),
      rules: _pStr(settings['rules']),
      stages: totalStages > 0
          ? TournamentStagesEntity(
              total: totalStages,
              completed: completedStages,
              completedPercentage:
                  double.parse(((completedStages / totalStages) * 100).toStringAsFixed(1)),
            )
          : null,
      gameId: _pIntOrNull(game?['id']),
      gameName: _pStr(game?['name']),
      registeredTeamsCount: _pInt(t['registered_teams_count']),
      stagesCount: totalStages,
      registrationIsOpen: _pBool(reg?['is_open']),
      registrationLabel: _pStr(reg?['public_label']),
      organizationName: organizerInfo?.displayName,
      whatsappNumber: _pStr(t['whatsapp_number']),
    );

    final registration = reg != null
        ? RegistrationSummaryEntity(
            state: _pStr(reg['state']) ?? 'closed',
            isOpen: _pBool(reg['is_open']),
            publicLabel: _pStr(reg['public_label']),
            formEnabled: _pBool(reg['form_enabled']),
            hasWindow: _pBool(reg['has_window']),
            registrationStart: _pStr(reg['registration_start']),
            registrationEnd: _pStr(reg['registration_end']),
            maxTeams: _pInt(reg['max_teams']),
            joinedTeamsCount: _pInt(reg['joined_teams_count']),
            remainingSlots: _pInt(reg['remaining_slots']),
            maxPlayersPerTeam: _pInt(reg['max_players_per_team'], 4),
            allowSubstitute: _pBool(reg['allow_substitute']),
          )
        : null;

    return PlayerTournamentFullDetail(
      tournament: tournament,
      registeredTeamsCount: _pInt(t['registered_teams_count']),
      stagesCount: totalStages,
      whatsappNumber: _pStr(t['whatsapp_number']),
      registration: registration,
      organizer: organizerInfo,
      participants: _pList(t['participants'])
          .map(PlayerTournamentParticipant.fromJson)
          .toList(),
      stages:
          stagesRaw.map(PlayerTournamentStageItem.fromJson).toList(),
      tournamentStandings: _parseStandingList(lb['tournament']),
      stageStandings: _parseStandingMap(lb['stages']),
      roundStandings: _parseStandingMap(lb['rounds']),
      groupStandings: _parseStandingMap(lb['groups']),
      matchStandings: _parseStandingMap(lb['matches']),
      polls: _pList(data['polls'])
          .map(PlayerTournamentPoll.fromJson)
          .toList(),
      awards: _pList(data['awards'])
          .map(PlayerTournamentAward.fromJson)
          .toList(),
      myRegistration:
          myReg != null ? PlayerMyRegistration.fromJson(myReg) : null,
      myTeam: myTeam != null ? PlayerMyTeamStatus.fromJson(myTeam) : null,
    );
  }

  PlayerTournamentFullDetail copyWithPoll(PlayerTournamentPoll updated) {
    return PlayerTournamentFullDetail(
      tournament: tournament,
      registeredTeamsCount: registeredTeamsCount,
      stagesCount: stagesCount,
      whatsappNumber: whatsappNumber,
      registration: registration,
      organizer: organizer,
      participants: participants,
      stages: stages,
      tournamentStandings: tournamentStandings,
      stageStandings: stageStandings,
      roundStandings: roundStandings,
      groupStandings: groupStandings,
      matchStandings: matchStandings,
      polls: polls.map((p) => p.id == updated.id ? updated : p).toList(),
      awards: awards,
      myRegistration: myRegistration,
      myTeam: myTeam,
    );
  }

  @override
  List<Object?> get props => [
        tournament,
        registeredTeamsCount,
        stagesCount,
        whatsappNumber,
        registration,
        organizer,
        participants,
        stages,
        tournamentStandings,
        stageStandings,
        roundStandings,
        groupStandings,
        matchStandings,
        polls,
        awards,
        myRegistration,
        myTeam,
      ];
}
