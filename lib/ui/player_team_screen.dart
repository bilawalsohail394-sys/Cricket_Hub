import 'package:flutter/material.dart';

import 'player_list_screen.dart';
import 'team_list_screen.dart';

class PlayerTeamScreen extends StatefulWidget {
  const PlayerTeamScreen({super.key});

  @override
  State<PlayerTeamScreen> createState() => _PlayerTeamScreenState();
}

class _PlayerTeamScreenState extends State<PlayerTeamScreen> {
  bool showPlayers = true;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  showPlayers ? 'Players' : 'Teams',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('Players')),
                  ButtonSegment(value: false, label: Text('Teams')),
                ],
                selected: {showPlayers},
                onSelectionChanged: (values) {
                  setState(() => showPlayers = values.first);
                },
                showSelectedIcon: false,
              ),
            ],
          ),
        ),
        Expanded(
          child: showPlayers
              ? const PlayerListScreen()
              : const TeamListScreen(),
        ),
      ],
    );
  }
}
