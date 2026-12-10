class MatchResult {
  const MatchResult({
    required this.resultText,
    required this.winningTeamId,
  });

  final String resultText;
  final int? winningTeamId;
}

class MatchResultCalculator {
  static MatchResult? calculate({
    required int firstBattingTeamId,
    required int secondBattingTeamId,
    required int firstInningsRuns,
    required int secondInningsRuns,
    required int secondInningsWickets,
    required int playingSquadSize,
    required bool secondInningsComplete,
  }) {
    if (!secondInningsComplete) return null;
    if (secondInningsRuns == firstInningsRuns) {
      return const MatchResult(
        resultText: 'Match tied',
        winningTeamId: null,
      );
    }
    if (secondInningsRuns > firstInningsRuns) {
      final wicketsRemaining =
          (playingSquadSize - 1) - secondInningsWickets;
      return MatchResult(
        resultText:
            'Won by $wicketsRemaining wicket${wicketsRemaining == 1 ? '' : 's'}',
        winningTeamId: secondBattingTeamId,
      );
    }
    final margin = firstInningsRuns - secondInningsRuns;
    return MatchResult(
      resultText: 'Won by $margin run${margin == 1 ? '' : 's'}',
      winningTeamId: firstBattingTeamId,
    );
  }
}
