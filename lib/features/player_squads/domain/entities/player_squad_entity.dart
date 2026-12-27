import 'package:equatable/equatable.dart';

class SquadGameOptionEntity extends Equatable {
  const SquadGameOptionEntity({
    required this.id,
    required this.name,
    this.slug,
  });

  final int id;
  final String name;
  final String? slug;

  @override
  List<Object?> get props => [id, name, slug];
}

class SquadRoleOptionEntity extends Equatable {
  const SquadRoleOptionEntity({
    required this.value,
    required this.label,
  });

  final String value;
  final String label;

  @override
  List<Object?> get props => [value, label];
}

class SquadGameProfileEntity extends Equatable {
  const SquadGameProfileEntity({
    required this.id,
    required this.gameId,
    required this.gameName,
    this.gameSlug,
    required this.inGameName,
    required this.gameUid,
    required this.preferredRole,
    this.updatedAt,
  });

  final int id;
  final int gameId;
  final String gameName;
  final String? gameSlug;
  final String inGameName;
  final String gameUid;
  final String preferredRole;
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

class SquadTeamTournamentEntity extends Equatable {
  const SquadTeamTournamentEntity({
    required this.id,
    required this.name,
    this.slug,
    this.game,
    this.status,
    this.registrationStatus,
  });

  final int id;
  final String name;
  final String? slug;
  final String? game;
  final String? status;
  final String? registrationStatus;

  @override
  List<Object?> get props =>
      [id, name, slug, game, status, registrationStatus];
}

class SquadTeamMemberEntity extends Equatable {
  const SquadTeamMemberEntity({
    required this.id,
    this.userId,
    this.username,
    required this.name,
    this.gameUid,
    this.role,
    this.status,
    this.isLinked = false,
    this.isCurrentUser = false,
    this.claimToken,
  });

  final int id;
  final int? userId;
  final String? username;
  final String name;
  final String? gameUid;
  final String? role;
  final String? status;
  final bool isLinked;
  final bool isCurrentUser;
  final String? claimToken;

  @override
  List<Object?> get props => [
        id,
        userId,
        username,
        name,
        gameUid,
        role,
        status,
        isLinked,
        isCurrentUser,
        claimToken,
      ];
}

class SquadTeamEntity extends Equatable {
  const SquadTeamEntity({
    required this.id,
    required this.name,
    this.shortName,
    this.country,
    this.isOwner = false,
    this.canManageInvites = false,
    this.myRole,
    this.memberCount = 0,
    this.linkedMemberCount = 0,
    this.tournaments = const [],
    this.members = const [],
  });

  final int id;
  final String name;
  final String? shortName;
  final String? country;
  final bool isOwner;
  final bool canManageInvites;
  final String? myRole;
  final int memberCount;
  final int linkedMemberCount;
  final List<SquadTeamTournamentEntity> tournaments;
  final List<SquadTeamMemberEntity> members;

  @override
  List<Object?> get props => [
        id,
        name,
        shortName,
        country,
        isOwner,
        canManageInvites,
        myRole,
        memberCount,
        linkedMemberCount,
        tournaments,
        members,
      ];
}

class SquadPresetPlayerEntity extends Equatable {
  const SquadPresetPlayerEntity({
    this.userId,
    this.username,
    required this.name,
    required this.gameUid,
    this.role = 'fragger',
    this.country,
  });

  final int? userId;
  final String? username;
  final String name;
  final String gameUid;
  final String role;
  final String? country;

  Map<String, dynamic> toPayload() => {
        if (userId != null && userId! > 0) 'user_id': userId,
        'name': name.trim(),
        'game_uid': gameUid.trim(),
        'role': role.trim().toLowerCase(),
        if (country != null && country!.trim().isNotEmpty)
          'country': country!.trim().toUpperCase(),
      };

  @override
  List<Object?> get props => [userId, username, name, gameUid, role, country];
}

class SquadPresetEntity extends Equatable {
  const SquadPresetEntity({
    required this.id,
    required this.name,
    this.shortName,
    this.country,
    this.captainName,
    this.captainEmail,
    this.captainPhone,
    this.gameId,
    this.gameName,
    this.isDefault = false,
    this.players = const [],
    this.playersCount = 0,
    this.updatedAt,
  });

  final int id;
  final String name;
  final String? shortName;
  final String? country;
  final String? captainName;
  final String? captainEmail;
  final String? captainPhone;
  final int? gameId;
  final String? gameName;
  final bool isDefault;
  final List<SquadPresetPlayerEntity> players;
  final int playersCount;
  final String? updatedAt;

  @override
  List<Object?> get props => [
        id,
        name,
        shortName,
        country,
        captainName,
        captainEmail,
        captainPhone,
        gameId,
        gameName,
        isDefault,
        players,
        playersCount,
        updatedAt,
      ];
}

class SearchedPlayerGameProfileEntity extends Equatable {
  const SearchedPlayerGameProfileEntity({
    required this.gameId,
    this.gameName,
    this.inGameName,
    this.gameUid,
    this.preferredRole,
  });

  final int gameId;
  final String? gameName;
  final String? inGameName;
  final String? gameUid;
  final String? preferredRole;

  @override
  List<Object?> get props => [
        gameId,
        gameName,
        inGameName,
        gameUid,
        preferredRole,
      ];
}

class SearchedPlayerEntity extends Equatable {
  const SearchedPlayerEntity({
    required this.id,
    required this.name,
    required this.username,
    this.email,
    this.avatar,
    this.gameProfiles = const [],
  });

  final int id;
  final String name;
  final String username;
  final String? email;
  final String? avatar;
  final List<SearchedPlayerGameProfileEntity> gameProfiles;

  SearchedPlayerGameProfileEntity? profileForGame(int? gameId) {
    if (gameProfiles.isEmpty) return null;
    if (gameId != null && gameId > 0) {
      for (final p in gameProfiles) {
        if (p.gameId == gameId) return p;
      }
    }
    return gameProfiles.first;
  }

  @override
  List<Object?> get props => [id, name, username, email, avatar, gameProfiles];
}

class PlayerSquadsOverviewEntity extends Equatable {
  const PlayerSquadsOverviewEntity({
    this.teams = const [],
    this.presets = const [],
    this.games = const [],
    this.playerRoles = const [],
    this.maxPresets = 5,
    this.gameProfiles = const [],
  });

  final List<SquadTeamEntity> teams;
  final List<SquadPresetEntity> presets;
  final List<SquadGameOptionEntity> games;
  final List<SquadRoleOptionEntity> playerRoles;
  final int maxPresets;
  final List<SquadGameProfileEntity> gameProfiles;

  @override
  List<Object?> get props => [
        teams,
        presets,
        games,
        playerRoles,
        maxPresets,
        gameProfiles,
      ];
}
