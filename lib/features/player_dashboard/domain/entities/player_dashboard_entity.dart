import 'package:equatable/equatable.dart';

class PlayerDashboardEntity extends Equatable {
  const PlayerDashboardEntity({
    required this.kpis,
    this.nextMatch,
    this.joinedTournaments = const [],
    this.squads = const [],
    this.recentApplications = const [],
    this.gameProfiles = const [],
  });

  final DashboardKpisEntity kpis;
  final DashboardNextMatchEntity? nextMatch;
  final List<DashboardJoinedTournamentEntity> joinedTournaments;
  final List<DashboardSquadEntity> squads;
  final List<DashboardApplicationEntity> recentApplications;
  final List<DashboardGameProfileEntity> gameProfiles;

  bool get isEmpty =>
      nextMatch == null &&
      joinedTournaments.isEmpty &&
      squads.isEmpty &&
      recentApplications.isEmpty &&
      gameProfiles.isEmpty;

  @override
  List<Object?> get props => [
        kpis,
        nextMatch,
        joinedTournaments,
        squads,
        recentApplications,
        gameProfiles,
      ];
}

class DashboardKpisEntity extends Equatable {
  const DashboardKpisEntity({
    this.activeTournaments = 0,
    this.matchesPlayed = 0,
    this.totalKills = 0,
    this.totalDamage = 0,
    this.avgFinish,
    this.pendingApplications = 0,
    this.approvedApplications = 0,
  });

  final int activeTournaments;
  final int matchesPlayed;
  final int totalKills;
  final int totalDamage;
  final double? avgFinish;
  final int pendingApplications;
  final int approvedApplications;

  @override
  List<Object?> get props => [
        activeTournaments,
        matchesPlayed,
        totalKills,
        totalDamage,
        avgFinish,
        pendingApplications,
        approvedApplications,
      ];
}

class DashboardRoomAccessEntity extends Equatable {
  const DashboardRoomAccessEntity({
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

class DashboardNextMatchEntity extends Equatable {
  const DashboardNextMatchEntity({
    this.id,
    this.name,
    this.matchNumber,
    this.map,
    this.status,
    this.scheduledAt,
    this.scheduledLabel,
    this.relativeTime,
    this.lobbyGroup,
    this.roundName,
    this.stageName,
    this.teamsCount = 0,
    this.teamId,
    this.teamName,
    this.teamShortName,
    this.assignedSlot,
    this.assignedLane,
    required this.roomAccess,
    this.tournamentId,
    this.tournamentName,
    this.tournamentGame,
    this.tournamentMode,
  });

  final int? id;
  final String? name;
  final int? matchNumber;
  final String? map;
  final String? status;
  final String? scheduledAt;
  final String? scheduledLabel;
  final String? relativeTime;
  final String? lobbyGroup;
  final String? roundName;
  final String? stageName;
  final int teamsCount;
  final int? teamId;
  final String? teamName;
  final String? teamShortName;
  final String? assignedSlot;
  final String? assignedLane;
  final DashboardRoomAccessEntity roomAccess;
  final int? tournamentId;
  final String? tournamentName;
  final String? tournamentGame;
  final String? tournamentMode;

  @override
  List<Object?> get props => [
        id,
        name,
        matchNumber,
        map,
        status,
        scheduledAt,
        scheduledLabel,
        relativeTime,
        lobbyGroup,
        roundName,
        stageName,
        teamsCount,
        teamId,
        teamName,
        teamShortName,
        assignedSlot,
        assignedLane,
        roomAccess,
        tournamentId,
        tournamentName,
        tournamentGame,
        tournamentMode,
      ];
}

class DashboardStandingEntity extends Equatable {
  const DashboardStandingEntity({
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

class DashboardJoinedTournamentEntity extends Equatable {
  const DashboardJoinedTournamentEntity({
    this.id,
    this.name,
    this.slug,
    this.game,
    this.mode,
    this.status,
    this.statusLabel,
    this.teamId,
    this.teamName,
    this.teamShortName,
    this.entryStatus,
    this.checkInEnabled = false,
    this.isCheckedIn = false,
    this.canCheckIn = false,
    this.startDate,
    this.standing,
  });

  final int? id;
  final String? name;
  final String? slug;
  final String? game;
  final String? mode;
  final String? status;
  final String? statusLabel;
  final int? teamId;
  final String? teamName;
  final String? teamShortName;
  final String? entryStatus;
  final bool checkInEnabled;
  final bool isCheckedIn;
  final bool canCheckIn;
  final String? startDate;
  final DashboardStandingEntity? standing;

  @override
  List<Object?> get props => [
        id,
        name,
        slug,
        game,
        mode,
        status,
        statusLabel,
        teamId,
        teamName,
        teamShortName,
        entryStatus,
        checkInEnabled,
        isCheckedIn,
        canCheckIn,
        startDate,
        standing,
      ];
}

class DashboardSquadMemberEntity extends Equatable {
  const DashboardSquadMemberEntity({
    this.id,
    this.name,
    this.gameUid,
    this.role,
    this.status,
    this.isCurrentUser = false,
  });

  final int? id;
  final String? name;
  final String? gameUid;
  final String? role;
  final String? status;
  final bool isCurrentUser;

  @override
  List<Object?> get props => [id, name, gameUid, role, status, isCurrentUser];
}

class DashboardSquadEntity extends Equatable {
  const DashboardSquadEntity({
    this.id,
    this.name,
    this.shortName,
    this.country,
    this.myRole,
    this.myIgn,
    this.myGameUid,
    this.members = const [],
  });

  final int? id;
  final String? name;
  final String? shortName;
  final String? country;
  final String? myRole;
  final String? myIgn;
  final String? myGameUid;
  final List<DashboardSquadMemberEntity> members;

  @override
  List<Object?> get props => [
        id,
        name,
        shortName,
        country,
        myRole,
        myIgn,
        myGameUid,
        members,
      ];
}

class DashboardApplicationEntity extends Equatable {
  const DashboardApplicationEntity({
    this.id,
    this.referenceCode,
    this.teamName,
    this.shortName,
    this.country,
    this.captainName,
    this.status,
    this.statusLabel,
    this.rejectionReason,
    this.submittedAt,
    this.isRegistrationOpen = false,
    this.playerCount = 0,
    this.approvedTeamName,
    this.tournamentId,
    this.tournamentName,
    this.tournamentGame,
    this.tournamentMode,
    this.tournamentStatus,
  });

  final int? id;
  final String? referenceCode;
  final String? teamName;
  final String? shortName;
  final String? country;
  final String? captainName;
  final String? status;
  final String? statusLabel;
  final String? rejectionReason;
  final String? submittedAt;
  final bool isRegistrationOpen;
  final int playerCount;
  final String? approvedTeamName;
  final int? tournamentId;
  final String? tournamentName;
  final String? tournamentGame;
  final String? tournamentMode;
  final String? tournamentStatus;

  @override
  List<Object?> get props => [
        id,
        referenceCode,
        teamName,
        shortName,
        country,
        captainName,
        status,
        statusLabel,
        rejectionReason,
        submittedAt,
        isRegistrationOpen,
        playerCount,
        approvedTeamName,
        tournamentId,
        tournamentName,
        tournamentGame,
        tournamentMode,
        tournamentStatus,
      ];
}

class DashboardGameProfileEntity extends Equatable {
  const DashboardGameProfileEntity({
    this.id,
    this.gameId,
    this.gameName,
    this.gameSlug,
    this.inGameName,
    this.gameUid,
    this.preferredRole,
    this.updatedAt,
  });

  final int? id;
  final int? gameId;
  final String? gameName;
  final String? gameSlug;
  final String? inGameName;
  final String? gameUid;
  final String? preferredRole;
  final String? updatedAt;

  @override
  List<Object?> get props => [
        id,
        gameId,
        gameName,
        gameSlug,
        inGameName,
        gameUid,
        preferredRole,
        updatedAt,
      ];
}
