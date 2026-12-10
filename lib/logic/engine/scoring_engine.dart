import '../../core/formatting.dart';
import '../../data/models/delivery.dart';
import 'innings_state.dart';

class DeliveryInput {
  const DeliveryInput({
    this.runsOffBat = 0,
    this.extraType,
    this.extraRuns = 0,
    this.completedRuns = 0,
    this.wicketType,
    this.dismissedPlayerId,
    this.isBoundary = false,
  });

  final int runsOffBat;
  final String? extraType;
  final int extraRuns;
  final int completedRuns;
  final String? wicketType;
  final int? dismissedPlayerId;
  final bool isBoundary;
}

class DeliveryValidation {
  const DeliveryValidation.success() : error = null;
  const DeliveryValidation.failure(this.error);

  final String? error;
  bool get isValid => error == null;
}

class SecondInningsSetup {
  const SecondInningsSetup({
    required this.innings,
    required this.battingTeam,
    required this.bowlingTeam,
    required this.target,
  });

  final int innings;
  final int battingTeam;
  final int bowlingTeam;
  final int target;
}

class ScoringEngine {
  const ScoringEngine._();

  static const wicketTypes = <String>{
    'bowled',
    'caught',
    'lbw',
    'run_out',
    'stumped',
    'hit_wicket',
  };

  static double runRate(int runs, int legalBalls) {
    if (legalBalls <= 0) return 0;
    return runs / (legalBalls / 6.0);
  }

  static double? requiredRunRate(int runsRequired, int ballsRemaining) {
    if (runsRequired <= 0) return 0;
    if (ballsRemaining <= 0) return null;
    return runsRequired / (ballsRemaining / 6.0);
  }

  static DeliveryValidation validate({
    required InningsState state,
    required DeliveryInput input,
    required Set<int> battingSquad,
    required Set<int> bowlingSquad,
  }) {
    if (state.inningsComplete) {
      return const DeliveryValidation.failure(
        'The innings is complete; no more deliveries can be recorded.',
      );
    }
    if (state.replacementBatterRequired) {
      return const DeliveryValidation.failure(
        'Select a replacement batter before the next delivery.',
      );
    }
    if (state.newBowlerRequired) {
      return const DeliveryValidation.failure(
        'Select a new bowler before the next delivery.',
      );
    }
    final striker = state.currentStriker;
    final nonStriker = state.currentNonStriker;
    final bowler = state.currentBowler;
    if (striker == null || nonStriker == null) {
      return const DeliveryValidation.failure(
        'A striker and non-striker are required.',
      );
    }
    if (bowler == null) {
      return const DeliveryValidation.failure('A bowler is required.');
    }
    if (striker == nonStriker) {
      return const DeliveryValidation.failure(
        'The striker and non-striker must be different players.',
      );
    }
    if (!battingSquad.contains(striker) ||
        !battingSquad.contains(nonStriker)) {
      return const DeliveryValidation.failure(
        'Both batters must belong to the batting team playing squad.',
      );
    }
    if (!bowlingSquad.contains(bowler)) {
      return const DeliveryValidation.failure(
        'The bowler must belong to the bowling team playing squad.',
      );
    }
    if (state.dismissedPlayers.contains(striker) ||
        state.dismissedPlayers.contains(nonStriker)) {
      return const DeliveryValidation.failure(
        'A dismissed player cannot bat again.',
      );
    }
    if (input.runsOffBat < 0 ||
        input.extraRuns < 0 ||
        input.completedRuns < 0) {
      return const DeliveryValidation.failure('Run counts cannot be negative.');
    }
    if (input.extraType != null &&
        !{'wide', 'no_ball', 'bye', 'leg_bye'}.contains(input.extraType)) {
      return const DeliveryValidation.failure('Invalid extra type.');
    }
    if (input.wicketType != null && !wicketTypes.contains(input.wicketType)) {
      return const DeliveryValidation.failure('Invalid wicket type.');
    }
    final extra = input.extraType;
    if (extra == 'wide' || extra == 'no_ball') {
      if (extra == 'wide' && input.extraRuns < 1) {
        return const DeliveryValidation.failure(
          'A wide must add at least one extra run.',
        );
      }
      if (extra == 'no_ball' && input.extraRuns != 1 &&
          input.extraRuns != 0) {
        return const DeliveryValidation.failure(
          'No-ball extras must include only the automatic penalty run.',
        );
      }
      if (extra == 'no_ball' && input.extraRuns == 0) {
        return const DeliveryValidation.failure(
          'A no-ball must add the automatic penalty run.',
        );
      }
    }
    if (input.wicketType != null && input.dismissedPlayerId == null) {
      return const DeliveryValidation.failure(
        'A dismissed player is required for a wicket.',
      );
    }
    if (input.wicketType == 'run_out') {
      if (input.dismissedPlayerId != striker &&
          input.dismissedPlayerId != nonStriker) {
        return const DeliveryValidation.failure(
          'A run-out must dismiss the striker or non-striker.',
        );
      }
    } else if (input.wicketType != null) {
      if (extra == 'no_ball') {
        return const DeliveryValidation.failure(
          'Only a run-out is allowed on a no-ball.',
        );
      }
      if (extra == 'wide' &&
          !{'stumped', 'hit_wicket', 'run_out'}.contains(input.wicketType)) {
        return const DeliveryValidation.failure(
          'Only run-out, stumped or hit wicket is allowed on a wide.',
        );
      }
      if (input.dismissedPlayerId != striker) {
        return const DeliveryValidation.failure(
          'This wicket type dismisses the current striker.',
        );
      }
    }
    if (extra == 'wide' &&
        input.wicketType != null &&
        !{'run_out', 'stumped', 'hit_wicket'}.contains(input.wicketType)) {
      return const DeliveryValidation.failure(
        'Only run-out, stumped or hit wicket is valid on a wide.',
      );
    }
    if (extra == 'no_ball' &&
        input.wicketType != null &&
        input.wicketType != 'run_out') {
      return const DeliveryValidation.failure(
        'Only run-out is valid on a no-ball.',
      );
    }
    if (input.isBoundary &&
        input.runsOffBat != 4 &&
        input.runsOffBat != 6) {
      return const DeliveryValidation.failure(
        'A boundary must score 4 or 6 runs off the bat.',
      );
    }
    return const DeliveryValidation.success();
  }

  static InningsState reconstruct({
    required int matchId,
    required int innings,
    required int battingTeam,
    required int bowlingTeam,
    required int maximumOvers,
    required int playingSquadSize,
    required int? openingStriker,
    required int? openingNonStriker,
    required int? openingBowler,
    required Set<int> battingSquad,
    required Set<int> bowlingSquad,
    required List<Delivery> deliveries,
    Map<String, int> selections = const {},
    int? target,
  }) {
    int totalRuns = 0;
    int totalWickets = 0;
    int legalBalls = 0;
    int wideExtras = 0;
    int noBallExtras = 0;
    int byeExtras = 0;
    int legByeExtras = 0;
    int? striker = openingStriker;
    int? nonStriker = openingNonStriker;
    int? bowler = openingBowler;
    final dismissed = <int>{};
    final currentOver = <Object>[];
    bool replacementRequired = false;
    bool newBowlerRequired = false;

    for (final delivery in deliveries) {
      if (striker == null || nonStriker == null) {
        if (replacementRequired && delivery.strikerId != 0) {
          striker ??= delivery.strikerId;
          nonStriker ??= delivery.nonStrikerId;
          replacementRequired = false;
        }
      }
      if (striker == null || nonStriker == null) {
        throw ArgumentError(
          'A replacement batter is missing in the saved deliveries.',
        );
      }
      if (!battingSquad.contains(delivery.strikerId) ||
          !battingSquad.contains(delivery.nonStrikerId)) {
        throw ArgumentError(
          'A delivery contains a batter outside the batting team squad.',
        );
      }
      if (!bowlingSquad.contains(delivery.bowlerId)) {
        throw ArgumentError(
          'A delivery contains a bowler outside the bowling team squad.',
        );
      }
      if (delivery.strikerId != striker ||
          delivery.nonStrikerId != nonStriker ||
          delivery.bowlerId != bowler) {
        // Selections are allowed only where the engine expects them.
        striker = delivery.strikerId;
        nonStriker = delivery.nonStrikerId;
        bowler = delivery.bowlerId;
      }

      final extra = delivery.extraType;
      totalRuns += delivery.runsOffBat + delivery.extraRuns;
      if (extra == 'wide') wideExtras += delivery.extraRuns;
      if (extra == 'no_ball') noBallExtras += delivery.extraRuns;
      if (extra == 'bye') byeExtras += delivery.extraRuns;
      if (extra == 'leg_bye') legByeExtras += delivery.extraRuns;
      if (delivery.isLegal) legalBalls++;
      currentOver.add(delivery);

      final completedRuns = delivery.completedRuns;
      if (completedRuns.isOdd) {
        final temporary = striker;
        striker = nonStriker;
        nonStriker = temporary;
      }

      if (delivery.isWicket) {
        final dismissedId = delivery.dismissedPlayerId;
        if (dismissedId == null) {
          throw ArgumentError('A wicket delivery is missing dismissed player.');
        }
        dismissed.add(dismissedId);
        totalWickets++;
        if (dismissedId != striker && dismissedId != nonStriker) {
          throw ArgumentError(
            'The dismissed player must be one of the two active batters.',
          );
        }
        final dismissedStriker = dismissedId == striker;
        final dismissedNonStriker = dismissedId == nonStriker;
        if (!isInningsComplete(
          innings: innings,
          totalRuns: totalRuns,
          totalWickets: totalWickets,
          legalBalls: legalBalls,
          maximumOvers: maximumOvers,
          playingSquadSize: playingSquadSize,
          target: target,
        )) {
          final replacementId = selections[
              'replacement_batter:${delivery.deliveryId}'];
          if (replacementId == null) {
            striker = dismissedStriker ? null : striker;
            nonStriker = dismissedNonStriker ? null : nonStriker;
            replacementRequired = true;
          } else {
            if (!battingSquad.contains(replacementId) ||
                dismissed.contains(replacementId) ||
                replacementId == striker ||
                replacementId == nonStriker) {
              throw ArgumentError(
                'Invalid replacement batter selection.',
              );
            }
            if (dismissedStriker) {
              striker = replacementId;
            } else {
              nonStriker = replacementId;
            }
            replacementRequired = false;
          }
        }
      }

      if (delivery.isLegal && legalBalls % 6 == 0) {
        final temporary = striker;
        striker = nonStriker;
        nonStriker = temporary;
        currentOver.clear();
        if (delivery.deliveryId != null && !isInningsComplete(
          innings: innings,
          totalWickets: totalWickets,
          playingSquadSize: playingSquadSize,
          legalBalls: legalBalls,
          maximumOvers: maximumOvers,
          target: target,
          totalRuns: totalRuns,
        )) {
          final selectedBowler =
              selections['new_bowler:${delivery.deliveryId}'];
          if (selectedBowler == null) {
            newBowlerRequired = true;
          } else {
            if (!bowlingSquad.contains(selectedBowler) ||
                selectedBowler == bowler) {
              throw ArgumentError('Invalid new bowler selection.');
            }
            bowler = selectedBowler;
            newBowlerRequired = false;
          }
        }
      }
    }

    if (replacementRequired && deliveries.isNotEmpty) {
      // Replacement selection is represented by the active batter in the
      // next delivery. At the end of reconstruction it remains a flag only
      // when no next delivery supplies the replacement.
    }

    final totalExtras = wideExtras + noBallExtras + byeExtras + legByeExtras;
    final maxLegalBalls = maximumOvers * 6;
    final runsRequired =
        innings == 2 && target != null ? target - totalRuns : null;
    final safeRunsRequired = runsRequired == null
        ? null
        : (runsRequired < 0 ? 0 : runsRequired);
    final ballsRemaining =
        innings == 2 ? maxLegalBalls - legalBalls : null;
    final safeBallsRemaining = ballsRemaining == null
        ? null
        : (ballsRemaining < 0 ? 0 : ballsRemaining);
    final rr = safeRunsRequired == null
        ? null
        : requiredRunRate(safeRunsRequired, safeBallsRemaining ?? 0);
    final reason = inningsCompletionReason(
      innings: innings,
      totalRuns: totalRuns,
      totalWickets: totalWickets,
      legalBalls: legalBalls,
      maximumOvers: maximumOvers,
      playingSquadSize: playingSquadSize,
      target: target,
    );

    if (reason != null) {
      replacementRequired = false;
      newBowlerRequired = false;
    }

    return InningsState(
      matchId: matchId,
      innings: innings,
      battingTeam: battingTeam,
      bowlingTeam: bowlingTeam,
      maximumOvers: maximumOvers,
      playingSquadSize: playingSquadSize,
      totalRuns: totalRuns,
      totalWickets: totalWickets,
      legalBalls: legalBalls,
      oversText: formatOvers(legalBalls),
      currentRunRate: runRate(totalRuns, legalBalls),
      totalExtras: totalExtras,
      wideExtras: wideExtras,
      noBallExtras: noBallExtras,
      byeExtras: byeExtras,
      legByeExtras: legByeExtras,
      currentStriker: striker,
      currentNonStriker: nonStriker,
      currentBowler: bowler,
      dismissedPlayers: dismissed,
      currentOverDeliveries: currentOver,
      replacementBatterRequired: replacementRequired,
      newBowlerRequired: newBowlerRequired,
      inningsComplete: reason != null,
      completionReason: reason,
      target: target,
      runsRequired: safeRunsRequired,
      ballsRemaining: safeBallsRemaining,
      requiredRunRate: rr,
    );
  }

  static bool isInningsComplete({
    required int innings,
    required int totalRuns,
    required int totalWickets,
    required int legalBalls,
    required int maximumOvers,
    required int playingSquadSize,
    required int? target,
  }) =>
      legalBalls >= maximumOvers * 6 ||
      totalWickets >= playingSquadSize - 1 ||
      (innings == 2 && target != null && totalRuns >= target);

  static String? inningsCompletionReason({
    required int innings,
    required int totalRuns,
    required int totalWickets,
    required int legalBalls,
    required int maximumOvers,
    required int playingSquadSize,
    required int? target,
  }) {
    if (innings == 2 && target != null && totalRuns >= target) {
      return 'Target reached';
    }
    if (totalWickets >= playingSquadSize - 1) return 'All out';
    if (legalBalls >= maximumOvers * 6) return 'Maximum overs reached';
    return null;
  }

  static int maximumOversPerBowler(int maximumOvers) =>
      (maximumOvers / 5).ceil();

  static SecondInningsSetup prepareSecondInnings({
    required int firstBattingTeam,
    required int firstBowlingTeam,
    required int firstInningsRuns,
  }) =>
      SecondInningsSetup(
        innings: 2,
        battingTeam: firstBowlingTeam,
        bowlingTeam: firstBattingTeam,
        target: firstInningsRuns + 1,
      );

  static bool isEligibleReplacement({
    required int playerId,
    required Set<int> battingSquad,
    required Set<int> dismissedPlayers,
    required int? currentStriker,
    required int? currentNonStriker,
  }) =>
      battingSquad.contains(playerId) &&
      !dismissedPlayers.contains(playerId) &&
      playerId != currentStriker &&
      playerId != currentNonStriker;

  static bool isEligibleNewBowler({
    required int bowlerId,
    required int? previousBowler,
    required Set<int> bowlingSquad,
    required int maximumOvers,
    required Map<int, int> oversByBowler,
  }) {
    if (!bowlingSquad.contains(bowlerId)) return false;
    if (bowlerId == previousBowler) return false;
    final limit = maximumOversPerBowler(maximumOvers);
    final squadException = bowlingSquad.length < 2;
    final bowledOvers = oversByBowler[bowlerId] ?? 0;
    return squadException || bowledOvers < limit;
  }
}
