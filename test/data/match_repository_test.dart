import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:cricket_hub/data/models/cricket_match.dart';
import 'package:cricket_hub/data/models/match_squad.dart';
import 'package:cricket_hub/data/models/player.dart';
import 'package:cricket_hub/data/models/team.dart';
import 'package:cricket_hub/data/repositories/match_repository.dart';
import 'package:cricket_hub/data/repositories/player_repository.dart';
import 'package:cricket_hub/data/repositories/team_repository.dart';

import '../support/test_database.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  late Database database;
  late MatchRepository matches;
  late PlayerRepository players;
  late TeamRepository teams;

  setUp(() async {
    database = await createTestDatabase();
    matches = MatchRepository(database: database);
    players = PlayerRepository(database: database);
    teams = TeamRepository(database: database);
  });

  tearDown(() => database.close());

  test('manages matches and selected match squads', () async {
    final playerId = await players.insert(
      const Player(name: 'Ali Noor', role: 'Wicketkeeper'),
    );
    final homeTeamId = await teams.insert(const Team(teamName: 'Home XI'));
    final awayTeamId = await teams.insert(const Team(teamName: 'Away XI'));
    final matchId = await matches.insert(
      CricketMatch(
        teamAId: homeTeamId,
        teamBId: awayTeamId,
        overs: 20,
        matchDate: DateTime.utc(2026, 12, 7),
      ),
    );
    final matchSquad = MatchSquad(
      matchId: matchId,
      teamId: homeTeamId,
      playerId: playerId,
    );
    await matches.addPlayerToSquad(matchSquad);

    expect((await matches.getById(matchId))?.overs, 20);
    expect((await matches.getAll()).single.matchId, matchId);
    expect((await matches.squadsForMatch(matchId)).single.playerId, playerId);
    expect(
      await matches.removePlayerFromSquad(
        matchId: matchId,
        teamId: homeTeamId,
        playerId: playerId,
      ),
      1,
    );
    expect(
      await matches.update(
        CricketMatch(
          matchId: matchId,
          teamAId: homeTeamId,
          teamBId: awayTeamId,
          overs: 10,
          matchDate: DateTime.utc(2026, 12, 7),
          status: 'live',
        ),
      ),
      1,
    );
    expect((await matches.getById(matchId))?.status, 'live');
    expect(await matches.delete(matchId), 1);
    expect(await matches.getById(matchId), isNull);
  });
}
