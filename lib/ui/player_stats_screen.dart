import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../data/models/delivery.dart';
import '../data/models/player.dart';
import '../data/repositories/delivery_repository.dart';
import '../logic/app_providers.dart';

class PlayerStatsScreen extends StatefulWidget {
  const PlayerStatsScreen({super.key});

  @override
  State<PlayerStatsScreen> createState() => _PlayerStatsScreenState();
}

class _PlayerStatsScreenState extends State<PlayerStatsScreen> {
  String query = '';
  int? selectedId;
  int? secondId;
  String tab = 'Batting';

  @override
  Widget build(BuildContext context) {
    final matchProvider = context.watch<MatchProvider>();
    final playerProvider = context.watch<PlayerProvider>();
    final deliveryRepository = context.read<DeliveryRepository>();
    final completed = matchProvider.matches
        .where((match) => match.status == 'completed')
        .toList();

    return FutureBuilder<List<Delivery>>(
      future: () async {
        final lists = await Future.wait(
          completed.map(
            (match) => deliveryRepository.deliveriesForMatch(match.matchId!),
          ),
        );
        return lists.expand((items) => items).toList(growable: false);
      }(),
      builder: (context, snapshot) {
        final deliveries = snapshot.data ?? const <Delivery>[];
        final players = playerProvider.players
            .where((player) =>
                query.isEmpty ||
                player.name.toLowerCase().contains(query.toLowerCase()))
            .toList();
        if (selectedId == null &&
            playerProvider.players.isNotEmpty &&
            completed.isNotEmpty) {
          selectedId = playerProvider.players.first.playerId;
        }
        final selected = playerProvider.players
            .where((player) => player.playerId == selectedId)
            .firstOrNull;

        return Scaffold(
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Player Statistics',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 12),
                TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Search players',
                  ),
                  onChanged: (value) => setState(() => query = value),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  initialValue: selectedId,
                  decoration: const InputDecoration(labelText: 'Player'),
                  items: players
                      .map((player) => DropdownMenuItem(
                            value: player.playerId,
                            child: Text(player.name),
                          ))
                      .toList(),
                  onChanged: (value) => setState(() {
                    selectedId = value;
                    if (secondId == value) secondId = null;
                  }),
                ),
                if (selected != null) ...[
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 28,
                            backgroundColor: CricketHubTheme.mutedVolt,
                            child: Text(
                              _initials(selected.name),
                              style: const TextStyle(
                                color: CricketHubTheme.volt,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(selected.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 18)),
                                Text(selected.role),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'Batting', label: Text('Batting')),
                      ButtonSegment(value: 'Bowling', label: Text('Bowling')),
                    ],
                    selected: {tab},
                    onSelectionChanged: (value) =>
                        setState(() => tab = value.first),
                  ),
                  const SizedBox(height: 12),
                  if (tab == 'Batting')
                    _BattingSummary(
                        playerId: selected.playerId!, deliveries: deliveries)
                  else
                    _BowlingSummary(
                        playerId: selected.playerId!, deliveries: deliveries),
                ],
                const SizedBox(height: 16),
                const Text('Leaderboards',
                    style:
                        TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                const SizedBox(height: 8),
                _Leaderboards(
                    players: playerProvider.players, deliveries: deliveries),
                const SizedBox(height: 16),
                const Text('Player Comparison',
                    style:
                        TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  initialValue: secondId,
                  decoration: const InputDecoration(labelText: 'Compare with'),
                  items: playerProvider.players
                      .where((player) => player.playerId != selectedId)
                      .map((player) => DropdownMenuItem(
                            value: player.playerId,
                            child: Text(player.name),
                          ))
                      .toList(),
                  onChanged: (value) => setState(() => secondId = value),
                ),
                if (secondId != null)
                  _Comparison(
                    firstId: selectedId!,
                    secondId: secondId!,
                    players: playerProvider.players,
                    deliveries: deliveries,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '?';
    return parts.length == 1
        ? parts.first.substring(0, 1).toUpperCase()
        : '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
            .toUpperCase();
  }
}

class _BattingSummary extends StatelessWidget {
  const _BattingSummary({required this.playerId, required this.deliveries});

  final int playerId;
  final List<Delivery> deliveries;

  @override
  Widget build(BuildContext context) {
    final playerDeliveries =
        deliveries.where((delivery) => delivery.strikerId == playerId).toList();
    final matches =
        playerDeliveries.map((delivery) => delivery.matchId).toSet();
    final innings =
        playerDeliveries.map((delivery) => '${delivery.matchId}-${delivery.innings}')
            .toSet();
    final runs = playerDeliveries.fold<int>(
      0,
      (sum, delivery) =>
          sum +
          (delivery.extraType == null || delivery.extraType == 'no_ball'
              ? delivery.runsOffBat
              : 0),
    );
    final balls = playerDeliveries
        .where((delivery) =>
            delivery.extraType != 'wide' &&
            (delivery.extraType == null ||
                delivery.extraType == 'no_ball' ||
                delivery.extraType == 'bye' ||
                delivery.extraType == 'leg_bye'))
        .length;
    final dismissals = playerDeliveries
        .where((delivery) =>
            delivery.isWicket && delivery.dismissedPlayerId == playerId)
        .length;
    final fours = playerDeliveries
        .where((delivery) =>
            delivery.runsOffBat == 4 &&
            delivery.extraType != 'bye' &&
            delivery.extraType != 'leg_bye')
        .length;
    final sixes = playerDeliveries
        .where((delivery) =>
            delivery.runsOffBat == 6 &&
            delivery.extraType != 'bye' &&
            delivery.extraType != 'leg_bye')
        .length;
    final inningsRuns = <int>{};
    for (final key in innings) {
      final parts = key.split('-');
      final matchId = int.parse(parts[0]);
      final inningsNumber = int.parse(parts[1]);
      inningsRuns.add(deliveries
          .where((delivery) =>
              delivery.matchId == matchId &&
              delivery.innings == inningsNumber &&
              delivery.strikerId == playerId)
          .fold<int>(
              0,
              (sum, delivery) =>
                  sum +
                  (delivery.extraType == null ||
                          delivery.extraType == 'no_ball'
                      ? delivery.runsOffBat
                      : 0)));
    }
    final highest = inningsRuns.isEmpty
        ? 0
        : inningsRuns.reduce((a, b) => a > b ? a : b);
    final average =
        dismissals == 0 ? null : runs / dismissals;
    final strikeRate = balls == 0 ? null : runs * 100 / balls;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _StatCard('Matches', '${matches.length}'),
            _StatCard('Innings', '${innings.length}'),
            _StatCard('Runs', '$runs'),
            _StatCard('Highest', '$highest'),
            _StatCard('Average', average?.toStringAsFixed(2) ?? 'Unavailable'),
            _StatCard('Strike Rate', strikeRate?.toStringAsFixed(2) ?? 'Unavailable'),
            _StatCard('4s', '$fours'),
            _StatCard('6s', '$sixes'),
            _StatCard('50s',
                '${inningsRuns.where((value) => value >= 50 && value < 100).length}'),
            _StatCard('100s',
                '${inningsRuns.where((value) => value >= 100).length}'),
            _StatCard('Not outs',
                '${innings.length - dismissals < 0 ? 0 : innings.length - dismissals}'),
          ],
        ),
      ),
    );
  }
}

class _BowlingSummary extends StatelessWidget {
  const _BowlingSummary({required this.playerId, required this.deliveries});

  final int playerId;
  final List<Delivery> deliveries;

  @override
  Widget build(BuildContext context) {
    final playerDeliveries =
        deliveries.where((delivery) => delivery.bowlerId == playerId).toList();
    final matches =
        playerDeliveries.map((delivery) => delivery.matchId).toSet();
    final innings = playerDeliveries
        .map((delivery) => '${delivery.matchId}-${delivery.innings}')
        .toSet();
    final legalBalls =
        playerDeliveries.where((delivery) => delivery.isLegal).length;
    final wickets = playerDeliveries
        .where((delivery) =>
            delivery.isWicket &&
            delivery.wicketType != null &&
            delivery.wicketType != 'run_out')
        .length;
    final conceded = playerDeliveries.fold<int>(
      0,
      (sum, delivery) => delivery.extraType == 'bye' ||
              delivery.extraType == 'leg_bye'
          ? sum
          : sum + delivery.runsOffBat + delivery.extraRuns,
    );
    final average = wickets == 0 ? null : conceded / wickets;
    final economy =
        legalBalls == 0 ? null : conceded / (legalBalls / 6);
    final strikeRate = wickets == 0 ? null : legalBalls / wickets;

    final figures = <String>[];
    for (final key in innings) {
      final parts = key.split('-');
      final matchId = int.parse(parts[0]);
      final inningsNumber = int.parse(parts[1]);
      final inningsDeliveries = playerDeliveries
          .where((delivery) =>
              delivery.matchId == matchId &&
              delivery.innings == inningsNumber)
          .toList();
      final inningsWickets = inningsDeliveries
          .where((delivery) =>
              delivery.isWicket &&
              delivery.wicketType != null &&
              delivery.wicketType != 'run_out')
          .length;
      final inningsConceded = inningsDeliveries.fold<int>(
        0,
        (sum, delivery) => delivery.extraType == 'bye' ||
                delivery.extraType == 'leg_bye'
            ? sum
            : sum + delivery.runsOffBat + delivery.extraRuns,
      );
      figures.add('$inningsWickets/$inningsConceded');
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _StatCard('Matches', '${matches.length}'),
            _StatCard('Innings', '${innings.length}'),
            _StatCard('Legal Balls', '$legalBalls'),
            _StatCard('Overs', '${legalBalls ~/ 6}.${legalBalls % 6}'),
            _StatCard('Wickets', '$wickets'),
            _StatCard('Runs conceded', '$conceded'),
            _StatCard('Average', average?.toStringAsFixed(2) ?? 'Unavailable'),
            _StatCard('Economy', economy?.toStringAsFixed(2) ?? 'Unavailable'),
            _StatCard('Strike Rate',
                strikeRate?.toStringAsFixed(2) ?? 'Unavailable'),
            _StatCard('Best Figures', figures.isEmpty ? 'Unavailable' : figures.last),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 150,
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        color: CricketHubTheme.secondaryTextDark)),
                const SizedBox(height: 4),
                Text(value,
                    style: const TextStyle(
                        fontWeight: FontWeight.w900, fontSize: 16)),
              ],
            ),
          ),
        ),
      );
}

class _Leaderboards extends StatelessWidget {
  const _Leaderboards({
    required this.players,
    required this.deliveries,
  });

  final List<Player> players;
  final List<Delivery> deliveries;

  @override
  Widget build(BuildContext context) {
    final batting = <int, int>{};
    final bowling = <int, int>{};
    for (final player in players) {
      final id = player.playerId!;
      batting[id] = deliveries
          .where((delivery) => delivery.strikerId == id)
          .fold<int>(
              0,
              (sum, delivery) => sum +
                  (delivery.extraType == null ||
                          delivery.extraType == 'no_ball'
                      ? delivery.runsOffBat
                      : 0));
      bowling[id] = deliveries
          .where((delivery) =>
              delivery.bowlerId == id &&
              delivery.isWicket &&
              delivery.wicketType != 'run_out')
          .length;
    }
    int topId(Map<int, int> values) => values.isEmpty
        ? 0
        : values.entries
            .reduce((a, b) => a.value >= b.value ? a : b)
            .key;
    String name(int id) =>
        players.where((player) => player.playerId == id).firstOrNull?.name ??
        'No player';
    final topRunsId = topId(batting);
    final topWicketsId = topId(bowling);
    final highestScores = <int, int>{};
    for (final player in players) {
      final id = player.playerId!;
      final inningsRuns = <String, int>{};
      for (final delivery in deliveries
          .where((delivery) => delivery.strikerId == id)) {
        final key = '${delivery.matchId}-${delivery.innings}';
        inningsRuns[key] = (inningsRuns[key] ?? 0) +
            (delivery.extraType == null || delivery.extraType == 'no_ball'
                ? delivery.runsOffBat
                : 0);
      }
      highestScores[id] = inningsRuns.values.isEmpty
          ? 0
          : inningsRuns.values.reduce((a, b) => a > b ? a : b);
    }
    final topScoreId = topId(highestScores);
    final bestBowling = <int, String>{};
    for (final player in players) {
      final id = player.playerId!;
      final bowlingDeliveries =
          deliveries.where((delivery) => delivery.bowlerId == id).toList();
      final innings = bowlingDeliveries
          .map((delivery) => '${delivery.matchId}-${delivery.innings}')
          .toSet();
      var best = '';
      var bestWickets = -1;
      var bestRuns = 999999;
      for (final key in innings) {
        final parts = key.split('-');
        final matchId = int.parse(parts[0]);
        final inningsNumber = int.parse(parts[1]);
        final items = bowlingDeliveries.where((delivery) =>
            delivery.matchId == matchId &&
            delivery.innings == inningsNumber);
        final wickets = items
            .where((delivery) =>
                delivery.isWicket && delivery.wicketType != 'run_out')
            .length;
        final runs = items.fold<int>(
          0,
          (sum, delivery) => delivery.extraType == 'bye' ||
                  delivery.extraType == 'leg_bye'
              ? sum
              : sum + delivery.runsOffBat + delivery.extraRuns,
        );
        if (wickets > bestWickets ||
            (wickets == bestWickets && runs < bestRuns)) {
          bestWickets = wickets;
          bestRuns = runs;
          best = '$wickets/$runs';
        }
      }
      bestBowling[id] = best;
    }
    int bestBowlingId = 0;
    for (final player in players) {
      final id = player.playerId!;
      if (bestBowlingId == 0 ||
          bestBowling[id]!.compareTo(bestBowling[bestBowlingId]!) > 0) {
        bestBowlingId = id;
      }
    }

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _StatCard(
          'Most runs',
          topRunsId == 0 ? 'Unavailable' : '${name(topRunsId)} • ${batting[topRunsId]}',
        ),
        _StatCard(
          'Most wickets',
          topWicketsId == 0
              ? 'Unavailable'
              : '${name(topWicketsId)} • ${bowling[topWicketsId]}',
        ),
        _StatCard(
          'Highest score',
          topScoreId == 0
              ? 'Unavailable'
              : '${name(topScoreId)} • ${highestScores[topScoreId]}',
        ),
        _StatCard(
          'Best bowling figures',
          bestBowlingId == 0
              ? 'Unavailable'
              : '${name(bestBowlingId)} • ${bestBowling[bestBowlingId]}',
        ),
      ],
    );
  }
}

class _Comparison extends StatelessWidget {
  const _Comparison({
    required this.firstId,
    required this.secondId,
    required this.players,
    required this.deliveries,
  });

  final int firstId;
  final int secondId;
  final List<Player> players;
  final List<Delivery> deliveries;

  Map<String, String> stats(int playerId) {
    final batting =
        deliveries.where((delivery) => delivery.strikerId == playerId).toList();
    final bowling =
        deliveries.where((delivery) => delivery.bowlerId == playerId).toList();
    final runs = batting.fold<int>(
      0,
      (sum, delivery) => sum +
          (delivery.extraType == null || delivery.extraType == 'no_ball'
              ? delivery.runsOffBat
              : 0),
    );
    final balls = batting
        .where((delivery) => delivery.extraType != 'wide')
        .length;
    final dismissals = batting
        .where((delivery) =>
            delivery.isWicket && delivery.dismissedPlayerId == playerId)
        .length;
    final wickets = bowling
        .where((delivery) =>
            delivery.isWicket && delivery.wicketType != 'run_out')
        .length;
    final legalBalls =
        bowling.where((delivery) => delivery.isLegal).length;
    final conceded = bowling.fold<int>(
      0,
      (sum, delivery) => delivery.extraType == 'bye' ||
              delivery.extraType == 'leg_bye'
          ? sum
          : sum + delivery.runsOffBat + delivery.extraRuns,
    );
    return {
      'Matches':
          '${batting.map((delivery) => delivery.matchId).toSet().length}',
      'Runs': '$runs',
      'Average':
          dismissals == 0 ? 'Unavailable' : (runs / dismissals).toStringAsFixed(2),
      'Strike Rate':
          balls == 0 ? 'Unavailable' : (runs * 100 / balls).toStringAsFixed(2),
      'Wickets': '$wickets',
      'Bowling Average':
          wickets == 0 ? 'Unavailable' : (conceded / wickets).toStringAsFixed(2),
      'Economy':
          legalBalls == 0 ? 'Unavailable' : (conceded / (legalBalls / 6)).toStringAsFixed(2),
    };
  }

  @override
  Widget build(BuildContext context) {
    final first = stats(firstId);
    final second = stats(secondId);
    String name(int id) =>
        players.where((player) => player.playerId == id).firstOrNull?.name ??
        'Player';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(name(firstId),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w900)),
                ),
                Expanded(
                  child: Text(name(secondId),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w900)),
                ),
              ],
            ),
            const Divider(),
            for (final key in first.keys)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(first[key]!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: CricketHubTheme.volt,
                              fontWeight: FontWeight.w800)),
                    ),
                    Expanded(
                        child: Text(key,
                            textAlign: TextAlign.center,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700))),
                    Expanded(
                      child: Text(second[key]!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: CricketHubTheme.volt,
                              fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
