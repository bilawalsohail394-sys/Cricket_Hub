import 'package:sqflite/sqflite.dart';

import '../models/cricket_match.dart';
import '../models/match_squad.dart';

class MatchRepository {
  const MatchRepository({required this.database});

  final Database database;

  Future<int> insert(CricketMatch match) =>
      database.insert('Matches', match.toMap()..remove('match_id'));

  Future<CricketMatch?> getById(int matchId) async {
    final rows = await database.query(
      'Matches',
      where: 'match_id = ?',
      whereArgs: [matchId],
      limit: 1,
    );
    return rows.isEmpty ? null : CricketMatch.fromMap(rows.first);
  }

  Future<List<CricketMatch>> getAll() async {
    final rows = await database.query('Matches', orderBy: 'match_date DESC');
    return rows.map(CricketMatch.fromMap).toList(growable: false);
  }

  Future<int> update(CricketMatch match) {
    final matchId = match.matchId;
    if (matchId == null) {
      throw ArgumentError.value(matchId, 'match.matchId', 'Must not be null');
    }
    return database.update(
      'Matches',
      match.toMap()..remove('match_id'),
      where: 'match_id = ?',
      whereArgs: [matchId],
    );
  }

  Future<int> delete(int matchId) =>
      database.delete('Matches', where: 'match_id = ?', whereArgs: [matchId]);

  Future<void> addPlayerToSquad(MatchSquad squad) async {
    await database.insert('MatchSquads', squad.toMap());
  }

  Future<int> removePlayerFromSquad({
    required int matchId,
    required int teamId,
    required int playerId,
  }) => database.delete(
    'MatchSquads',
    where: 'match_id = ? AND team_id = ? AND player_id = ?',
    whereArgs: [matchId, teamId, playerId],
  );

  Future<List<MatchSquad>> squadsForMatch(int matchId) async {
    final rows = await database.query(
      'MatchSquads',
      where: 'match_id = ?',
      whereArgs: [matchId],
      orderBy: 'team_id, player_id',
    );
    return rows.map(MatchSquad.fromMap).toList(growable: false);
  }
}
