class InningsState {
  const InningsState({
    required this.matchId,
    required this.innings,
    required this.battingTeam,
    required this.bowlingTeam,
    required this.maximumOvers,
    required this.playingSquadSize,
    required this.totalRuns,
    required this.totalWickets,
    required this.legalBalls,
    required this.oversText,
    required this.currentRunRate,
    required this.totalExtras,
    required this.wideExtras,
    required this.noBallExtras,
    required this.byeExtras,
    required this.legByeExtras,
    required this.currentStriker,
    required this.currentNonStriker,
    required this.currentBowler,
    required this.dismissedPlayers,
    required this.currentOverDeliveries,
    required this.replacementBatterRequired,
    required this.newBowlerRequired,
    required this.inningsComplete,
    required this.completionReason,
    this.target,
    this.runsRequired,
    this.ballsRemaining,
    this.requiredRunRate,
  });

  final int matchId;
  final int innings;
  final int battingTeam;
  final int bowlingTeam;
  final int maximumOvers;
  final int playingSquadSize;
  final int totalRuns;
  final int totalWickets;
  final int legalBalls;
  final String oversText;
  final double currentRunRate;
  final int totalExtras;
  final int wideExtras;
  final int noBallExtras;
  final int byeExtras;
  final int legByeExtras;
  final int? currentStriker;
  final int? currentNonStriker;
  final int? currentBowler;
  final Set<int> dismissedPlayers;
  final List<Object> currentOverDeliveries;
  final bool replacementBatterRequired;
  final bool newBowlerRequired;
  final bool inningsComplete;
  final String? completionReason;
  final int? target;
  final int? runsRequired;
  final int? ballsRemaining;
  final double? requiredRunRate;

  bool get isAllOut => totalWickets >= playingSquadSize - 1;
}
