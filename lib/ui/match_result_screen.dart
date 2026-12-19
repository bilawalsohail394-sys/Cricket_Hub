import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../data/models/delivery.dart';
import '../data/repositories/delivery_repository.dart';
import '../data/repositories/match_repository.dart';
import '../logic/app_providers.dart';
import '../logic/engine/stats_calculator.dart';
import 'scorecard_screen.dart';

class MatchResultScreen extends StatelessWidget {
  const MatchResultScreen({required this.matchId, super.key});

  final int matchId;

  @override
  Widget build(BuildContext context) {
    final matchProvider = context.watch<MatchProvider>();
    final matchRepository = context.read<MatchRepository>();
    final deliveryRepository = context.read<DeliveryRepository>();
    return FutureBuilder(
      future: Future.wait([
        matchRepository.getById(matchId),
        deliveryRepository.deliveriesForMatch(matchId),
      ]),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final match = snapshot.data![0];
        final deliveries = snapshot.data![1];
        final matchRecord = match as dynamic;
        final allDeliveries = deliveries as List<dynamic>;
        final first = allDeliveries
            .where((delivery) => delivery.innings == 1)
            .cast<dynamic>()
            .toList();
        final second = allDeliveries
            .where((delivery) => delivery.innings == 2)
            .cast<dynamic>()
            .toList();
        int runs(List<dynamic> items) => items.fold<int>(
              0,
              (sum, delivery) =>
                  sum +
                  (delivery.runsOffBat as int) +
                  (delivery.extraRuns as int),
            );
        final firstRuns = runs(first);
        final secondRuns = runs(second);
        final teamA =
            matchProvider.teamsById[matchRecord.teamAId]?.teamName ?? 'Team A';
        final teamB =
            matchProvider.teamsById[matchRecord.teamBId]?.teamName ?? 'Team B';

        final battingStats = BattingStatsCalculator.calculate(allDeliveries
            .cast<Delivery>()
            .toList());
        var topBatter = battingStats.values.isEmpty
            ? null
            : battingStats.values.reduce(
                (a, b) => a.runs >= b.runs ? a : b,
              );
        final bowlingStats =
            BowlingStatsCalculator.calculate(allDeliveries.cast<Delivery>().toList());
        var topBowler = bowlingStats.values.isEmpty
            ? null
            : bowlingStats.values.reduce(
                (a, b) => a.wickets >= b.wickets ? a : b,
              );

        return Scaffold(
          appBar: AppBar(title: const Text('Match Result')),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        const Icon(Icons.emoji_events_outlined,
                            size: 48, color: CricketHubTheme.volt),
                        const SizedBox(height: 12),
                        Text(
                          matchRecord.result ?? 'Match complete',
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '$teamA $firstRuns  •  $teamB $secondRuns',
                          textAlign: TextAlign.center,
                        ),
                        Text(
                          '${matchRecord.overs} overs • '
                          '${DateFormat('dd MMM yyyy').format(matchRecord.matchDate)}',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Top performers',
                            style: TextStyle(fontWeight: FontWeight.w900)),
                        const SizedBox(height: 8),
                        Text(topBatter == null
                            ? 'Top batting performer: —'
                            : 'Top batting performer: '
                                '${_playerName(context, topBatter.playerId)} '
                                '${topBatter.runs} runs'),
                        Text(topBowler == null
                            ? 'Top bowling performer: —'
                            : 'Top bowling performer: '
                                '${_playerName(context, topBowler.playerId)} '
                                '${topBowler.wickets} wickets'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ScorecardScreen(matchId: matchId),
                    ),
                  ),
                  icon: const Icon(Icons.article_outlined),
                  label: const Text('View Full Scorecard'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Return'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _playerName(BuildContext context, int playerId) {
    final provider = context.read<MatchProvider>();
    for (final players in provider.teamSquads.values) {
      for (final player in players) {
        if (player.playerId == playerId) return player.name;
      }
    }
    return 'Player $playerId';
  }
}
