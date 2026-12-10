import '../../data/models/delivery.dart';

class BattingStats {
  const BattingStats({
    required this.playerId,
    required this.runs,
    required this.ballsFaced,
    required this.fours,
    required this.sixes,
    required this.dismissalType,
  });

  final int playerId;
  final int runs;
  final int ballsFaced;
  final int fours;
  final int sixes;
  final String? dismissalType;
  double get strikeRate =>
      ballsFaced == 0 ? 0 : (runs / ballsFaced) * 100;
  bool get didBat => ballsFaced > 0 || runs > 0;
  bool get isDismissed => dismissalType != null;
}

class BowlingStats {
  const BowlingStats({
    required this.playerId,
    required this.legalBalls,
    required this.runsConceded,
    required this.wickets,
    required this.maidens,
    required this.wideDeliveries,
    required this.noBallDeliveries,
  });

  final int playerId;
  final int legalBalls;
  final int runsConceded;
  final int wickets;
  final int maidens;
  final int wideDeliveries;
  final int noBallDeliveries;
  String get oversText => '${legalBalls ~/ 6}.${legalBalls % 6}';
  double get economyRate =>
      legalBalls == 0 ? 0 : runsConceded / (legalBalls / 6.0);
}

class BattingStatsCalculator {
  static Map<int, BattingStats> calculate(
    List<Delivery> deliveries,
    {Set<int> battingSquad = const {}}
  ) {
    final data = <int, BattingStats>{};
    for (final playerId in battingSquad) {
      data[playerId] = BattingStats(
        playerId: playerId,
        runs: 0,
        ballsFaced: 0,
        fours: 0,
        sixes: 0,
        dismissalType: null,
      );
    }
    for (final delivery in deliveries) {
      final batter = data[delivery.strikerId];
      final runs = (batter?.runs ?? 0) +
          (delivery.extraType == null || delivery.extraType == 'no_ball'
              ? delivery.runsOffBat
              : 0);
      final extraNoBall = delivery.extraType == 'no_ball';
      final countsAsBall = delivery.extraType != 'wide';
      final balls = (batter?.ballsFaced ?? 0) +
          (countsAsBall && (delivery.isLegal || extraNoBall) ? 1 : 0);
      final fours = (batter?.fours ?? 0) +
          ((delivery.isBoundary || delivery.runsOffBat == 4) &&
                  delivery.extraType != 'bye' &&
                  delivery.extraType != 'leg_bye'
              ? 1
              : 0);
      final sixes = (batter?.sixes ?? 0) +
          ((delivery.isBoundary || delivery.runsOffBat == 6) &&
                  delivery.extraType != 'bye' &&
                  delivery.extraType != 'leg_bye'
              ? 1
              : 0);
      final dismissal = delivery.isWicket &&
              delivery.dismissedPlayerId == delivery.strikerId
          ? delivery.wicketType
          : batter?.dismissalType;
      data[delivery.strikerId] = BattingStats(
        playerId: delivery.strikerId,
        runs: runs,
        ballsFaced: balls,
        fours: fours,
        sixes: sixes,
        dismissalType: dismissal,
      );

      if (delivery.isWicket &&
          delivery.dismissedPlayerId != null &&
          delivery.dismissedPlayerId != delivery.strikerId) {
        final dismissedId = delivery.dismissedPlayerId!;
        final dismissed = data[dismissedId];
        data[dismissedId] = BattingStats(
          playerId: dismissedId,
          runs: dismissed?.runs ?? 0,
          ballsFaced: dismissed?.ballsFaced ?? 0,
          fours: dismissed?.fours ?? 0,
          sixes: dismissed?.sixes ?? 0,
          dismissalType: delivery.wicketType,
        );
      }
    }
    return data;
  }
}

class BowlingStatsCalculator {
  static Map<int, BowlingStats> calculate(List<Delivery> deliveries) {
    final data = <int, BowlingStats>{};
    for (final delivery in deliveries) {
      final current = data[delivery.bowlerId];
      final legalBalls =
          (current?.legalBalls ?? 0) + (delivery.isLegal ? 1 : 0);
      int conceded = 0;
      if (delivery.extraType == 'bye' ||
          delivery.extraType == 'leg_bye') {
        conceded = 0;
      } else {
        conceded = delivery.runsOffBat + delivery.extraRuns;
      }
      final wickets = (current?.wickets ?? 0) +
          (delivery.isWicket &&
                  delivery.wicketType != null &&
                  delivery.wicketType != 'run_out'
              ? 1
              : 0);
      data[delivery.bowlerId] = BowlingStats(
        playerId: delivery.bowlerId,
        legalBalls: legalBalls,
        runsConceded: (current?.runsConceded ?? 0) + conceded,
        wickets: wickets,
        maidens: current?.maidens ?? 0,
        wideDeliveries: (current?.wideDeliveries ?? 0) +
            (delivery.extraType == 'wide' ? 1 : 0),
        noBallDeliveries: (current?.noBallDeliveries ?? 0) +
            (delivery.extraType == 'no_ball' ? 1 : 0),
      );
    }
    _calculateMaidens(deliveries, data);
    return data;
  }

  static void _calculateMaidens(
    List<Delivery> deliveries,
    Map<int, BowlingStats> data,
  ) {
    int overLegalBalls = 0;
    int? currentBowler;
    int overConceded = 0;
    final maidens = <int, int>{};

    for (final delivery in deliveries) {
      if (currentBowler != delivery.bowlerId) {
        if (overLegalBalls == 6 && overConceded == 0) {
          maidens[currentBowler!] = (maidens[currentBowler] ?? 0) + 1;
        }
        currentBowler = delivery.bowlerId;
        overLegalBalls = 0;
        overConceded = 0;
      }
      if (delivery.extraType == 'bye' ||
          delivery.extraType == 'leg_bye') {
        // Bye and leg-bye runs are not charged to the bowler.
      } else {
        overConceded += delivery.runsOffBat + delivery.extraRuns;
      }
      if (delivery.isLegal) overLegalBalls++;
      if (overLegalBalls == 6) {
        if (overConceded == 0) {
          final bowlerId = currentBowler;
          if (bowlerId != null) {
            maidens[bowlerId] = (maidens[bowlerId] ?? 0) + 1;
          }
        }
        overLegalBalls = 0;
        overConceded = 0;
      }
    }
    for (final entry in maidens.entries) {
      final current = data[entry.key];
      if (current != null) {
        data[entry.key] = BowlingStats(
          playerId: current.playerId,
          legalBalls: current.legalBalls,
          runsConceded: current.runsConceded,
          wickets: current.wickets,
          maidens: entry.value,
          wideDeliveries: current.wideDeliveries,
          noBallDeliveries: current.noBallDeliveries,
        );
      }
    }
  }
}
