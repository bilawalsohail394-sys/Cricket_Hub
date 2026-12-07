class Team {
  const Team({
    this.teamId,
    required this.teamName,
    this.captainId,
    this.viceCaptainId,
  });

  final int? teamId;
  final String teamName;
  final int? captainId;
  final int? viceCaptainId;

  Map<String, Object?> toMap() => {
    'team_id': teamId,
    'team_name': teamName,
    'captain_id': captainId,
    'vice_captain_id': viceCaptainId,
  };

  factory Team.fromMap(Map<String, Object?> map) => Team(
    teamId: map['team_id'] as int?,
    teamName: map['team_name'] as String,
    captainId: map['captain_id'] as int?,
    viceCaptainId: map['vice_captain_id'] as int?,
  );

  Team copyWith({
    int? teamId,
    String? teamName,
    int? captainId,
    int? viceCaptainId,
  }) => Team(
    teamId: teamId ?? this.teamId,
    teamName: teamName ?? this.teamName,
    captainId: captainId ?? this.captainId,
    viceCaptainId: viceCaptainId ?? this.viceCaptainId,
  );
}
