class Player {
  const Player({
    this.playerId,
    required this.name,
    this.age,
    required this.role,
    this.battingStyle,
    this.bowlingStyle,
    this.jerseyNumber,
  });

  final int? playerId;
  final String name;
  final int? age;
  final String role;
  final String? battingStyle;
  final String? bowlingStyle;
  final int? jerseyNumber;

  Map<String, Object?> toMap() => {
    'player_id': playerId,
    'name': name,
    'age': age,
    'role': role,
    'batting_style': battingStyle,
    'bowling_style': bowlingStyle,
    'jersey_number': jerseyNumber,
  };

  factory Player.fromMap(Map<String, Object?> map) => Player(
    playerId: map['player_id'] as int?,
    name: map['name'] as String,
    age: map['age'] as int?,
    role: map['role'] as String,
    battingStyle: map['batting_style'] as String?,
    bowlingStyle: map['bowling_style'] as String?,
    jerseyNumber: map['jersey_number'] as int?,
  );

  Player copyWith({
    int? playerId,
    String? name,
    int? age,
    String? role,
    String? battingStyle,
    String? bowlingStyle,
    int? jerseyNumber,
  }) => Player(
    playerId: playerId ?? this.playerId,
    name: name ?? this.name,
    age: age ?? this.age,
    role: role ?? this.role,
    battingStyle: battingStyle ?? this.battingStyle,
    bowlingStyle: bowlingStyle ?? this.bowlingStyle,
    jerseyNumber: jerseyNumber ?? this.jerseyNumber,
  );
}
