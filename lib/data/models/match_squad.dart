class MatchSquad {
  const MatchSquad({
    required this.matchId,
    required this.teamId,
    required this.playerId,
  });

  final int matchId;
  final int teamId;
  final int playerId;

  Map<String, Object?> toMap() => {
    'match_id': matchId,
    'team_id': teamId,
    'player_id': playerId,
  };

  factory MatchSquad.fromMap(Map<String, Object?> map) => MatchSquad(
    matchId: map['match_id'] as int,
    teamId: map['team_id'] as int,
    playerId: map['player_id'] as int,
  );

  MatchSquad copyWith({int? matchId, int? teamId, int? playerId}) => MatchSquad(
    matchId: matchId ?? this.matchId,
    teamId: teamId ?? this.teamId,
    playerId: playerId ?? this.playerId,
  );
}
