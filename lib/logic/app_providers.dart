import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:sqflite/sqflite.dart';

import '../data/repositories/delivery_repository.dart';
import '../data/repositories/match_repository.dart';
import '../data/repositories/player_repository.dart';
import '../data/repositories/team_repository.dart';
import '../data/models/player.dart';
import '../data/models/team.dart';
import '../data/models/cricket_match.dart';

class MatchSetupState {
  Team? teamA;
  Team? teamB;
  String? matchFormat;
  int overs = 20;
  String? tossWinnerSide;
  String? tossDecision;
  int? battingFirstTeamId;
  int? openingStrikerId;
  int? openingNonStrikerId;
  int? openingBowlerId;
  int currentStep = 0;
  final Set<int> teamAPlayerIds = <int>{};
  final Set<int> teamBPlayerIds = <int>{};

  void clearDependentSelections() {
    teamAPlayerIds.clear();
    teamBPlayerIds.clear();
    tossWinnerSide = null;
    tossDecision = null;
    battingFirstTeamId = null;
    openingStrikerId = null;
    openingNonStrikerId = null;
    openingBowlerId = null;
  }
}

class MatchProvider extends ChangeNotifier {
  MatchProvider({
    required this.matchRepository,
    required this.teamRepository,
  });

  final MatchRepository matchRepository;
  final TeamRepository teamRepository;
  final MatchSetupState setup = MatchSetupState();

  List<CricketMatch> matches = [];
  List<Team> eligibleTeams = [];
  final Map<int, Team> teamsById = <int, Team>{};
  final Map<int, List<Player>> teamSquads = <int, List<Player>>{};
  bool isLoading = false;
  bool isCreating = false;
  String? errorMessage;
  int? currentMatchId;

  static String? teamSelectionError(Team? teamA, Team? teamB, Map<int, int> squadSizes) {
    if (teamA == null || teamB == null) return 'Select both teams';
    if (teamA.teamId == teamB.teamId) return 'Team A and Team B must be different';
    final teamAId = teamA.teamId;
    final teamBId = teamB.teamId;
    if (teamAId == null ||
        teamBId == null ||
        (squadSizes[teamAId] ?? 0) < 2 ||
        (squadSizes[teamBId] ?? 0) < 2) {
      return 'Both teams need at least two assigned players';
    }
    return null;
  }

  static bool isValidCustomOvers(String value) {
    final overs = int.tryParse(value);
    return overs != null && overs >= 1 && overs <= 20;
  }

  static String? squadSelectionError(
    Set<int> teamA,
    Set<int> teamB,
  ) {
    if (teamA.length < 2 || teamB.length < 2) {
      return 'Each team needs at least two players';
    }
    if (teamA.length > 11 || teamB.length > 11) {
      return 'A playing squad cannot have more than eleven players';
    }
    if (teamA.length != teamB.length) {
      return 'Both playing squads must have equal sizes';
    }
    if (teamA.intersection(teamB).isNotEmpty) {
      return 'A player cannot represent both teams';
    }
    return null;
  }

  static bool isValidOpeningLineup({
    required int? strikerId,
    required int? nonStrikerId,
    required int? bowlerId,
    required Set<int> battingSquad,
    required Set<int> bowlingSquad,
  }) =>
      strikerId != null &&
      nonStrikerId != null &&
      bowlerId != null &&
      strikerId != nonStrikerId &&
      battingSquad.contains(strikerId) &&
      battingSquad.contains(nonStrikerId) &&
      bowlingSquad.contains(bowlerId);

  Future<void> loadMatches() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      matches = await matchRepository.getAll();
      await loadEligibleTeams();
    } catch (error) {
      errorMessage = error.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadEligibleTeams() async {
    final teams = await teamRepository.getAll();
    final eligible = <Team>[];
    teamsById.clear();
    for (final team in teams) {
      final teamId = team.teamId;
      if (teamId == null) continue;
      teamsById[teamId] = team;
      final squad = await teamRepository.playersOfTeam(teamId);
      teamSquads[teamId] = squad;
      if (squad.length >= 2) eligible.add(team);
    }
    eligibleTeams = eligible;
  }

  Future<void> loadTeamSquad(int teamId) async {
    teamSquads[teamId] = await teamRepository.playersOfTeam(teamId);
    notifyListeners();
  }

  void selectTeamA(Team? team) {
    if (setup.teamA?.teamId != team?.teamId) {
      setup.teamA = team;
      setup.teamAPlayerIds.clear();
      setup.tossWinnerSide = null;
      setup.tossDecision = null;
      setup.battingFirstTeamId = null;
      setup.openingStrikerId = null;
      setup.openingNonStrikerId = null;
      setup.openingBowlerId = null;
      notifyListeners();
    }
  }

  void selectTeamB(Team? team) {
    if (setup.teamB?.teamId != team?.teamId) {
      setup.teamB = team;
      setup.teamBPlayerIds.clear();
      setup.tossWinnerSide = null;
      setup.tossDecision = null;
      setup.battingFirstTeamId = null;
      setup.openingStrikerId = null;
      setup.openingNonStrikerId = null;
      setup.openingBowlerId = null;
      notifyListeners();
    }
  }

  void selectFormat(String format, {int? customOvers}) {
    setup.matchFormat = format;
    setup.overs = format == 'T10'
        ? 10
        : format == 'T20'
        ? 20
        : (customOvers ?? setup.overs);
    notifyListeners();
  }

  void setCustomOvers(String value) {
    final overs = int.tryParse(value);
    if (overs != null) setup.overs = overs;
    notifyListeners();
  }

  void toggleTeamAPlayer(int playerId) {
    if (setup.teamAPlayerIds.contains(playerId)) {
      setup.teamAPlayerIds.remove(playerId);
    } else if (setup.teamAPlayerIds.length < 11 &&
        !setup.teamBPlayerIds.contains(playerId)) {
      setup.teamAPlayerIds.add(playerId);
    }
    notifyListeners();
  }

  void toggleTeamBPlayer(int playerId) {
    if (setup.teamBPlayerIds.contains(playerId)) {
      setup.teamBPlayerIds.remove(playerId);
    } else if (setup.teamBPlayerIds.length < 11 &&
        !setup.teamAPlayerIds.contains(playerId)) {
      setup.teamBPlayerIds.add(playerId);
    }
    notifyListeners();
  }

  void setStep(int step) {
    setup.currentStep = step;
    notifyListeners();
  }

  void setError(String? message) {
    errorMessage = message;
    notifyListeners();
  }

  void clearSquad(int teamIndex) {
    if (teamIndex == 0) {
      setup.teamAPlayerIds.clear();
    } else {
      setup.teamBPlayerIds.clear();
    }
    notifyListeners();
  }

  void setToss(String side, String? decision) {
    setup.tossWinnerSide = side;
    setup.tossDecision = decision;
    final teamAId = setup.teamA?.teamId;
    final teamBId = setup.teamB?.teamId;
    if (decision != null && teamAId != null && teamBId != null) {
      final teamABats = (side == 'A' && decision == 'bat') ||
          (side == 'B' && decision == 'bowl');
      setup.battingFirstTeamId = teamABats ? teamAId : teamBId;
    } else {
      setup.battingFirstTeamId = null;
    }
    notifyListeners();
  }

  void setTossDecision(String decision) {
    setup.tossDecision = decision;
    if (setup.tossWinnerSide != null) {
      setToss(setup.tossWinnerSide!, decision);
    } else {
      notifyListeners();
    }
  }

  void setOpeningStriker(int? id) {
    setup.openingStrikerId = id;
    notifyListeners();
  }

  void setOpeningNonStriker(int? id) {
    setup.openingNonStrikerId = id;
    notifyListeners();
  }

  void setOpeningBowler(int? id) {
    setup.openingBowlerId = id;
    notifyListeners();
  }

  void resetSetup() {
    setup.teamA = null;
    setup.teamB = null;
    setup.matchFormat = null;
    setup.overs = 20;
    setup.currentStep = 0;
    setup.clearDependentSelections();
    currentMatchId = null;
    errorMessage = null;
    notifyListeners();
  }

  Future<int?> createMatch() async {
    if (isCreating) return null;
    if (currentMatchId != null) return currentMatchId;
    final teamAId = setup.teamA?.teamId;
    final teamBId = setup.teamB?.teamId;
    if (teamAId == null || teamBId == null) return null;
    isCreating = true;
    errorMessage = null;
    notifyListeners();
    try {
      final matchId = await matchRepository.createMatchWithSquads(
        match: CricketMatch(
          teamAId: teamAId,
          teamBId: teamBId,
          overs: setup.overs,
          tossWinner: setup.tossWinnerSide == 'A' ? teamAId : teamBId,
          tossDecision: setup.tossDecision,
          battingFirst: setup.battingFirstTeamId,
          matchDate: DateTime.now(),
          status: 'in_progress',
        ),
        teamAPlayerIds: setup.teamAPlayerIds.toList(),
        teamBPlayerIds: setup.teamBPlayerIds.toList(),
      );
      currentMatchId = matchId;
      await loadMatches();
      return matchId;
    } catch (error) {
      errorMessage = error.toString();
      return null;
    } finally {
      isCreating = false;
      notifyListeners();
    }
  }

  Future<bool> saveOpeningLineup() async {
    final matchId = currentMatchId;
    final strikerId = setup.openingStrikerId;
    final nonStrikerId = setup.openingNonStrikerId;
    final bowlerId = setup.openingBowlerId;
    if (matchId == null || strikerId == null || nonStrikerId == null || bowlerId == null) {
      errorMessage = 'Complete the opening lineup';
      notifyListeners();
      return false;
    }
    try {
      await matchRepository.saveOpeningLineup(
        matchId: matchId,
        strikerId: strikerId,
        nonStrikerId: nonStrikerId,
        bowlerId: bowlerId,
      );
      await loadMatches();
      return true;
    } catch (error) {
      errorMessage = error.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> resumeMatch(CricketMatch match) async {
    currentMatchId = match.matchId;
    final teamA = await teamRepository.getById(match.teamAId);
    final teamB = await teamRepository.getById(match.teamBId);
    final squads = await matchRepository.squadsForMatch(match.matchId!);
    setup.teamA = teamA;
    setup.teamB = teamB;
    setup.overs = match.overs;
    setup.matchFormat = match.overs == 10 ? 'T10' : match.overs == 20 ? 'T20' : 'Custom';
    setup.tossWinnerSide = match.tossWinner == match.teamAId ? 'A' : 'B';
    setup.tossDecision = match.tossDecision;
    setup.battingFirstTeamId = match.battingFirst;
    setup.teamAPlayerIds
      ..clear()
      ..addAll(squads.where((s) => s.teamId == match.teamAId).map((s) => s.playerId));
    setup.teamBPlayerIds
      ..clear()
      ..addAll(squads.where((s) => s.teamId == match.teamBId).map((s) => s.playerId));
    setup.openingStrikerId = match.openingStrikerId;
    setup.openingNonStrikerId = match.openingNonStrikerId;
    setup.openingBowlerId = match.openingBowlerId;
    for (final teamId in [match.teamAId, match.teamBId]) {
      await loadTeamSquad(teamId);
    }
    notifyListeners();
  }
}

class PlayerProvider extends ChangeNotifier {
  PlayerProvider(this.repository);

  final PlayerRepository repository;
  List<Player> players = [];
  bool isLoading = false;
  String? errorMessage;
  String searchQuery = '';
  String roleFilter = 'All';

  Future<void> loadPlayers() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      players = await repository.searchAndFilter(
        query: searchQuery,
        role: roleFilter,
      );
    } catch (error) {
      errorMessage = error.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void setSearch(String value) {
    searchQuery = value;
    loadPlayers();
  }

  void setRoleFilter(String value) {
    roleFilter = value;
    loadPlayers();
  }

  Future<int> addPlayer(Player player) async {
    final id = await repository.insert(player);
    await loadPlayers();
    return id;
  }

  Future<void> updatePlayer(Player player) async {
    await repository.update(player);
    await loadPlayers();
  }

  Future<void> deletePlayer(int playerId) async {
    await repository.delete(playerId);
    await loadPlayers();
  }
}

class TeamProvider extends ChangeNotifier {
  TeamProvider(this.repository);

  final TeamRepository repository;
  List<Team> teams = [];
  List<Player> squad = [];
  bool isLoading = false;
  String? errorMessage;
  String searchQuery = '';

  Future<void> loadTeams() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      teams = await repository.getAll();
      if (searchQuery.trim().isNotEmpty) {
        final query = searchQuery.trim().toLowerCase();
        teams = teams
            .where((team) => team.teamName.toLowerCase().contains(query))
            .toList(growable: false);
      }
    } catch (error) {
      errorMessage = error.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void setSearch(String value) {
    searchQuery = value;
    loadTeams();
  }

  Future<void> loadSquad(int teamId) async {
    squad = await repository.playersOfTeam(teamId);
    notifyListeners();
  }

  Future<int> saveTeam({
    required Team team,
    required List<int> playerIds,
  }) async {
    final id = await repository.saveTeam(team: team, playerIds: playerIds);
    await loadTeams();
    return id;
  }

  Future<void> deleteTeam(int teamId) async {
    await repository.delete(teamId);
    await loadTeams();
  }

  Future<void> addPlayer(int teamId, int playerId) async {
    await repository.addPlayer(teamId, playerId);
    await loadSquad(teamId);
  }

  Future<void> removePlayer(int teamId, int playerId) async {
    await repository.removePlayer(teamId, playerId);
    await loadSquad(teamId);
  }
}

class AppProviders extends StatelessWidget {
  const AppProviders({required this.database, required this.child, super.key});

  final Database database;
  final Widget child;

  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: <SingleChildWidget>[
      Provider<Database>.value(value: database),
      Provider<PlayerRepository>(
        create: (_) => PlayerRepository(database: database),
      ),
      Provider<TeamRepository>(
        create: (_) => TeamRepository(database: database),
      ),
      Provider<MatchRepository>(
        create: (_) => MatchRepository(database: database),
      ),
      Provider<DeliveryRepository>(
        create: (_) => DeliveryRepository(database: database),
      ),
      ChangeNotifierProvider<PlayerProvider>(
        create: (context) => PlayerProvider(
          context.read<PlayerRepository>(),
        )..loadPlayers(),
      ),
      ChangeNotifierProvider<TeamProvider>(
        create: (context) => TeamProvider(
          context.read<TeamRepository>(),
        )..loadTeams(),
      ),
      ChangeNotifierProvider<MatchProvider>(
        create: (context) => MatchProvider(
          matchRepository: context.read<MatchRepository>(),
          teamRepository: context.read<TeamRepository>(),
        )..loadMatches(),
      ),
    ],
    child: child,
  );
}
