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
    ],
    child: child,
  );
}
