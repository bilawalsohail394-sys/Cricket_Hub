import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../data/models/team.dart';
import '../data/repositories/player_repository.dart';
import '../data/repositories/team_repository.dart';
import 'player_detail_screen.dart';
import 'team_form_screen.dart';

class TeamDetailScreen extends StatelessWidget {
  const TeamDetailScreen({required this.team, super.key});
  final Team team;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final teamRepository = context.read<TeamRepository>();
    final playerRepository = context.read<PlayerRepository>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Team Profile'),
        actions: [
          IconButton(
            tooltip: 'Edit Team',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => TeamFormScreen(team: team),
              ),
            ),
          ),
        ],
      ),
      body: FutureBuilder(
        future: teamRepository.playersOfTeam(team.teamId!),
        builder: (context, squadSnapshot) {
          if (!squadSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final squad = squadSnapshot.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 42,
                        backgroundColor: CricketHubTheme.mutedVolt,
                        child: Text(
                          _initials(team.teamName),
                          style: const TextStyle(
                            color: CricketHubTheme.volt,
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              team.teamName,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${squad.length} squad members',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: CricketHubTheme.volt,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FutureBuilder(
                future: playerRepository.getAll(),
                builder: (context, allPlayersSnapshot) {
                  final allPlayers = allPlayersSnapshot.data ?? [];
                  final captain = allPlayers
                      .where((player) => player.playerId == team.captainId)
                      .firstOrNull;
                  final viceCaptain = allPlayers
                      .where((player) => player.playerId == team.viceCaptainId)
                      .firstOrNull;
                  return Column(
                    children: [
                      _LeadershipTile(
                        label: 'Captain',
                        badge: 'C',
                        playerName: captain?.name,
                      ),
                      const SizedBox(height: 8),
                      _LeadershipTile(
                        label: 'Vice-captain',
                        badge: 'VC',
                        playerName: viceCaptain?.name,
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              Text('Squad', style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              if (squad.isEmpty)
                const Card(
                  child: ListTile(
                    leading: Icon(Icons.person_add_outlined),
                    title: Text('No players in this squad'),
                  ),
                )
              else
                for (final player in squad)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: CricketHubTheme.mutedVolt,
                        child: Text(
                          _initials(player.name),
                          style: const TextStyle(
                            color: CricketHubTheme.volt,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      title: Text(player.name),
                      subtitle: Text(
                        '${player.role}  #${player.jerseyNumber ?? '-'}',
                      ),
                      trailing: _PlayerBadges(team: team, playerId: player.playerId),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PlayerDetailScreen(player: player),
                        ),
                      ),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }

  String _initials(String name) => name
      .trim()
      .split(RegExp(r'\s+'))
      .take(2)
      .map((part) => part.isNotEmpty ? part[0].toUpperCase() : '')
      .join();
}

class _LeadershipTile extends StatelessWidget {
  const _LeadershipTile({
    required this.label,
    required this.badge,
    required this.playerName,
  });
  final String label;
  final String badge;
  final String? playerName;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: CricketHubTheme.volt,
          child: Text(
            badge,
            style: const TextStyle(
              color: CricketHubTheme.carbon,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        title: Text(label),
        subtitle: Text(playerName ?? 'Not assigned'),
      ),
    );
  }
}

class _PlayerBadges extends StatelessWidget {
  const _PlayerBadges({required this.team, required this.playerId});
  final Team team;
  final int? playerId;

  @override
  Widget build(BuildContext context) {
    if (team.captainId == playerId) {
      return const _Badge(text: 'C');
    }
    if (team.viceCaptainId == playerId) {
      return const _Badge(text: 'VC');
    }
    return const SizedBox.shrink();
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: CricketHubTheme.volt,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: CricketHubTheme.carbon,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}
