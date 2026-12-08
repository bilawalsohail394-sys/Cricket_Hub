class CricketConstants {
  CricketConstants._();

  static const List<String> playerRoles = [
    'Batter',
    'Bowler',
    'All-rounder',
    'Wicketkeeper',
  ];

  static const List<String> battingStyles = [
    'Right-hand batter',
    'Left-hand batter',
  ];

  static const List<String> bowlingStyles = [
    'Right-arm fast',
    'Right-arm medium',
    'Right-arm spin',
    'Left-arm fast',
    'Left-arm medium',
    'Left-arm spin',
    'None',
  ];

  static const List<String> extraTypes = ['wide', 'no_ball', 'bye', 'leg_bye'];

  static const List<String> wicketTypes = [
    'bowled',
    'caught',
    'lbw',
    'run_out',
    'stumped',
    'hit_wicket',
  ];

  static const Map<String, int> matchFormats = {
    'T10': 10,
    'T20': 20,
    'Custom': 0,
  };
}
