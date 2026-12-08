import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../data/models/player.dart';
import '../data/repositories/team_repository.dart';
import 'player_form_screen.dart';

class PlayerDetailScreen extends StatelessWidget {
  const PlayerDetailScreen({required this.player, super.key});

  final Player player;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final initials = player.name
        .trim()
        .split(RegExp(r'\s+'))
        .take(2)
        .map((part) => part.isNotEmpty ? part[0].toUpperCase() : '')
        .join();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Player Profile'),
        actions: [
          IconButton(
            tooltip: 'Edit Player',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => PlayerFormScreen(player: player),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: CricketHubTheme.cardCarbon,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 52,
                    backgroundColor: CricketHubTheme.mutedVolt,
                    child: Text(
                      initials,
                      style: const TextStyle(
                        color: CricketHubTheme.volt,
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    player.name,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '#${player.jerseyNumber ?? '-'}',
                    style: theme.textTheme.displaySmall?.copyWith(
                      color: CricketHubTheme.volt,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Chip(
                    label: Text(player.role),
                    backgroundColor: CricketHubTheme.mutedVolt,
                    side: BorderSide.none,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                _DetailRow(label: 'Age', value: '${player.age ?? '-'}'),
                _DetailRow(
                  label: 'Batting style',
                  value: player.battingStyle ?? '-',
                ),
                _DetailRow(
                  label: 'Bowling style',
                  value: player.bowlingStyle ?? '-',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text('Teams', style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          FutureBuilder(
            future: context.read<TeamRepository>().teamsOfPlayer(
                  player.playerId!,
                ),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(),
                );
              }
              final teams = snapshot.data!;
              if (teams.isEmpty) {
                return const Card(
                  child: ListTile(
                    leading: Icon(Icons.groups_outlined),
                    title: Text('No team assigned'),
                  ),
                );
              }
              return Column(
                children: teams
                    .map((team) => Card(
                          child: ListTile(
                            leading: const Icon(Icons.shield_outlined),
                            title: Text(team.teamName),
                          ),
                        ))
                    .toList(),
              );
            },
          ),
          const SizedBox(height: 16),
          Text('Career Statistics', style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          const Card(
            child: ListTile(
              leading: Icon(Icons.bar_chart_outlined),
              title: Text('No matches played yet'),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(label),
      trailing: Text(
        value,
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
    );
  }
}
