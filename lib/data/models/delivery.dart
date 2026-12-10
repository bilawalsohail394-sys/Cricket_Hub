class Delivery {
  const Delivery({
    this.deliveryId,
    required this.matchId,
    required this.innings,
    required this.overNo,
    required this.ballNo,
    required this.strikerId,
    required this.nonStrikerId,
    required this.bowlerId,
    this.runsOffBat = 0,
    this.extraType,
    this.extraRuns = 0,
    this.isWicket = false,
    this.wicketType,
    this.dismissedPlayerId,
    this.isLegal = true,
    this.completedRuns = 0,
    this.isBoundary = false,
  });

  final int? deliveryId;
  final int matchId;
  final int innings;
  final int overNo;
  final int ballNo;
  final int strikerId;
  final int nonStrikerId;
  final int bowlerId;
  final int runsOffBat;
  final String? extraType;
  final int extraRuns;
  final bool isWicket;
  final String? wicketType;
  final int? dismissedPlayerId;
  final bool isLegal;
  final int completedRuns;
  final bool isBoundary;

  Map<String, Object?> toMap() => {
    'delivery_id': deliveryId,
    'match_id': matchId,
    'innings': innings,
    'over_no': overNo,
    'ball_no': ballNo,
    'striker_id': strikerId,
    'non_striker_id': nonStrikerId,
    'bowler_id': bowlerId,
    'runs_off_bat': runsOffBat,
    'extra_type': extraType,
    'extra_runs': extraRuns,
    'is_wicket': isWicket ? 1 : 0,
    'wicket_type': wicketType,
    'dismissed_player_id': dismissedPlayerId,
    'is_legal': isLegal ? 1 : 0,
    'completed_runs': completedRuns,
    'is_boundary': isBoundary ? 1 : 0,
  };

  factory Delivery.fromMap(Map<String, Object?> map) => Delivery(
    deliveryId: map['delivery_id'] as int?,
    matchId: map['match_id'] as int,
    innings: map['innings'] as int,
    overNo: map['over_no'] as int,
    ballNo: map['ball_no'] as int,
    strikerId: map['striker_id'] as int,
    nonStrikerId: map['non_striker_id'] as int,
    bowlerId: map['bowler_id'] as int,
    runsOffBat: map['runs_off_bat'] as int,
    extraType: map['extra_type'] as String?,
    extraRuns: map['extra_runs'] as int,
    isWicket: map['is_wicket'] == 1,
    wicketType: map['wicket_type'] as String?,
    dismissedPlayerId: map['dismissed_player_id'] as int?,
    isLegal: map['is_legal'] == 1,
    completedRuns: (map['completed_runs'] as int?) ?? 0,
    isBoundary: (map['is_boundary'] as int?) == 1,
  );

  Delivery copyWith({
    int? deliveryId,
    int? matchId,
    int? innings,
    int? overNo,
    int? ballNo,
    int? strikerId,
    int? nonStrikerId,
    int? bowlerId,
    int? runsOffBat,
    String? extraType,
    int? extraRuns,
    bool? isWicket,
    String? wicketType,
    int? dismissedPlayerId,
    bool? isLegal,
    int? completedRuns,
    bool? isBoundary,
  }) => Delivery(
    deliveryId: deliveryId ?? this.deliveryId,
    matchId: matchId ?? this.matchId,
    innings: innings ?? this.innings,
    overNo: overNo ?? this.overNo,
    ballNo: ballNo ?? this.ballNo,
    strikerId: strikerId ?? this.strikerId,
    nonStrikerId: nonStrikerId ?? this.nonStrikerId,
    bowlerId: bowlerId ?? this.bowlerId,
    runsOffBat: runsOffBat ?? this.runsOffBat,
    extraType: extraType ?? this.extraType,
    extraRuns: extraRuns ?? this.extraRuns,
    isWicket: isWicket ?? this.isWicket,
    wicketType: wicketType ?? this.wicketType,
    dismissedPlayerId: dismissedPlayerId ?? this.dismissedPlayerId,
    isLegal: isLegal ?? this.isLegal,
    completedRuns: completedRuns ?? this.completedRuns,
    isBoundary: isBoundary ?? this.isBoundary,
  );
}
