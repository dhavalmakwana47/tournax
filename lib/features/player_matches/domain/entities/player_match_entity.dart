import 'package:equatable/equatable.dart';

class MatchCenterSummaryEntity extends Equatable {
  const MatchCenterSummaryEntity({
    this.liveCount = 0,
    this.upcomingCount = 0,
    this.completedCount = 0,
    this.totalCount = 0,
  });

  final int liveCount;
  final int upcomingCount;
  final int completedCount;
  final int totalCount;

  @override
  List<Object?> get props =>
      [liveCount, upcomingCount, completedCount, totalCount];
}

class MatchRoomAccessEntity extends Equatable {
  const MatchRoomAccessEntity({
    this.checkInRequired = false,
    this.entryStatus,
    this.isCheckedIn = false,
    this.canCheckIn = false,
    this.roomPublished = false,
    this.canViewRoom = false,
    this.roomId,
    this.roomPassword,
    this.roomPublishedAt,
  });

  final bool checkInRequired;
  final String? entryStatus;
  final bool isCheckedIn;
  final bool canCheckIn;
  final bool roomPublished;
  final bool canViewRoom;
  final String? roomId;
  final String? roomPassword;
  final String? roomPublishedAt;

  @override
  List<Object?> get props => [
        checkInRequired,
        entryStatus,
        isCheckedIn,
        canCheckIn,
        roomPublished,
        canViewRoom,
        roomId,
        roomPassword,
        roomPublishedAt,
      ];
}

class MatchStandingEntity extends Equatable {
  const MatchStandingEntity({
    this.rank = 0,
    this.points = 0,
    this.kills = 0,
    this.wins = 0,
    this.matches = 0,
  });

  final int rank;
  final int points;
  final int kills;
  final int wins;
  final int matches;

  @override
  List<Object?> get props => [rank, points, kills, wins, matches];
}

class MatchScorecardPlayerEntity extends Equatable {
  const MatchScorecardPlayerEntity({
    this.id,
    this.name,
    this.gameUid,
    this.role,
    this.isCurrentUser = false,
    this.kills = 0,
    this.assists = 0,
    this.damage = 0,
    this.headshots = 0,
    this.revives = 0,
  });

  final int? id;
  final String? name;
  final String? gameUid;
  final String? role;
  final bool isCurrentUser;
  final int kills;
  final int assists;
  final int damage;
  final int headshots;
  final int revives;

  @override
  List<Object?> get props => [
        id,
        name,
        gameUid,
        role,
        isCurrentUser,
        kills,
        assists,
        damage,
        headshots,
        revives,
      ];
}

class MatchScorecardEntity extends Equatable {
  const MatchScorecardEntity({
    this.hasSummary = false,
    this.placement,
    this.kills = 0,
    this.placementPoints = 0,
    this.killPoints = 0,
    this.bonusPoints = 0,
    this.penaltyPoints = 0,
    this.totalPoints = 0,
    this.players = const [],
  });

  final bool hasSummary;
  final int? placement;
  final int kills;
  final int placementPoints;
  final int killPoints;
  final int bonusPoints;
  final int penaltyPoints;
  final int totalPoints;
  final List<MatchScorecardPlayerEntity> players;

  @override
  List<Object?> get props => [
        hasSummary,
        placement,
        kills,
        placementPoints,
        killPoints,
        bonusPoints,
        penaltyPoints,
        totalPoints,
        players,
      ];
}

class MatchProofSubmissionItemEntity extends Equatable {
  const MatchProofSubmissionItemEntity({
    this.id,
    this.type,
    this.status,
    this.claimedRank,
    this.claimedKills,
    this.reason,
    this.organizerNote,
    this.submitterName,
    this.reviewerName,
    this.createdAt,
    this.reviewedAt,
    this.imageUrls = const [],
  });

  final int? id;
  final String? type;
  final String? status;
  final int? claimedRank;
  final int? claimedKills;
  final String? reason;
  final String? organizerNote;
  final String? submitterName;
  final String? reviewerName;
  final String? createdAt;
  final String? reviewedAt;
  final List<String> imageUrls;

  @override
  List<Object?> get props => [
        id,
        type,
        status,
        claimedRank,
        claimedKills,
        reason,
        organizerNote,
        submitterName,
        reviewerName,
        createdAt,
        reviewedAt,
        imageUrls,
      ];
}

class MatchProofInfoEntity extends Equatable {
  const MatchProofInfoEntity({
    this.canSubmit = false,
    this.lockReason,
    this.hasPendingDispute = false,
    this.maxImages = 4,
    this.maxImageKb = 500,
    this.submissions = const [],
  });

  final bool canSubmit;
  final String? lockReason;
  final bool hasPendingDispute;
  final int maxImages;
  final int maxImageKb;
  final List<MatchProofSubmissionItemEntity> submissions;

  @override
  List<Object?> get props => [
        canSubmit,
        lockReason,
        hasPendingDispute,
        maxImages,
        maxImageKb,
        submissions,
      ];
}

class PlayerMatchEntity extends Equatable {
  const PlayerMatchEntity({
    required this.id,
    this.name,
    this.matchNumber,
    this.map,
    this.status,
    this.isLive = false,
    this.isCompleted = false,
    this.scheduledLabel,
    this.relativeTime,
    this.teamsCount = 0,
    this.stageName,
    this.roundName,
    this.groupName,
    this.teamId,
    this.teamName,
    this.teamShortName,
    this.assignedSlot,
    this.assignedLane,
    this.tournamentId,
    this.tournamentName,
    this.tournamentGame,
    this.tournamentMode,
    required this.roomAccess,
    this.groupStanding,
    this.scorecard,
    required this.proofInfo,
  });

  final int id;
  final String? name;
  final int? matchNumber;
  final String? map;
  final String? status;
  final bool isLive;
  final bool isCompleted;
  final String? scheduledLabel;
  final String? relativeTime;
  final int teamsCount;
  final String? stageName;
  final String? roundName;
  final String? groupName;
  final int? teamId;
  final String? teamName;
  final String? teamShortName;
  final String? assignedSlot;
  final String? assignedLane;
  final int? tournamentId;
  final String? tournamentName;
  final String? tournamentGame;
  final String? tournamentMode;
  final MatchRoomAccessEntity roomAccess;
  final MatchStandingEntity? groupStanding;
  final MatchScorecardEntity? scorecard;
  final MatchProofInfoEntity proofInfo;

  @override
  List<Object?> get props => [
        id,
        name,
        matchNumber,
        map,
        status,
        isLive,
        isCompleted,
        scheduledLabel,
        relativeTime,
        teamsCount,
        stageName,
        roundName,
        groupName,
        teamId,
        teamName,
        teamShortName,
        assignedSlot,
        assignedLane,
        tournamentId,
        tournamentName,
        tournamentGame,
        tournamentMode,
        roomAccess,
        groupStanding,
        scorecard,
        proofInfo,
      ];
}

class MatchCenterPageEntity extends Equatable {
  const MatchCenterPageEntity({
    this.summary = const MatchCenterSummaryEntity(),
    this.matches = const [],
    this.currentPage = 1,
    this.lastPage = 1,
    this.total = 0,
  });

  final MatchCenterSummaryEntity summary;
  final List<PlayerMatchEntity> matches;
  final int currentPage;
  final int lastPage;
  final int total;

  bool get hasMore => currentPage < lastPage;

  @override
  List<Object?> get props => [summary, matches, currentPage, lastPage, total];
}
