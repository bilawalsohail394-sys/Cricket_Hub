import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:cricket_hub/data/models/player.dart';
import 'package:cricket_hub/data/models/team.dart';
import 'package:cricket_hub/data/repositories/player_repository.dart';
import 'package:cricket_hub/data/repositories/team_repository.dart';

import '../support/test_database.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  late Database database;
  late PlayerRepository players;
  late TeamRepository teams;

  setUp(() async {
    database = await createTestDatabase();
    players = PlayerRepository(database: database);
    teams = TeamRepository(database: database);
  });

  tearDown(() => database.close());

  test('manages teams and their player membership', () async {
    final playerId = await players.insert(
      const Player(name: 'Sam Lee', role: 'Bowler'),
    );
    final teamId = await teams.insert(const Team(teamName: 'Falcons'));
    await teams.addPlayer(teamId, playerId);

    expect((await teams.getById(teamId))?.teamName, 'Falcons');
    expect((await teams.playersOfTeam(teamId)).single.playerId, playerId);
    expect((await teams.getAll()).length, 1);
    expect(await teams.update(Team(teamId: teamId, teamName: 'Falcon XI')), 1);
    expect((await teams.getById(teamId))?.teamName, 'Falcon XI');
    expect(await teams.removePlayer(teamId, playerId), 1);
    expect(await teams.playersOfTeam(teamId), isEmpty);
    expect(await teams.delete(teamId), 1);
  });

  test('cascades player removal from the team roster', () async {
    final playerId = await players.insert(
      const Player(name: 'Nora Ali', role: 'Batter'),
    );
    final teamId = await teams.insert(const Team(teamName: 'Tigers'));
    await teams.addPlayer(teamId, playerId);

    await players.delete(playerId);

    expect(await teams.playersOfTeam(teamId), isEmpty);
  });

  test('rejects duplicate team names and preserves players on team deletion', () async {
    final playerId = await players.insert(
      const Player(name: 'Hassan Ali', role: 'All-rounder'),
    );
    final teamId = await teams.insert(const Team(teamName: 'Falcons'));
    await teams.addPlayer(teamId, playerId);

    await expectLater(
      teams.insert(const Team(teamName: '  falCONS  ')),
      throwsArgumentError,
    );
    await teams.delete(teamId);

    expect(await players.getById(playerId), isNotNull);
    expect(await teams.playersOfTeam(teamId), isEmpty);
  });

  test('does not duplicate team membership', () async {
    final playerId = await players.insert(
      const Player(name: 'Zara Noor', role: 'Wicketkeeper'),
    );
    final teamId = await teams.insert(const Team(teamName: 'Stars'));
    await teams.addPlayer(teamId, playerId);
    await teams.addPlayer(teamId, playerId);

    expect((await teams.playersOfTeam(teamId)).length, 1);
  });

  test('saves a team and its squad atomically', () async {
    final firstPlayerId = await players.insert(
      const Player(name: 'Amina Shah', role: 'Batter'),
    );
    final secondPlayerId = await players.insert(
      const Player(name: 'Raza Khan', role: 'Bowler'),
    );

    final teamId = await teams.saveTeam(
      team: Team(
        teamName: 'Chargers',
        captainId: firstPlayerId,
        viceCaptainId: secondPlayerId,
      ),
      playerIds: [firstPlayerId, secondPlayerId, firstPlayerId],
    );

    expect(
      (await teams.playersOfTeam(teamId)).map((player) => player.playerId),
      containsAll([firstPlayerId, secondPlayerId]),
    );
    await expectLater(
      teams.saveTeam(
        team: const Team(teamName: ' chargers '),
        playerIds: [],
      ),
      throwsArgumentError,
    );
    expect((await teams.getById(teamId))?.teamName, 'Chargers');
  });
}
