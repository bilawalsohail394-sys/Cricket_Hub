class CricketConstants {
  CricketConstants._();

  static const List<String> playerRoles = [
    'Batter',
    'Bowler',
    'All-rounder',
    'Wicketkeeper',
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
