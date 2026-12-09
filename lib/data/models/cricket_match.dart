class CricketMatch {
  const CricketMatch({
    this.matchId,
    required this.teamAId,
    required this.teamBId,
    required this.overs,
    this.tossWinner,
    this.tossDecision,
    this.battingFirst,
    this.openingStrikerId,
    this.openingNonStrikerId,
    this.openingBowlerId,
    this.result,
    required this.matchDate,
    this.status = 'scheduled',
  });

  final int? matchId;
  final int teamAId;
  final int teamBId;
  final int overs;
  final int? tossWinner;
  final String? tossDecision;
  final int? battingFirst;
  final int? openingStrikerId;
  final int? openingNonStrikerId;
  final int? openingBowlerId;
  final String? result;
  final DateTime matchDate;
  final String status;

  Map<String, Object?> toMap() => {
    'match_id': matchId,
    'team_a_id': teamAId,
    'team_b_id': teamBId,
    'overs': overs,
    'toss_winner': tossWinner,
    'toss_decision': tossDecision,
    'batting_first': battingFirst,
    'opening_striker_id': openingStrikerId,
    'opening_non_striker_id': openingNonStrikerId,
    'opening_bowler_id': openingBowlerId,
    'result': result,
    'match_date': matchDate.toIso8601String(),
    'status': status,
  };

  factory CricketMatch.fromMap(Map<String, Object?> map) => CricketMatch(
    matchId: map['match_id'] as int?,
    teamAId: map['team_a_id'] as int,
    teamBId: map['team_b_id'] as int,
    overs: map['overs'] as int,
    tossWinner: map['toss_winner'] as int?,
    tossDecision: map['toss_decision'] as String?,
    battingFirst: map['batting_first'] as int?,
    openingStrikerId: map['opening_striker_id'] as int?,
    openingNonStrikerId: map['opening_non_striker_id'] as int?,
    openingBowlerId: map['opening_bowler_id'] as int?,
    result: map['result'] as String?,
    matchDate: DateTime.parse(map['match_date'] as String),
    status: map['status'] as String,
  );

  CricketMatch copyWith({
    int? matchId,
    int? teamAId,
    int? teamBId,
    int? overs,
    int? tossWinner,
    String? tossDecision,
    int? battingFirst,
    int? openingStrikerId,
    int? openingNonStrikerId,
    int? openingBowlerId,
    String? result,
    DateTime? matchDate,
    String? status,
  }) => CricketMatch(
    matchId: matchId ?? this.matchId,
    teamAId: teamAId ?? this.teamAId,
    teamBId: teamBId ?? this.teamBId,
    overs: overs ?? this.overs,
    tossWinner: tossWinner ?? this.tossWinner,
    tossDecision: tossDecision ?? this.tossDecision,
    battingFirst: battingFirst ?? this.battingFirst,
    openingStrikerId: openingStrikerId ?? this.openingStrikerId,
    openingNonStrikerId: openingNonStrikerId ?? this.openingNonStrikerId,
    openingBowlerId: openingBowlerId ?? this.openingBowlerId,
    result: result ?? this.result,
    matchDate: matchDate ?? this.matchDate,
    status: status ?? this.status,
  );
}
