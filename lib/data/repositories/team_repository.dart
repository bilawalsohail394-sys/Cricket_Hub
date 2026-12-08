import 'package:sqflite/sqflite.dart';

import '../models/player.dart';
import '../models/team.dart';

class TeamRepository {
  const TeamRepository({required this.database});

  final Database database;

  Future<bool> nameExists(String name, {int? excludeTeamId}) async {
    final rows = await database.rawQuery(
      '''
      SELECT team_id FROM Teams
      WHERE lower(trim(team_name)) = ?
      ${excludeTeamId == null ? '' : 'AND team_id != ?'}
      LIMIT 1
      ''',
      excludeTeamId == null
          ? [name.trim().toLowerCase()]
          : [name.trim().toLowerCase(), excludeTeamId],
    );
    return rows.isNotEmpty;
  }

  Future<int> insert(Team team) async {
    if (await nameExists(team.teamName)) {
      throw ArgumentError('A team with this name already exists');
    }
    return database.insert('Teams', team.toMap()..remove('team_id'));
  }

  Future<Team?> getById(int teamId) async {
    final rows = await database.query(
      'Teams',
      where: 'team_id = ?',
      whereArgs: [teamId],
      limit: 1,
    );
    return rows.isEmpty ? null : Team.fromMap(rows.first);
  }

  Future<List<Team>> getAll() async {
    final rows = await database.query(
      'Teams',
      orderBy: 'team_name COLLATE NOCASE',
    );
    return rows.map(Team.fromMap).toList(growable: false);
  }

  Future<int> update(Team team) async {
    final teamId = team.teamId;
    if (teamId == null) {
      throw ArgumentError.value(teamId, 'team.teamId', 'Must not be null');
    }
    if (await nameExists(team.teamName, excludeTeamId: teamId)) {
      throw ArgumentError('A team with this name already exists');
    }
    return database.update(
      'Teams',
      team.toMap()..remove('team_id'),
      where: 'team_id = ?',
      whereArgs: [teamId],
    );
  }

  Future<int> delete(int teamId) async {
    final matchRows = await database.query(
      'Matches',
      where: 'team_a_id = ? OR team_b_id = ?',
      whereArgs: [teamId, teamId],
      limit: 1,
    );
    if (matchRows.isNotEmpty) {
      throw ArgumentError('This team is referenced by an existing match');
    }
    return database.transaction((transaction) async {
      await transaction.delete(
        'TeamPlayers',
        where: 'team_id = ?',
        whereArgs: [teamId],
      );
      return transaction.delete(
        'Teams',
        where: 'team_id = ?',
        whereArgs: [teamId],
      );
    });
  }

  Future<void> addPlayer(int teamId, int playerId) async {
    final existing = await database.query(
      'TeamPlayers',
      where: 'team_id = ? AND player_id = ?',
      whereArgs: [teamId, playerId],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      return;
    }
    await database.insert('TeamPlayers', {
      'team_id': teamId,
      'player_id': playerId,
    });
  }

  Future<int> saveTeam({
    required Team team,
    required List<int> playerIds,
  }) => database.transaction((transaction) async {
    final duplicateRows = await transaction.rawQuery(
      '''
      SELECT team_id FROM Teams
      WHERE lower(trim(team_name)) = ?
      ${team.teamId == null ? '' : 'AND team_id != ?'}
      LIMIT 1
      ''',
      team.teamId == null
          ? [team.teamName.trim().toLowerCase()]
          : [team.teamName.trim().toLowerCase(), team.teamId],
    );
    if (duplicateRows.isNotEmpty) {
      throw ArgumentError('A team with this name already exists');
    }

    final teamId = team.teamId ??
        await transaction.insert(
          'Teams',
          team.toMap()..remove('team_id'),
        );
    if (team.teamId != null) {
      await transaction.update(
        'Teams',
        team.toMap()..remove('team_id'),
        where: 'team_id = ?',
        whereArgs: [teamId],
      );
    }

    await transaction.delete(
      'TeamPlayers',
      where: 'team_id = ?',
      whereArgs: [teamId],
    );
    for (final playerId in playerIds.toSet()) {
      await transaction.insert('TeamPlayers', {
        'team_id': teamId,
        'player_id': playerId,
      });
    }
    return teamId;
  });

  Future<int> removePlayer(int teamId, int playerId) => database.delete(
    'TeamPlayers',
    where: 'team_id = ? AND player_id = ?',
    whereArgs: [teamId, playerId],
  );

  Future<List<Player>> playersOfTeam(int teamId) async {
    final rows = await database.rawQuery(
      '''
      SELECT Players.*
      FROM Players
      INNER JOIN TeamPlayers ON TeamPlayers.player_id = Players.player_id
      WHERE TeamPlayers.team_id = ?
      ORDER BY Players.name COLLATE NOCASE
      ''',
      [teamId],
    );
    return rows.map(Player.fromMap).toList(growable: false);
  }

  Future<List<Team>> teamsOfPlayer(int playerId) async {
    final rows = await database.rawQuery(
      '''
      SELECT Teams.*
      FROM Teams
      INNER JOIN TeamPlayers ON TeamPlayers.team_id = Teams.team_id
      WHERE TeamPlayers.player_id = ?
      ORDER BY Teams.team_name COLLATE NOCASE
      ''',
      [playerId],
    );
    return rows.map(Team.fromMap).toList(growable: false);
  }
}
