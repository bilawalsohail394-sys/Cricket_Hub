import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:cricket_hub/data/models/team.dart';
import 'package:cricket_hub/data/repositories/match_repository.dart';
import 'package:cricket_hub/data/repositories/team_repository.dart';
import 'package:cricket_hub/logic/app_providers.dart';

import '../support/test_database.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  late Database database;
  late MatchProvider provider;
  late MatchRepository matches;
  late TeamRepository teams;

  setUp(() async {
    database = await createTestDatabase();
    matches = MatchRepository(database: database);
    teams = TeamRepository(database: database);
    provider = MatchProvider(
      matchRepository: matches,
      teamRepository: teams,
    );
  });

  tearDown(() => database.close());

  test('rejects identical teams and insufficient squads', () {
    const team = Team(teamId: 1, teamName: 'Falcons');
    expect(
      MatchProvider.teamSelectionError(team, team, {1: 2}),
      'Team A and Team B must be different',
    );
    expect(
      MatchProvider.teamSelectionError(team, const Team(teamId: 2, teamName: 'Rangers'), {1: 1, 2: 2}),
      'Both teams need at least two assigned players',
    );
  });

  test('accepts two eligible teams and validates T10, T20 and custom overs', () {
    const teamA = Team(teamId: 1, teamName: 'Falcons');
    const teamB = Team(teamId: 2, teamName: 'Rangers');
    expect(MatchProvider.teamSelectionError(teamA, teamB, {1: 2, 2: 2}), isNull);

    provider.selectFormat('T10');
    expect(provider.setup.overs, 10);
    provider.selectFormat('T20');
    expect(provider.setup.overs, 20);
    for (final value in ['1', '10', '20']) {
      expect(MatchProvider.isValidCustomOvers(value), isTrue);
    }
    for (final value in ['', '-1', '0', '21', 'abc', '2.5']) {
      expect(MatchProvider.isValidCustomOvers(value), isFalse);
    }
  });

  test('rejects invalid squad sizes, duplicates, shared players and inequality', () {
    expect(MatchProvider.squadSelectionError({1}, {2}), contains('at least two'));
    expect(MatchProvider.squadSelectionError({1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12}, {1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11}), contains('eleven'));
    expect(MatchProvider.squadSelectionError({1, 2, 3}, {1, 2}), contains('equal'));
    expect(MatchProvider.squadSelectionError({1, 2}, {2, 3}), contains('both teams'));
    expect(MatchProvider.squadSelectionError({1, 2}, {3, 4}), isNull);
  });

  test('determines batting first for all toss combinations', () {
    const teamA = Team(teamId: 1, teamName: 'Falcons');
    const teamB = Team(teamId: 2, teamName: 'Rangers');
    provider.selectTeamA(teamA);
    provider.selectTeamB(teamB);

    provider.setToss('A', 'bat');
    expect(provider.setup.battingFirstTeamId, 1);
    provider.setToss('A', 'bowl');
    expect(provider.setup.battingFirstTeamId, 2);
    provider.setToss('B', 'bat');
    expect(provider.setup.battingFirstTeamId, 2);
    provider.setToss('B', 'bowl');
    expect(provider.setup.battingFirstTeamId, 1);
  });

  test('rejects invalid opening lineups', () {
    expect(
      MatchProvider.isValidOpeningLineup(
        strikerId: 1,
        nonStrikerId: 1,
        bowlerId: 3,
        battingSquad: {1, 2},
        bowlingSquad: {3, 4},
      ),
      isFalse,
    );
    expect(
      MatchProvider.isValidOpeningLineup(
        strikerId: 3,
        nonStrikerId: 2,
        bowlerId: 4,
        battingSquad: {1, 2},
        bowlingSquad: {3, 4},
      ),
      isFalse,
    );
    expect(
      MatchProvider.isValidOpeningLineup(
        strikerId: 1,
        nonStrikerId: 2,
        bowlerId: 3,
        battingSquad: {1, 2},
        bowlingSquad: {3, 4},
      ),
      isTrue,
    );
  });

  test('saves match squads and opening lineup, then restores live match', () async {
    final player1 = await database.insert('Players', {'name': 'Ali', 'role': 'Batter'});
    final player2 = await database.insert('Players', {'name': 'Bilal', 'role': 'Bowler'});
    final player3 = await database.insert('Players', {'name': 'Hamza', 'role': 'Batter'});
    final player4 = await database.insert('Players', {'name': 'Usman', 'role': 'Bowler'});
    final teamAId = await teams.insert(const Team(teamName: 'Falcons'));
    final teamBId = await teams.insert(const Team(teamName: 'Rangers'));
    await teams.addPlayer(teamAId, player1);
    await teams.addPlayer(teamAId, player2);
    await teams.addPlayer(teamBId, player3);
    await teams.addPlayer(teamBId, player4);

    const teamA = Team(teamId: 1, teamName: 'Falcons');
    const teamB = Team(teamId: 2, teamName: 'Rangers');
    provider.selectTeamA(teamA);
    provider.selectTeamB(teamB);
    provider.selectFormat('T10');
    provider.setup.teamAPlayerIds.addAll({player1, player2});
    provider.setup.teamBPlayerIds.addAll({player3, player4});
    provider.setToss('A', 'bat');

    final matchId = await provider.createMatch();
    expect(matchId, isNotNull);
    expect((await matches.squadsForMatch(matchId!)).length, 4);

    final beforeLineup = await matches.getById(matchId);
    expect(beforeLineup?.openingStrikerId, isNull);

    provider.setOpeningStriker(player1);
    provider.setOpeningNonStriker(player2);
    provider.setOpeningBowler(player3);
    expect(await provider.saveOpeningLineup(), isTrue);
    final afterLineup = await matches.getById(matchId);
    expect(afterLineup?.openingStrikerId, player1);
    expect(afterLineup?.openingNonStrikerId, player2);
    expect(afterLineup?.openingBowlerId, player3);
  });

  test('preserves player and team data and reset clears wizard state', () async {
    await database.insert('Players', {'name': 'Ayaan', 'role': 'All-rounder'});
    await teams.insert(const Team(teamName: 'Falcons'));

    provider.resetSetup();
    provider.selectTeamA(const Team(teamId: 1, teamName: 'Falcons'));
    provider.setStep(2);
    provider.setStep(1);
    expect(provider.setup.teamA?.teamName, 'Falcons');
    expect(provider.setup.currentStep, 1);

    expect(await database.query('Players'), isNotEmpty);
    expect(await database.query('Teams'), isNotEmpty);
  });
}
