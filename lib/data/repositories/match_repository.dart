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

  Future<int> createMatchWithSquads({
    required CricketMatch match,
    required List<int> teamAPlayerIds,
    required List<int> teamBPlayerIds,
  }) => database.transaction((transaction) async {
    final teamA = match.teamAId;
    final teamB = match.teamBId;
    if (teamA == teamB) {
      throw ArgumentError('Team A and Team B must be different');
    }
    if (teamAPlayerIds.length < 2 ||
        teamAPlayerIds.length > 11 ||
        teamBPlayerIds.length < 2 ||
        teamBPlayerIds.length > 11 ||
        teamAPlayerIds.length != teamBPlayerIds.length) {
      throw ArgumentError('Both playing squads must contain 2 to 11 players and be equal');
    }
    if (teamAPlayerIds.toSet().length != teamAPlayerIds.length ||
        teamBPlayerIds.toSet().length != teamBPlayerIds.length ||
        teamAPlayerIds.toSet().intersection(teamBPlayerIds.toSet()).isNotEmpty) {
      throw ArgumentError('Playing squads contain duplicate or shared players');
    }

    final matchId = await transaction.insert(
      'Matches',
      match.toMap()..remove('match_id'),
    );
    for (final playerId in teamAPlayerIds) {
      await transaction.insert('MatchSquads', {
        'match_id': matchId,
        'team_id': teamA,
        'player_id': playerId,
      });
    }
    for (final playerId in teamBPlayerIds) {
      await transaction.insert('MatchSquads', {
        'match_id': matchId,
        'team_id': teamB,
        'player_id': playerId,
      });
    }
    return matchId;
  });

  Future<int> saveOpeningLineup({
    required int matchId,
    required int strikerId,
    required int nonStrikerId,
    required int bowlerId,
  }) async {
    if (strikerId == nonStrikerId) {
      throw ArgumentError('Opening batters must be different players');
    }
    return database.update(
      'Matches',
      {
        'opening_striker_id': strikerId,
        'opening_non_striker_id': nonStrikerId,
        'opening_bowler_id': bowlerId,
      },
      where: 'match_id = ?',
      whereArgs: [matchId],
    );
  }
}
