import '../entities/tournament_entity.dart';
import '../repositories/tournament_repository.dart';

class CreateTournamentUseCase {
  CreateTournamentUseCase(this._repository);

  final TournamentRepository _repository;

  Future<TournamentEntity> call({
    int? gameId,
    required String name,
    required String mode,
    required String tournamentType,
    required int maxTeams,
    required int maxPlayersPerTeam,
    required String startDate,
    required String endDate,
    String? description,
    String? whatsappNumber,
    String? registrationStart,
    String? registrationEnd,
    bool checkInEnabled = false,
    bool allowSubstitute = false,
    bool autoQualify = false,
    String? leaderboardType,
    String? rules,
    String? status,
  }) =>
      _repository.createTournament(
        gameId: gameId,
        name: name,
        mode: mode,
        tournamentType: tournamentType,
        maxTeams: maxTeams,
        maxPlayersPerTeam: maxPlayersPerTeam,
        startDate: startDate,
        endDate: endDate,
        description: description,
        whatsappNumber: whatsappNumber,
        registrationStart: registrationStart,
        registrationEnd: registrationEnd,
        checkInEnabled: checkInEnabled,
        allowSubstitute: allowSubstitute,
        autoQualify: autoQualify,
        leaderboardType: leaderboardType,
        rules: rules,
        status: status,
      );
}
