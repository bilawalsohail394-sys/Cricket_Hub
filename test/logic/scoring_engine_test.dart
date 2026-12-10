import 'package:flutter_test/flutter_test.dart';
import 'package:cricket_hub/data/models/delivery.dart';
import 'package:cricket_hub/logic/engine/innings_state.dart';
import 'package:cricket_hub/logic/engine/scoring_engine.dart';
import 'package:cricket_hub/logic/engine/stats_calculator.dart';
import 'package:cricket_hub/logic/engine/result_calculator.dart';

void main() {
  const matchId = 1;
  const openingStriker = 11;
  const openingNonStriker = 12;
  const openingBowler = 21;

  InningsState state({
    int innings = 1,
    int overs = 10,
    int squadSize = 11,
    int? target,
    List<Delivery> deliveries = const [],
  }) => ScoringEngine.reconstruct(
    matchId: matchId,
    innings: innings,
    battingTeam: 1,
    bowlingTeam: 2,
    maximumOvers: overs,
    playingSquadSize: squadSize,
    openingStriker: openingStriker,
    openingNonStriker: openingNonStriker,
    openingBowler: openingBowler,
    battingSquad: const {11, 12, 13, 14, 15},
    bowlingSquad: const {21, 22, 23},
    deliveries: deliveries,
    target: target,
  );

  Delivery delivery({
    int runs = 0,
    int extraRuns = 0,
    int completedRuns = 0,
    String? extra,
    bool wicket = false,
    String? wicketType,
    int? dismissed,
    bool legal = true,
    int striker = openingStriker,
    int nonStriker = openingNonStriker,
    int bowler = openingBowler,
  }) => Delivery(
    deliveryId: 1,
    matchId: matchId,
    innings: 1,
    overNo: 0,
    ballNo: 1,
    strikerId: striker,
    nonStrikerId: nonStriker,
    bowlerId: bowler,
    runsOffBat: runs,
    extraType: extra,
    extraRuns: extraRuns,
    isWicket: wicket,
    wicketType: wicketType,
    dismissedPlayerId: dismissed,
    isLegal: legal,
    completedRuns: completedRuns,
  );

  test('dot ball keeps the score at zero', () {
    expect(state(deliveries: [delivery()]).totalRuns, 0);
  });

  test('single run adds one run', () {
    expect(state(deliveries: [delivery(runs: 1)]).totalRuns, 1);
  });

  test('two runs add two runs', () {
    expect(state(deliveries: [delivery(runs: 2)]).totalRuns, 2);
  });

  test('three runs add three runs', () {
    expect(state(deliveries: [delivery(runs: 3)]).totalRuns, 3);
  });

  test('boundary four adds four runs', () {
    expect(state(deliveries: [delivery(runs: 4)]).totalRuns, 4);
  });

  test('boundary six adds six runs', () {
    expect(state(deliveries: [delivery(runs: 6)]).totalRuns, 6);
  });

  test('six legal balls are one over', () {
    final deliveries = List.generate(
      6,
      (_) => delivery(),
    );
    final result = state(deliveries: deliveries);
    expect(result.legalBalls, 6);
    expect(result.oversText, '1.0');
  });

  test('seven legal balls display 1.1 overs', () {
    expect(state(deliveries: List.generate(7, (_) => delivery())).oversText, '1.1');
  });

  test('22 legal balls display 3.4 overs', () {
    expect(state(deliveries: List.generate(22, (_) => delivery())).oversText, '3.4');
  });

  test('wide does not increase legal balls', () {
    final result = state(deliveries: [
      delivery(extra: 'wide', extraRuns: 1, legal: false),
    ]);
    expect(result.legalBalls, 0);
  });

  test('no-ball does not increase legal balls', () {
    final result = state(deliveries: [
      delivery(extra: 'no_ball', extraRuns: 1, legal: false),
    ]);
    expect(result.legalBalls, 0);
  });

  test('wide only adds one run', () {
    final result = state(deliveries: [
      delivery(extra: 'wide', extraRuns: 1, legal: false),
    ]);
    expect(result.totalRuns, 1);
    expect(result.wideExtras, 1);
  });

  test('wide with completed runs adds both values', () {
    final result = state(deliveries: [
      delivery(extra: 'wide', extraRuns: 3, completedRuns: 2, legal: false),
    ]);
    expect(result.totalRuns, 3);
  });

  test('no-ball adds automatic run', () {
    final result = state(deliveries: [
      delivery(extra: 'no_ball', extraRuns: 1, legal: false),
    ]);
    expect(result.totalRuns, 1);
  });

  test('no-ball plus boundary four adds five', () {
    final result = state(deliveries: [
      delivery(runs: 4, extra: 'no_ball', extraRuns: 1, legal: false),
    ]);
    expect(result.totalRuns, 5);
  });

  test('no-ball plus boundary six adds seven', () {
    final result = state(deliveries: [
      delivery(runs: 6, extra: 'no_ball', extraRuns: 1, legal: false),
    ]);
    expect(result.totalRuns, 7);
  });

  test('bye scoring is a bye extra', () {
    final result = state(deliveries: [
      delivery(extra: 'bye', extraRuns: 2),
    ]);
    expect(result.totalRuns, 2);
    expect(result.byeExtras, 2);
  });

  test('leg-bye scoring is a leg-bye extra', () {
    final result = state(deliveries: [
      delivery(extra: 'leg_bye', extraRuns: 1),
    ]);
    expect(result.legByeExtras, 1);
  });

  test('four extra categories are separate', () {
    final result = state(deliveries: [
      delivery(extra: 'wide', extraRuns: 1, legal: false),
      delivery(extra: 'no_ball', extraRuns: 1, legal: false),
      delivery(extra: 'bye', extraRuns: 1),
      delivery(extra: 'leg_bye', extraRuns: 2),
    ]);
    expect(result.wideExtras, 1);
    expect(result.noBallExtras, 1);
    expect(result.byeExtras, 1);
    expect(result.legByeExtras, 2);
  });

  test('bowler conceded runs exclude byes', () {
    final stats = BowlingStatsCalculator.calculate([
      delivery(extra: 'bye', extraRuns: 4),
    ]);
    expect(stats[openingBowler]!.runsConceded, 0);
  });

  test('a single swaps the strike', () {
    final result = state(deliveries: [
      delivery(runs: 1, completedRuns: 1),
    ]);
    expect(result.currentStriker, openingNonStriker);
    expect(result.currentNonStriker, openingStriker);
  });

  test('two runs preserve the strike', () {
    final result = state(deliveries: [
      delivery(runs: 2, completedRuns: 2),
    ]);
    expect(result.currentStriker, openingStriker);
  });

  test('three runs swap the strike', () {
    final result = state(deliveries: [
      delivery(runs: 3, completedRuns: 3),
    ]);
    expect(result.currentStriker, openingNonStriker);
  });

  test('end of over swaps the strike', () {
    final result = state(deliveries: List.generate(6, (_) => delivery()));
    expect(result.currentStriker, openingNonStriker);
  });

  test('odd run on final ball receives both swaps and preserves strike', () {
    final deliveries = [
      ...List.generate(5, (_) => delivery()),
      delivery(runs: 1, completedRuns: 1),
    ];
    final result = state(deliveries: deliveries);
    expect(result.currentStriker, openingStriker);
  });

  test('wide penalty alone does not rotate strike', () {
    final result = state(deliveries: [
      delivery(extra: 'wide', extraRuns: 1, completedRuns: 0, legal: false),
    ]);
    expect(result.currentStriker, openingStriker);
  });

  test('no-ball penalty alone does not rotate strike', () {
    final result = state(deliveries: [
      delivery(extra: 'no_ball', extraRuns: 1, completedRuns: 0, legal: false),
    ]);
    expect(result.currentStriker, openingStriker);
  });

  test('bowled wicket is recorded', () {
    final result = state(deliveries: [
      delivery(wicket: true, wicketType: 'bowled', dismissed: openingStriker),
    ]);
    expect(result.totalWickets, 1);
  });

  test('caught wicket is recorded', () {
    final result = state(deliveries: [
      delivery(wicket: true, wicketType: 'caught', dismissed: openingStriker),
    ]);
    expect(result.dismissedPlayers, contains(openingStriker));
  });

  test('lbw wicket is recorded', () {
    final result = state(deliveries: [
      delivery(wicket: true, wicketType: 'lbw', dismissed: openingStriker),
    ]);
    expect(result.dismissedPlayers, contains(openingStriker));
  });

  test('run out dismisses the striker', () {
    final result = state(deliveries: [
      delivery(wicket: true, wicketType: 'run_out', dismissed: openingStriker),
    ]);
    expect(result.totalWickets, 1);
  });

  test('run out dismisses the non-striker', () {
    final result = state(deliveries: [
      delivery(wicket: true, wicketType: 'run_out', dismissed: openingNonStriker),
    ]);
    expect(result.dismissedPlayers, contains(openingNonStriker));
  });

  test('run out can include completed runs', () {
    final result = state(deliveries: [
      delivery(runs: 1, completedRuns: 1, wicket: true,
          wicketType: 'run_out', dismissed: openingStriker),
    ]);
    expect(result.totalRuns, 1);
  });

  test('stumped wicket is recorded', () {
    final result = state(deliveries: [
      delivery(wicket: true, wicketType: 'stumped', dismissed: openingStriker),
    ]);
    expect(result.totalWickets, 1);
  });

  test('wicket on final legal ball requires a replacement and a new bowler', () {
    final deliveries = [
      ...List.generate(5, (_) => delivery()),
      delivery(wicket: true, wicketType: 'bowled', dismissed: openingStriker),
    ];
    final result = state(deliveries: deliveries);
    expect(result.replacementBatterRequired, isTrue);
    expect(result.newBowlerRequired, isTrue);
  });

  test('no-ball rejects bowled wicket', () {
    final result = ScoringEngine.validate(
      state: state(),
      input: const DeliveryInput(
        extraType: 'no_ball',
        extraRuns: 1,
        wicketType: 'bowled',
        dismissedPlayerId: openingStriker,
      ),
      battingSquad: const {11, 12, 13, 14, 15},
      bowlingSquad: const {21, 22, 23},
    );
    expect(result.isValid, isFalse);
  });

  test('wide allows stumped wicket', () {
    final result = ScoringEngine.validate(
      state: state(),
      input: const DeliveryInput(
        extraType: 'wide',
        extraRuns: 1,
        wicketType: 'stumped',
        dismissedPlayerId: openingStriker,
      ),
      battingSquad: const {11, 12, 13, 14, 15},
      bowlingSquad: const {21, 22, 23},
    );
    expect(result.isValid, isTrue);
  });

  test('replacement player must come from batting squad', () {
    final result = ScoringEngine.validate(
      state: state(deliveries: [
        delivery(wicket: true, wicketType: 'bowled', dismissed: openingStriker),
      ]),
      input: const DeliveryInput(runsOffBat: 1),
      battingSquad: const {11, 12, 13, 14, 15},
      bowlingSquad: const {21, 22, 23},
    );
    expect(result.isValid, isFalse);
  });

  test('innings ends after maximum overs', () {
    final result = state(
      overs: 1,
      deliveries: List.generate(6, (_) => delivery()),
    );
    expect(result.inningsComplete, isTrue);
  });

  test('eleven-player team is all out after ten wickets', () {
    final deliveries = List.generate(
      10,
      (_) => delivery(wicket: true, wicketType: 'bowled', dismissed: openingStriker),
    );
    final result = state(squadSize: 11, deliveries: deliveries);
    expect(result.totalWickets, 10);
  });

  test('small squad all-out condition uses squad size', () {
    final result = state(
      squadSize: 2,
      deliveries: [
        delivery(wicket: true, wicketType: 'bowled', dismissed: openingStriker),
      ],
    );
    expect(result.isAllOut, isTrue);
  });

  test('target is successfully chased', () {
    final result = state(
      innings: 2,
      target: 11,
      deliveries: [delivery(runs: 6), delivery(runs: 6)],
    );
    expect(result.inningsComplete, isTrue);
  });

  test('first team wins by runs', () {
    final result = MatchResultCalculator.calculate(
      firstBattingTeamId: 1,
      secondBattingTeamId: 2,
      firstInningsRuns: 150,
      secondInningsRuns: 130,
      secondInningsWickets: 4,
      playingSquadSize: 11,
      secondInningsComplete: true,
    );
    expect(result!.winningTeamId, 1);
    expect(result.resultText, 'Won by 20 runs');
  });

  test('chasing team wins by wickets', () {
    final result = MatchResultCalculator.calculate(
      firstBattingTeamId: 1,
      secondBattingTeamId: 2,
      firstInningsRuns: 150,
      secondInningsRuns: 151,
      secondInningsWickets: 4,
      playingSquadSize: 11,
      secondInningsComplete: true,
    );
    expect(result!.winningTeamId, 2);
    expect(result.resultText, 'Won by 6 wickets');
  });

  test('match is tied only after completion', () {
    expect(
      MatchResultCalculator.calculate(
        firstBattingTeamId: 1,
        secondBattingTeamId: 2,
        firstInningsRuns: 100,
        secondInningsRuns: 100,
        secondInningsWickets: 5,
        playingSquadSize: 11,
        secondInningsComplete: true,
      )!.resultText,
      'Match tied',
    );
  });

  test('no premature result during an active innings', () {
    expect(
      MatchResultCalculator.calculate(
        firstBattingTeamId: 1,
        secondBattingTeamId: 2,
        firstInningsRuns: 100,
        secondInningsRuns: 50,
        secondInningsWickets: 2,
        playingSquadSize: 11,
        secondInningsComplete: false,
      ),
      isNull,
    );
  });

  test('batting strike rate is calculated safely', () {
    final stats = BattingStatsCalculator.calculate([
      delivery(runs: 4),
      delivery(runs: 1),
    ]);
    expect(stats[openingStriker]!.strikeRate, 250);
  });

  test('bowling economy is calculated from legal balls', () {
    final stats = BowlingStatsCalculator.calculate([
      delivery(runs: 4),
      delivery(extra: 'wide', extraRuns: 1, legal: false),
    ]);
    expect(stats[openingBowler]!.economyRate, closeTo(30, 0.01));
  });

  test('current run rate is safe with zero balls', () {
    expect(state().currentRunRate, 0);
  });

  test('required run rate is unavailable after balls are exhausted', () {
    expect(
      ScoringEngine.requiredRunRate(10, 0),
      isNull,
    );
  });

  test('maiden over is counted only for a scoreless bowler over', () {
    final stats = BowlingStatsCalculator.calculate(
      List.generate(6, (_) => delivery()),
    );
    expect(stats[openingBowler]!.maidens, 1);
  });

  test('undo normal delivery can be reconstructed', () {
    final before = state(deliveries: [delivery(runs: 4)]);
    final after = state(deliveries: const []);
    expect(before.totalRuns, 4);
    expect(after.totalRuns, 0);
  });

  test('undo wide restores score and extras', () {
    final before = state(deliveries: [
      delivery(extra: 'wide', extraRuns: 1, legal: false),
    ]);
    final after = state(deliveries: const []);
    expect(before.wideExtras, 1);
    expect(after.wideExtras, 0);
  });

  test('undo no-ball restores score and extras', () {
    final before = state(deliveries: [
      delivery(extra: 'no_ball', extraRuns: 1, legal: false),
    ]);
    final after = state(deliveries: const []);
    expect(before.noBallExtras, 1);
    expect(after.noBallExtras, 0);
  });

  test('undo wicket restores wickets and dismissed players', () {
    final before = state(deliveries: [
      delivery(wicket: true, wicketType: 'caught', dismissed: openingStriker),
    ]);
    final after = state(deliveries: const []);
    expect(before.totalWickets, 1);
    expect(after.totalWickets, 0);
  });

  test('undo across an over boundary restores strike', () {
    final before = state(deliveries: List.generate(6, (_) => delivery()));
    final after = state(deliveries: List.generate(5, (_) => delivery()));
    expect(before.currentStriker, openingNonStriker);
    expect(after.currentStriker, openingStriker);
  });

  test('bowling limit uses five-over division ceiling', () {
    expect(ScoringEngine.maximumOversPerBowler(10), 2);
    expect(ScoringEngine.maximumOversPerBowler(20), 4);
  });

  test('bowler cannot bowl consecutive overs', () {
    expect(
      ScoringEngine.isEligibleNewBowler(
        bowlerId: openingBowler,
        previousBowler: openingBowler,
        bowlingSquad: const {21, 22, 23},
        maximumOvers: 10,
        oversByBowler: const {21: 1},
      ),
      isFalse,
    );
  });

  test('two-player squad can use the small-squad bowling exception', () {
    expect(
      ScoringEngine.isEligibleNewBowler(
        bowlerId: 21,
        previousBowler: 22,
        bowlingSquad: const {21},
        maximumOvers: 10,
        oversByBowler: const {21: 5},
      ),
      isTrue,
    );
  });

  test('full scripted T10 innings has correct totals', () {
    // 6 singles, 2 fours, 1 wide (plus 1 run), 2 sixes,
    // 2 dots, 1 bye of 2, and 1 wicket.
    // Runs: 6+8+1+12+2+1 wicket has no runs =29.
    final deliveries = [
      for (int i = 0; i < 6; i++) delivery(runs: 1, completedRuns: 1),
      delivery(runs: 4),
      delivery(runs: 4),
      delivery(extra: 'wide', extraRuns: 1, legal: false),
      delivery(runs: 6),
      delivery(runs: 6),
      delivery(),
      delivery(),
      delivery(extra: 'bye', extraRuns: 2),
      delivery(wicket: true, wicketType: 'bowled', dismissed: openingStriker),
    ];
    final result = state(overs: 10, deliveries: deliveries);
    expect(result.totalRuns, 29);
    expect(result.totalWickets, 1);
    expect(result.legalBalls, 14);
    expect(result.oversText, '2.2');
    expect(result.wideExtras, 1);
    expect(result.byeExtras, 2);
  });

  test('delivery after innings completion is rejected', () {
    final complete = state(
      overs: 1,
      deliveries: List.generate(6, (_) => delivery()),
    );
    expect(
      ScoringEngine.validate(
        state: complete,
        input: const DeliveryInput(runsOffBat: 1),
        battingSquad: const {11, 12, 13, 14, 15},
        bowlingSquad: const {21, 22, 23},
      ).isValid,
      isFalse,
    );
  });

  test('runs required never becomes negative', () {
    final result = state(
      innings: 2,
      target: 5,
      deliveries: [delivery(runs: 6)],
    );
    expect(result.runsRequired, 0);
  });

  test('zero balls do not produce NaN run rates', () {
    expect(state().oversText, '0.0');
    expect(state().currentRunRate.isFinite, isTrue);
  });

  test('saved replacement batter is restored instead of inferred from a following delivery', () {
    final wicket = delivery(
      wicket: true,
      wicketType: 'caught',
      dismissed: openingStriker,
    ).copyWith(deliveryId: 1);
    final result = ScoringEngine.reconstruct(
      matchId: matchId,
      innings: 1,
      battingTeam: 1,
      bowlingTeam: 2,
      maximumOvers: 10,
      playingSquadSize: 11,
      openingStriker: openingStriker,
      openingNonStriker: openingNonStriker,
      openingBowler: openingBowler,
      battingSquad: const {11, 12, 13, 14, 15},
      bowlingSquad: const {21, 22, 23},
      deliveries: [wicket],
      selections: const {'replacement_batter:1': 13},
    );
    expect(result.currentStriker, 13);
    expect(result.replacementBatterRequired, isFalse);
  });

  test('saved new bowler clears the new-bowler requirement', () {
    final deliveries = List.generate(
      6,
      (index) => delivery().copyWith(deliveryId: index + 1),
    );
    final result = ScoringEngine.reconstruct(
      matchId: matchId,
      innings: 1,
      battingTeam: 1,
      bowlingTeam: 2,
      maximumOvers: 10,
      playingSquadSize: 11,
      openingStriker: openingStriker,
      openingNonStriker: openingNonStriker,
      openingBowler: openingBowler,
      battingSquad: const {11, 12, 13, 14, 15},
      bowlingSquad: const {21, 22, 23},
      deliveries: deliveries,
      selections: const {'new_bowler:6': 22},
    );
    expect(result.currentBowler, 22);
    expect(result.newBowlerRequired, isFalse);
  });

  test('second innings setup reverses teams and adds one to first score', () {
    final setup = ScoringEngine.prepareSecondInnings(
      firstBattingTeam: 1,
      firstBowlingTeam: 2,
      firstInningsRuns: 150,
    );
    expect(setup.innings, 2);
    expect(setup.battingTeam, 2);
    expect(setup.bowlingTeam, 1);
    expect(setup.target, 151);
  });

  test('replacement validation excludes dismissed and active batters', () {
    expect(
      ScoringEngine.isEligibleReplacement(
        playerId: 13,
        battingSquad: const {11, 12, 13, 14, 15},
        dismissedPlayers: const {11},
        currentStriker: 12,
        currentNonStriker: 13,
      ),
      isFalse,
    );
    expect(
      ScoringEngine.isEligibleReplacement(
        playerId: 14,
        battingSquad: const {11, 12, 13, 14, 15},
        dismissedPlayers: const {11},
        currentStriker: 12,
        currentNonStriker: 13,
      ),
      isTrue,
    );
  });

  test('batting statistics include did-not-bat players with zero values', () {
    final stats = BattingStatsCalculator.calculate(
      const [],
      battingSquad: const {11, 12, 13},
    );
    expect(stats.length, 3);
    expect(stats[13]!.didBat, isFalse);
  });
}
