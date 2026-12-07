class CricketMatch {
  const CricketMatch({
    this.matchId,
    required this.teamAId,
    required this.teamBId,
    required this.overs,
    this.tossWinner,
    this.battingFirst,
    this.result,
    required this.matchDate,
    this.status = 'scheduled',
  });

  final int? matchId;
  final int teamAId;
  final int teamBId;
  final int overs;
  final int? tossWinner;
  final int? battingFirst;
  final String? result;
  final DateTime matchDate;
  final String status;

  Map<String, Object?> toMap() => {
    'match_id': matchId,
    'team_a_id': teamAId,
    'team_b_id': teamBId,
    'overs': overs,
    'toss_winner': tossWinner,
    'batting_first': battingFirst,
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
    battingFirst: map['batting_first'] as int?,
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
    int? battingFirst,
    String? result,
    DateTime? matchDate,
    String? status,
  }) => CricketMatch(
    matchId: matchId ?? this.matchId,
    teamAId: teamAId ?? this.teamAId,
    teamBId: teamBId ?? this.teamBId,
    overs: overs ?? this.overs,
    tossWinner: tossWinner ?? this.tossWinner,
    battingFirst: battingFirst ?? this.battingFirst,
    result: result ?? this.result,
    matchDate: matchDate ?? this.matchDate,
    status: status ?? this.status,
  );
}
