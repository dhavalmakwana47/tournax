import 'package:equatable/equatable.dart';

class ParticipationCountsEntity extends Equatable {
  const ParticipationCountsEntity({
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

class ParticipationPlayerEntity extends Equatable {
  const ParticipationPlayerEntity({
    this.userId,
    this.username,
    required this.name,
    this.gameUid,
    this.role = 'fragger',
    this.country,
  });

  final int? userId;
  final String? username;
  final String name;
  final String? gameUid;
  final String role;
  final String? country;

  Map<String, dynamic> toPayload() => {
        if (userId != null && userId! > 0) 'user_id': userId,
        'name': name.trim(),
        if (gameUid != null && gameUid!.trim().isNotEmpty)
          'game_uid': gameUid!.trim(),
        'role': role.trim().toLowerCase(),
        if (country != null && country!.trim().isNotEmpty)
          'country': country!.trim().toUpperCase(),
      };

  @override
  List<Object?> get props => [userId, username, name, gameUid, role, country];
}

class ParticipationRequestEntity extends Equatable {
  const ParticipationRequestEntity({
    this.id,
    required this.referenceCode,
    required this.teamName,
    this.shortName,
    this.country,
    this.captainName,
    this.captainEmail,
    this.players = const [],
    this.playerCount = 0,
    required this.status,
    this.statusLabel,
    this.rejectionReason,
    this.reviewedAt,
    this.submittedAt,
    this.isRegistrationOpen = false,
    this.approvedTeamId,
    this.approvedTeamName,
    this.tournamentId,
    this.tournamentName,
    this.tournamentSlug,
    this.tournamentGame,
    this.tournamentMode,
    this.tournamentStatus,
  });

  final int? id;
  final String referenceCode;
  final String teamName;
  final String? shortName;
  final String? country;
  final String? captainName;
  final String? captainEmail;
  final List<ParticipationPlayerEntity> players;
  final int playerCount;
  final String status;
  final String? statusLabel;
  final String? rejectionReason;
  final String? reviewedAt;
  final String? submittedAt;
  final bool isRegistrationOpen;
  final int? approvedTeamId;
  final String? approvedTeamName;
  final int? tournamentId;
  final String? tournamentName;
  final String? tournamentSlug;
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
        captainEmail,
        players,
        playerCount,
        status,
        statusLabel,
        rejectionReason,
        reviewedAt,
        submittedAt,
        isRegistrationOpen,
        approvedTeamId,
        approvedTeamName,
        tournamentId,
        tournamentName,
        tournamentSlug,
        tournamentGame,
        tournamentMode,
        tournamentStatus,
      ];
}

class ParticipationTrackerEntity extends Equatable {
  const ParticipationTrackerEntity({
    this.counts = const ParticipationCountsEntity(),
    this.requests = const [],
    this.currentPage = 1,
    this.lastPage = 1,
    this.total = 0,
  });

  final ParticipationCountsEntity counts;
  final List<ParticipationRequestEntity> requests;
  final int currentPage;
  final int lastPage;
  final int total;

  bool get hasMore => currentPage < lastPage;

  @override
  List<Object?> get props => [counts, requests, currentPage, lastPage, total];
}

class RegistrationSummaryEntity extends Equatable {
  const RegistrationSummaryEntity({
    required this.state,
    this.isOpen = false,
    this.publicLabel,
    this.formEnabled = false,
    this.hasWindow = false,
    this.registrationStart,
    this.registrationEnd,
    this.maxTeams = 0,
    this.joinedTeamsCount = 0,
    this.remainingSlots = 0,
    this.maxPlayersPerTeam = 4,
    this.allowSubstitute = false,
  });

  final String state;
  final bool isOpen;
  final String? publicLabel;
  final bool formEnabled;
  final bool hasWindow;
  final String? registrationStart;
  final String? registrationEnd;
  final int maxTeams;
  final int joinedTeamsCount;
  final int remainingSlots;
  final int maxPlayersPerTeam;
  final bool allowSubstitute;

  @override
  List<Object?> get props => [
        state,
        isOpen,
        publicLabel,
        formEnabled,
        hasWindow,
        registrationStart,
        registrationEnd,
        maxTeams,
        joinedTeamsCount,
        remainingSlots,
        maxPlayersPerTeam,
        allowSubstitute,
      ];
}

class PlayerRoleOptionEntity extends Equatable {
  const PlayerRoleOptionEntity({required this.value, required this.label});

  final String value;
  final String label;

  @override
  List<Object?> get props => [value, label];
}

class SavedLineupOptionEntity extends Equatable {
  const SavedLineupOptionEntity({
    required this.key,
    required this.label,
    required this.teamName,
    this.shortName,
    this.country,
    this.captainName,
    this.captainEmail,
    this.captainPhone,
    this.isDefault = false,
    this.players = const [],
  });

  final String key;
  final String label;
  final String teamName;
  final String? shortName;
  final String? country;
  final String? captainName;
  final String? captainEmail;
  final String? captainPhone;
  final bool isDefault;
  final List<ParticipationPlayerEntity> players;

  @override
  List<Object?> get props => [
        key,
        label,
        teamName,
        shortName,
        country,
        captainName,
        captainEmail,
        captainPhone,
        isDefault,
        players,
      ];
}

class DefaultGameProfileEntity extends Equatable {
  const DefaultGameProfileEntity({
    this.inGameName,
    this.gameUid,
    this.preferredRole,
  });

  final String? inGameName;
  final String? gameUid;
  final String? preferredRole;

  @override
  List<Object?> get props => [inGameName, gameUid, preferredRole];
}

class RegistrationFormEntity extends Equatable {
  const RegistrationFormEntity({
    required this.tournamentId,
    required this.tournamentName,
    this.tournamentSlug,
    this.whatsappNumber,
    this.gameId,
    this.game,
    this.mode,
    this.status,
    this.maxTeams = 0,
    this.maxPlayersPerTeam = 4,
    required this.summary,
    this.playerRoles = const [],
    this.savedLineups = const [],
    this.defaultGameProfile,
  });

  final int tournamentId;
  final String tournamentName;
  final String? tournamentSlug;
  final String? whatsappNumber;
  final int? gameId;
  final String? game;
  final String? mode;
  final String? status;
  final int maxTeams;
  final int maxPlayersPerTeam;
  final RegistrationSummaryEntity summary;
  final List<PlayerRoleOptionEntity> playerRoles;
  final List<SavedLineupOptionEntity> savedLineups;
  final DefaultGameProfileEntity? defaultGameProfile;

  @override
  List<Object?> get props => [
        tournamentId,
        tournamentName,
        tournamentSlug,
        whatsappNumber,
        gameId,
        game,
        mode,
        status,
        maxTeams,
        maxPlayersPerTeam,
        summary,
        playerRoles,
        savedLineups,
        defaultGameProfile,
      ];
}

class ParticipationLookupResultEntity extends Equatable {
  const ParticipationLookupResultEntity({
    required this.found,
    required this.query,
    this.request,
  });

  final bool found;
  final String query;
  final ParticipationRequestEntity? request;

  @override
  List<Object?> get props => [found, query, request];
}
