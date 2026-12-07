import 'package:sqflite/sqflite.dart';

import '../models/player.dart';
import '../models/team.dart';

class TeamRepository {
  const TeamRepository({required this.database});

  final Database database;

  Future<int> insert(Team team) =>
      database.insert('Teams', team.toMap()..remove('team_id'));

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

  Future<int> update(Team team) {
    final teamId = team.teamId;
    if (teamId == null) {
      throw ArgumentError.value(teamId, 'team.teamId', 'Must not be null');
    }
    return database.update(
      'Teams',
      team.toMap()..remove('team_id'),
      where: 'team_id = ?',
      whereArgs: [teamId],
    );
  }

  Future<int> delete(int teamId) =>
      database.delete('Teams', where: 'team_id = ?', whereArgs: [teamId]);

  Future<void> addPlayer(int teamId, int playerId) async {
    await database.insert('TeamPlayers', {
      'team_id': teamId,
      'player_id': playerId,
    });
  }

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
}
