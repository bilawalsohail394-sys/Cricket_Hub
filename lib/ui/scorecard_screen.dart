import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../data/models/delivery.dart';
import '../data/models/match_squad.dart';
import '../data/repositories/delivery_repository.dart';
import '../data/repositories/match_repository.dart';
import '../logic/app_providers.dart';
import '../logic/engine/stats_calculator.dart';

class ScorecardScreen extends StatefulWidget {
  const ScorecardScreen({required this.matchId, super.key});

  final int matchId;

  @override
  State<ScorecardScreen> createState() => _ScorecardScreenState();
}

class _ScorecardScreenState extends State<ScorecardScreen> {
  int selectedInnings = 1;

  @override
  Widget build(BuildContext context) {
    final matchProvider = context.watch<MatchProvider>();
    final matchRepository = context.read<MatchRepository>();
    final deliveryRepository = context.read<DeliveryRepository>();
    return FutureBuilder(
      future: Future.wait([
        matchRepository.getById(widget.matchId),
        deliveryRepository.deliveriesForMatch(widget.matchId),
        matchRepository.squadsForMatch(widget.matchId),
      ]),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final match = snapshot.data![0];
        final deliveries = snapshot.data![1];
        final squads = (snapshot.data![2] as List<MatchSquad>);
        final matchRecord = match as dynamic;
        final allDeliveries = deliveries as List<dynamic>;
        final inningsDeliveries = allDeliveries
            .where((delivery) => delivery.innings == selectedInnings)
            .cast<dynamic>()
            .toList();
        final typedDeliveries =
            inningsDeliveries.cast<Delivery>().toList();
        final battingTeamId = selectedInnings == 1
            ? matchRecord.battingFirst
            : (matchRecord.battingFirst == matchRecord.teamAId
                ? matchRecord.teamBId
                : matchRecord.teamAId);
        final battingIds = squads
            .where((squad) => squad.teamId == battingTeamId)
            .map((squad) => squad.playerId)
            .toSet();
        final battingStats =
            BattingStatsCalculator.calculate(typedDeliveries,
                battingSquad: battingIds);
        final bowlingStats =
            BowlingStatsCalculator.calculate(typedDeliveries);
        final teamName =
            matchProvider.teamsById[battingTeamId]?.teamName ?? 'Batting';
        final runs = typedDeliveries.fold<int>(
          0,
          (sum, delivery) =>
              sum + delivery.runsOffBat + delivery.extraRuns,
        );
        final wickets =
            typedDeliveries.where((delivery) => delivery.isWicket).length;
        final legalBalls =
            typedDeliveries.where((delivery) => delivery.isLegal).length;

        String playerName(int id) {
          for (final players in matchProvider.teamSquads.values) {
            for (final player in players) {
              if (player.playerId == id) return player.name;
            }
          }
          return 'Player $id';
        }

        int wideRuns = typedDeliveries
            .where((delivery) => delivery.extraType == 'wide')
            .fold(0, (sum, delivery) => sum + delivery.extraRuns);
        int noBallRuns = typedDeliveries
            .where((delivery) => delivery.extraType == 'no_ball')
            .fold(0, (sum, delivery) => sum + delivery.extraRuns);
        int byeRuns = typedDeliveries
            .where((delivery) => delivery.extraType == 'bye')
            .fold(0, (sum, delivery) => sum + delivery.extraRuns);
        int legByeRuns = typedDeliveries
            .where((delivery) => delivery.extraType == 'leg_bye')
            .fold(0, (sum, delivery) => sum + delivery.extraRuns);

        return Scaffold(
          appBar: AppBar(title: const Text('Scorecard')),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 1, label: Text('Innings 1')),
                    ButtonSegment(value: 2, label: Text('Innings 2')),
                  ],
                  selected: {selectedInnings},
                  onSelectionChanged: (value) =>
                      setState(() => selectedInnings = value.first),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(teamName,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w900)),
                        Text('$runs/$wickets',
                            style: Theme.of(context).textTheme.displaySmall
                                ?.copyWith(color: CricketHubTheme.volt)),
                        Text(
                            '${legalBalls ~/ 6}.${legalBalls % 6} overs • RR ${(legalBalls == 0 ? 0 : runs / (legalBalls / 6)).toStringAsFixed(2)}'),
                        Text(
                            'Extras ${wideRuns + noBallRuns + byeRuns + legByeRuns} '
                            '(W $wideRuns, NB $noBallRuns, B $byeRuns, LB $legByeRuns)'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text('Batting',
                    style: TextStyle(fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Batter')),
                      DataColumn(label: Text('Status')),
                      DataColumn(label: Text('R')),
                      DataColumn(label: Text('B')),
                      DataColumn(label: Text('4s')),
                      DataColumn(label: Text('6s')),
                      DataColumn(label: Text('SR')),
                    ],
                    rows: battingStats.values
                        .where((stats) => stats.didBat)
                        .map((stats) => DataRow(cells: [
                              DataCell(Text(playerName(stats.playerId))),
                              DataCell(Text(stats.dismissalType ??
                                  'Not out')),
                              DataCell(Text('${stats.runs}')),
                              DataCell(Text('${stats.ballsFaced}')),
                              DataCell(Text('${stats.fours}')),
                              DataCell(Text('${stats.sixes}')),
                              DataCell(Text(
                                  stats.strikeRate.toStringAsFixed(1))),
                            ]))
                        .toList(),
                  ),
                ),
                const SizedBox(height: 12),
                const Text('Bowling',
                    style: TextStyle(fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Bowler')),
                      DataColumn(label: Text('O')),
                      DataColumn(label: Text('M')),
                      DataColumn(label: Text('R')),
                      DataColumn(label: Text('W')),
                      DataColumn(label: Text('Econ')),
                    ],
                    rows: bowlingStats.values
                        .map((stats) => DataRow(cells: [
                              DataCell(Text(playerName(stats.playerId))),
                              DataCell(Text(stats.oversText)),
                              DataCell(Text('${stats.maidens}')),
                              DataCell(Text('${stats.runsConceded}')),
                              DataCell(Text('${stats.wickets}')),
                              DataCell(Text(stats.economyRate
                                  .toStringAsFixed(2))),
                            ]))
                        .toList(),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
