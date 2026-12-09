import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../data/models/player.dart';
import '../logic/app_providers.dart';

class LiveScoringPreviewScreen extends StatelessWidget {
  const LiveScoringPreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MatchProvider>();
    final setup = provider.setup;
    final battingId = setup.battingFirstTeamId;
    final battingTeam = battingId == setup.teamA?.teamId ? setup.teamA : setup.teamB;
    final bowlingTeam = battingId == setup.teamA?.teamId ? setup.teamB : setup.teamA;
    final battingSquadIds = battingId == setup.teamA?.teamId
        ? setup.teamAPlayerIds
        : setup.teamBPlayerIds;
    final bowlingSquadIds = battingId == setup.teamA?.teamId
        ? setup.teamBPlayerIds
        : setup.teamAPlayerIds;
    final battingPlayers = (provider.teamSquads[battingTeam?.teamId] ?? const <Player>[])
        .where((p) => battingSquadIds.contains(p.playerId));
    final bowlingPlayers = (provider.teamSquads[bowlingTeam?.teamId] ?? const <Player>[])
        .where((p) => bowlingSquadIds.contains(p.playerId));
    final striker = _name(battingPlayers, setup.openingStrikerId);
    final nonStriker = _name(battingPlayers, setup.openingNonStrikerId);
    final bowler = _name(bowlingPlayers, setup.openingBowlerId);

    return Scaffold(
      appBar: AppBar(title: const Text('Live Match')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'LIVE PREVIEW',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 18),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Text(
                      '${setup.teamA?.teamName ?? "-"}  vs  ${setup.teamB?.teamName ?? "-"}',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '0/0',
                      style: Theme.of(context).textTheme.displayMedium?.copyWith(
                        color: CricketHubTheme.volt,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const Text('0.0 overs'),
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
                    Text('Batting first: ${battingTeam?.teamName ?? "-"}'),
                    Text('Bowling first: ${bowlingTeam?.teamName ?? "-"}'),
                    Text('Format: ${setup.matchFormat ?? "-"}'),
                    Text('Total overs: ${setup.overs}'),
                    const Divider(),
                    Text('Opening striker: $striker'),
                    Text('Opening non-striker: $nonStriker'),
                    Text('Opening bowler: $bowler'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Match setup complete. Live scoring will be available in the next development stage.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _name(Iterable<Player> players, int? id) =>
      players.where((p) => p.playerId == id).map((p) => p.name).firstOrNull ?? '-';
}
