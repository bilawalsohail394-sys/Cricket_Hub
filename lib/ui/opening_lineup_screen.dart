import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../data/models/player.dart';
import '../logic/app_providers.dart';
import 'live_scoring_preview_screen.dart';

class OpeningLineupScreen extends StatelessWidget {
  const OpeningLineupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MatchProvider>();
    final setup = provider.setup;
    final battingTeamId = setup.battingFirstTeamId;
    final battingTeam = battingTeamId == setup.teamA?.teamId ? setup.teamA : setup.teamB;
    final bowlingTeam = battingTeamId == setup.teamA?.teamId ? setup.teamB : setup.teamA;
    final battingPlayers = battingTeamId == setup.teamA?.teamId
        ? setup.teamAPlayerIds
        : setup.teamBPlayerIds;
    final bowlingPlayers = battingTeamId == setup.teamA?.teamId
        ? setup.teamBPlayerIds
        : setup.teamAPlayerIds;
    final battingSquad = (provider.teamSquads[battingTeam?.teamId] ?? const <Player>[])
        .where((p) => battingPlayers.contains(p.playerId))
        .toList();
    final bowlingSquad = (provider.teamSquads[bowlingTeam?.teamId] ?? const <Player>[])
        .where((p) => bowlingPlayers.contains(p.playerId))
        .toList();
    final valid = MatchProvider.isValidOpeningLineup(
      strikerId: setup.openingStrikerId,
      nonStrikerId: setup.openingNonStrikerId,
      bowlerId: setup.openingBowlerId,
      battingSquad: battingPlayers,
      bowlingSquad: bowlingPlayers,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Opening Lineup')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Opening Lineup',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              const Text('Choose the players who start the match.'),
              const SizedBox(height: 18),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: _TeamRole(
                          label: 'BATTING',
                          teamName: battingTeam?.teamName ?? '-',
                        ),
                      ),
                      const Icon(Icons.swap_horiz, color: CricketHubTheme.volt),
                      Expanded(
                        child: _TeamRole(
                          label: 'BOWLING',
                          teamName: bowlingTeam?.teamName ?? '-',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _PlayerDropdown(
                label: 'Opening striker',
                value: setup.openingStrikerId,
                players: battingSquad,
                onChanged: provider.setOpeningStriker,
              ),
              const SizedBox(height: 12),
              _PlayerDropdown(
                label: 'Opening non-striker',
                value: setup.openingNonStrikerId,
                players: battingSquad,
                onChanged: provider.setOpeningNonStriker,
              ),
              const SizedBox(height: 12),
              _PlayerDropdown(
                label: 'Opening bowler',
                value: setup.openingBowlerId,
                players: bowlingSquad,
                onChanged: provider.setOpeningBowler,
              ),
              const SizedBox(height: 18),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Lineup Summary', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Text('Striker: ${_playerName(battingSquad, setup.openingStrikerId)}'),
                      Text('Non-striker: ${_playerName(battingSquad, setup.openingNonStrikerId)}'),
                      Text('Bowler: ${_playerName(bowlingSquad, setup.openingBowlerId)}'),
                    ],
                  ),
                ),
              ),
              if (provider.errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  provider.errorMessage!,
                  style: const TextStyle(color: CricketHubTheme.error),
                ),
              ],
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: !valid
                      ? null
                      : () async {
                          final saved = await provider.saveOpeningLineup();
                          if (saved && context.mounted) {
                            Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const LiveScoringPreviewScreen(),
                              ),
                              (route) => route.isFirst,
                            );
                          }
                        },
                  child: const Text('Confirm Lineup'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _playerName(List<Player> players, int? id) =>
      players.where((p) => p.playerId == id).map((p) => p.name).firstOrNull ?? '-';
}

class _TeamRole extends StatelessWidget {
  const _TeamRole({required this.label, required this.teamName});

  final String label;
  final String teamName;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(label, style: Theme.of(context).textTheme.labelSmall),
      const SizedBox(height: 4),
      Text(
        teamName,
        textAlign: TextAlign.center,
        style: const TextStyle(fontWeight: FontWeight.w900),
      ),
    ],
  );
}

class _PlayerDropdown extends StatelessWidget {
  const _PlayerDropdown({
    required this.label,
    required this.value,
    required this.players,
    required this.onChanged,
  });

  final String label;
  final int? value;
  final List<Player> players;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: Theme.of(context).textTheme.titleSmall),
      const SizedBox(height: 8),
      DropdownButtonFormField<int>(
        initialValue: value,
        isExpanded: true,
        decoration: const InputDecoration(),
        items: players
            .map(
              (player) => DropdownMenuItem(
                value: player.playerId,
                child: Text(
                  '${player.name}${player.jerseyNumber == null ? '' : ' • #${player.jerseyNumber}'}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            )
            .toList(),
        onChanged: onChanged,
      ),
    ],
  );
}
