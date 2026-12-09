import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../data/models/player.dart';
import '../data/models/team.dart';
import '../logic/app_providers.dart';
import 'opening_lineup_screen.dart';

class MatchSetupScreen extends StatefulWidget {
  const MatchSetupScreen({super.key});

  @override
  State<MatchSetupScreen> createState() => _MatchSetupScreenState();
}

class _MatchSetupScreenState extends State<MatchSetupScreen> {
  final TextEditingController _customOversController = TextEditingController();
  int _activeSquad = 0;
  String _playerQuery = '';

  @override
  void dispose() {
    _customOversController.dispose();
    super.dispose();
  }

  Future<bool> _confirmExit() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave match setup?'),
        content: const Text('Unfinished match selections will be cleared.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep editing'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    return leave ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MatchProvider>();
    final step = provider.setup.currentStep;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (await _confirmExit()) {
          if (context.mounted) Navigator.pop(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Match Setup'),
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () async {
              if (await _confirmExit() && context.mounted) Navigator.pop(context);
            },
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              _ProgressHeader(step: step),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: switch (step) {
                    0 => _TeamStep(provider: provider),
                    1 => _FormatStep(
                      provider: provider,
                      controller: _customOversController,
                    ),
                    2 => _SquadStep(
                      provider: provider,
                      activeSquad: _activeSquad,
                      query: _playerQuery,
                      onSquadChanged: (value) =>
                          setState(() => _activeSquad = value),
                      onQueryChanged: (value) =>
                          setState(() => _playerQuery = value),
                    ),
                    _ => _TossStep(provider: provider),
                  },
                ),
              ),
              _WizardActions(
                step: step,
                provider: provider,
                onBack: () => provider.setStep(step - 1),
                onContinue: () => _continue(provider),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _continue(MatchProvider provider) async {
    final setup = provider.setup;
    if (provider.setup.currentStep == 0) {
      final squadSizes = <int, int>{};
      for (final team in provider.teamSquads.keys) {
        squadSizes[team] = provider.teamSquads[team]?.length ?? 0;
      }
      final error = MatchProvider.teamSelectionError(
        setup.teamA,
        setup.teamB,
        squadSizes,
      );
      if (error != null) {
        provider.setError(error);
        return;
      }
    }
    if (provider.setup.currentStep == 1) {
      if (setup.matchFormat == null) {
        provider.setError('Select a match format');
        return;
      }
      if (setup.matchFormat == 'Custom' &&
          !MatchProvider.isValidCustomOvers(_customOversController.text)) {
        provider.setError('Overs must be a whole number from 1 to 20');
        return;
      }
    }
    if (provider.setup.currentStep == 2) {
      final error = MatchProvider.squadSelectionError(
        setup.teamAPlayerIds,
        setup.teamBPlayerIds,
      );
      if (error != null) {
        provider.setError(error);
        return;
      }
    }
    if (provider.setup.currentStep == 3) {
      if (setup.tossWinnerSide == null || setup.tossDecision == null) {
        provider.setError('Select the toss winner and decision');
        return;
      }
      final id = await provider.createMatch();
      if (id != null && mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const OpeningLineupScreen()),
        );
      }
      return;
    }
    provider.setStep(provider.setup.currentStep + 1);
  }
}

class _ProgressHeader extends StatelessWidget {
  const _ProgressHeader({required this.step});

  final int step;
  static const labels = ['Teams', 'Format', 'Squads', 'Toss'];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
      child: Column(
        children: [
          Row(
            children: List.generate(labels.length, (index) {
              final active = index == step;
              final complete = index < step;
              return Expanded(
                child: Container(
                  height: 4,
                  margin: EdgeInsets.only(right: index == labels.length - 1 ? 0 : 6),
                  decoration: BoxDecoration(
                    color: active || complete
                        ? CricketHubTheme.volt
                        : CricketHubTheme.borderDark,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Step ${step + 1} of 4',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              Text(
                labels[step],
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: CricketHubTheme.volt,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TeamStep extends StatelessWidget {
  const _TeamStep({required this.provider});

  final MatchProvider provider;

  @override
  Widget build(BuildContext context) {
    final setup = provider.setup;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'New Match',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 6),
        const Text('Choose the teams competing today.'),
        const SizedBox(height: 18),
        if (provider.eligibleTeams.isEmpty)
          const _EmptyTeams()
        else ...[
          _TeamCard(
            label: 'TEAM A',
            team: setup.teamA,
            provider: provider,
            eligibleTeams: provider.eligibleTeams,
            unavailableTeamId: setup.teamB?.teamId,
            onSelected: provider.selectTeamA,
          ),
          const SizedBox(height: 12),
          const Center(
            child: Text(
              'VS',
              style: TextStyle(
                color: CricketHubTheme.volt,
                fontSize: 24,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 12),
          _TeamCard(
            label: 'TEAM B',
            team: setup.teamB,
            provider: provider,
            eligibleTeams: provider.eligibleTeams,
            unavailableTeamId: setup.teamA?.teamId,
            onSelected: provider.selectTeamB,
          ),
        ],
        if (provider.errorMessage != null) ...[
          const SizedBox(height: 12),
          Text(
            provider.errorMessage!,
            style: const TextStyle(color: CricketHubTheme.error),
          ),
        ],
      ],
    );
  }
}

class _TeamCard extends StatelessWidget {
  const _TeamCard({
    required this.label,
    required this.team,
    required this.provider,
    required this.eligibleTeams,
    required this.unavailableTeamId,
    required this.onSelected,
  });

  final String label;
  final Team? team;
  final MatchProvider provider;
  final List<Team> eligibleTeams;
  final int? unavailableTeamId;
  final ValueChanged<Team?> onSelected;

  @override
  Widget build(BuildContext context) {
    final teamId = team?.teamId;
    final squad = teamId == null ? const <Player>[] : provider.teamSquads[teamId] ?? const <Player>[];
    final captain = squad.where((player) => player.playerId == team?.captainId).firstOrNull;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _chooseTeam(context),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: team == null
                    ? CricketHubTheme.borderDark
                    : CricketHubTheme.mutedVolt,
                foregroundColor: CricketHubTheme.volt,
                child: Text(
                  team == null ? label.substring(label.length - 1) : _initials(team!.teamName),
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: Theme.of(context).textTheme.labelMedium),
                    Text(
                      team?.teamName ?? 'Select team',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (team != null) ...[
                      const SizedBox(height: 4),
                      Text('Squad: ${squad.length} players'),
                      if (captain != null) Text('Captain: ${captain.name}'),
                    ],
                  ],
                ),
              ),
              Icon(
                team == null ? Icons.add_circle_outline : Icons.check_circle,
                color: team == null ? CricketHubTheme.secondaryTextDark : CricketHubTheme.volt,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _chooseTeam(BuildContext context) async {
    final selected = await showModalBottomSheet<Team>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => _TeamPicker(
        teams: eligibleTeams,
        unavailableTeamId: unavailableTeamId,
        provider: provider,
      ),
    );
    if (selected != null) onSelected(selected);
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'.toUpperCase();
  }
}

class _TeamPicker extends StatefulWidget {
  const _TeamPicker({
    required this.teams,
    required this.unavailableTeamId,
    required this.provider,
  });

  final List<Team> teams;
  final int? unavailableTeamId;
  final MatchProvider provider;

  @override
  State<_TeamPicker> createState() => _TeamPickerState();
}

class _TeamPickerState extends State<_TeamPicker> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final filtered = widget.teams.where((team) {
      final matches = team.teamName.toLowerCase().contains(query.toLowerCase());
      return matches && team.teamId != widget.unavailableTeamId;
    }).toList();
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search teams',
              ),
              onChanged: (value) => setState(() => query = value),
            ),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 420),
              child: ListView(
                shrinkWrap: true,
                children: filtered.map((team) {
                  final squad = widget.provider.teamSquads[team.teamId] ?? const <Player>[];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: CricketHubTheme.mutedVolt,
                      foregroundColor: CricketHubTheme.volt,
                      child: Text(team.teamName.substring(0, 1).toUpperCase()),
                    ),
                    title: Text(team.teamName),
                    subtitle: Text('${squad.length} available players'),
                    onTap: () => Navigator.pop(context, team),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyTeams extends StatelessWidget {
  const _EmptyTeams();

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Icon(Icons.groups_outlined, size: 48),
          const SizedBox(height: 12),
          const Text(
            'Create teams and assign at least two players before starting a match.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Open Team Management'),
          ),
        ],
      ),
    ),
  );
}

class _FormatStep extends StatelessWidget {
  const _FormatStep({required this.provider, required this.controller});

  final MatchProvider provider;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final selected = provider.setup.matchFormat;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Match Format',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 6),
        const Text('Choose the number of overs per innings.'),
        const SizedBox(height: 18),
        _FormatCard(
          label: 'T10',
          subtitle: '10 overs • Short-format cricket',
          selected: selected == 'T10',
          onTap: () => provider.selectFormat('T10'),
        ),
        const SizedBox(height: 12),
        _FormatCard(
          label: 'T20',
          subtitle: '20 overs • Standard limited-overs cricket',
          selected: selected == 'T20',
          onTap: () => provider.selectFormat('T20'),
        ),
        const SizedBox(height: 12),
        _FormatCard(
          label: 'CUSTOM',
          subtitle: 'Choose 1 to 20 overs',
          selected: selected == 'Custom',
          onTap: () => provider.selectFormat('Custom'),
        ),
        if (selected == 'Custom') ...[
          const SizedBox(height: 16),
          TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Overs per innings',
              helperText: 'Whole number from 1 to 20',
            ),
            onChanged: (value) {
              provider.setCustomOvers(value);
              if (value.isEmpty) provider.setError(null);
            },
          ),
          Row(
            children: [
              IconButton(
                onPressed: () {
                  final next = (provider.setup.overs - 1).clamp(1, 20);
                  provider.selectFormat('Custom', customOvers: next);
                  controller.text = next.toString();
                },
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Text('${provider.setup.overs} overs'),
              IconButton(
                onPressed: () {
                  final next = (provider.setup.overs + 1).clamp(1, 20);
                  provider.selectFormat('Custom', customOvers: next);
                  controller.text = next.toString();
                },
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
        ],
        if (provider.errorMessage != null) ...[
          const SizedBox(height: 12),
          Text(
            provider.errorMessage!,
            style: const TextStyle(color: CricketHubTheme.error),
          ),
        ],
      ],
    );
  }
}

class _FormatCard extends StatelessWidget {
  const _FormatCard({
    required this.label,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final borderColor = selected ? CricketHubTheme.volt : CricketHubTheme.borderDark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: selected ? CricketHubTheme.mutedVolt : CricketHubTheme.cardCarbon,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor, width: selected ? 2 : 1),
        ),
        child: Row(
          children: [
            Text(
              label,
              style: TextStyle(
                color: CricketHubTheme.volt,
                fontSize: label == 'CUSTOM' ? 22 : 38,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(width: 18),
            Expanded(child: Text(subtitle)),
            Icon(
              selected ? Icons.check_circle : Icons.circle_outlined,
              color: selected ? CricketHubTheme.volt : CricketHubTheme.secondaryTextDark,
            ),
          ],
        ),
      ),
    );
  }
}

class _SquadStep extends StatelessWidget {
  const _SquadStep({
    required this.provider,
    required this.activeSquad,
    required this.query,
    required this.onSquadChanged,
    required this.onQueryChanged,
  });

  final MatchProvider provider;
  final int activeSquad;
  final String query;
  final ValueChanged<int> onSquadChanged;
  final ValueChanged<String> onQueryChanged;

  @override
  Widget build(BuildContext context) {
    final setup = provider.setup;
    final team = activeSquad == 0 ? setup.teamA : setup.teamB;
    final teamId = team?.teamId;
    final players = teamId == null
        ? const <Player>[]
        : provider.teamSquads[teamId] ?? const <Player>[];
    final filtered = players.where((player) =>
        player.name.toLowerCase().contains(query.toLowerCase())).toList();
    final selected = activeSquad == 0
        ? setup.teamAPlayerIds
        : setup.teamBPlayerIds;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Playing Squad',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 6),
        Text('${selected.length} selected • 2–11 players required'),
        const SizedBox(height: 14),
        SegmentedButton<int>(
          segments: [
            ButtonSegment(
              value: 0,
              label: Text(setup.teamA?.teamName ?? 'Team A'),
            ),
            ButtonSegment(
              value: 1,
              label: Text(setup.teamB?.teamName ?? 'Team B'),
            ),
          ],
          selected: {activeSquad},
          onSelectionChanged: (value) => onSquadChanged(value.first),
        ),
        const SizedBox(height: 12),
        TextField(
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'Search players',
          ),
          onChanged: onQueryChanged,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            TextButton(
              onPressed: () {
                for (final player in players.take(11)) {
                  if (activeSquad == 0) {
                    provider.toggleTeamAPlayer(player.playerId!);
                  } else {
                    provider.toggleTeamBPlayer(player.playerId!);
                  }
                }
              },
              child: const Text('Select All'),
            ),
            TextButton(
              onPressed: () {
                provider.clearSquad(activeSquad);
              },
              child: const Text('Clear Selection'),
            ),
          ],
        ),
        const SizedBox(height: 4),
        for (final player in filtered)
          _PlayerCard(
            player: player,
            team: team!,
            selected: selected.contains(player.playerId),
            disabled: activeSquad == 0
                ? setup.teamBPlayerIds.contains(player.playerId)
                : setup.teamAPlayerIds.contains(player.playerId),
            onTap: () {
              if (activeSquad == 0) {
                provider.toggleTeamAPlayer(player.playerId!);
              } else {
                provider.toggleTeamBPlayer(player.playerId!);
              }
            },
          ),
        if (provider.errorMessage != null) ...[
          const SizedBox(height: 12),
          Text(
            provider.errorMessage!,
            style: const TextStyle(color: CricketHubTheme.error),
          ),
        ],
      ],
    );
  }
}

class _PlayerCard extends StatelessWidget {
  const _PlayerCard({
    required this.player,
    required this.team,
    required this.selected,
    required this.disabled,
    required this.onTap,
  });

  final Player player;
  final Team team;
  final bool selected;
  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final captain = team.captainId == player.playerId;
    final viceCaptain = team.viceCaptainId == player.playerId;
    final jersey = player.jerseyNumber?.toString();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Opacity(
        opacity: disabled ? 0.45 : 1,
        child: Card(
          child: InkWell(
            onTap: disabled ? null : onTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: selected
                        ? CricketHubTheme.volt
                        : CricketHubTheme.elevatedCarbon,
                    foregroundColor: CricketHubTheme.carbon,
                    child: Text(_initials(player.name)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                player.name,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                            if (captain) ...[
                              const SizedBox(width: 6),
                              const _Badge(label: 'C'),
                            ],
                            if (viceCaptain) ...[
                              const SizedBox(width: 6),
                              const _Badge(label: 'VC'),
                            ],
                          ],
                        ),
                        Text(
                          '${player.role}${jersey == null ? '' : ' • #$jersey'}',
                        ),
                      ],
                    ),
                  ),
                  Checkbox(
                    value: selected,
                    onChanged: disabled ? null : (_) => onTap(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'.toUpperCase();
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: CricketHubTheme.volt,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: CricketHubTheme.carbon,
        fontSize: 11,
        fontWeight: FontWeight.w900,
      ),
    ),
  );
}

class _TossStep extends StatelessWidget {
  const _TossStep({required this.provider});

  final MatchProvider provider;

  @override
  Widget build(BuildContext context) {
    final setup = provider.setup;
    final teamA = setup.teamA;
    final teamB = setup.teamB;
    final battingFirstId = setup.battingFirstTeamId;
    final battingFirst = battingFirstId == teamA?.teamId
        ? teamA
        : battingFirstId == teamB?.teamId
        ? teamB
        : null;
    final bowlingFirst = battingFirst?.teamId == teamA?.teamId ? teamB : teamA;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'The Toss',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 6),
        const Text('Enter the manual toss result.'),
        const SizedBox(height: 18),
        const Center(
          child: CircleAvatar(
            radius: 38,
            backgroundColor: CricketHubTheme.mutedVolt,
            child: Icon(Icons.monetization_on_outlined, size: 42, color: CricketHubTheme.volt),
          ),
        ),
        const SizedBox(height: 18),
        Text('Toss winner', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _ChoiceButton(
                label: teamA?.teamName ?? 'Team A',
                selected: setup.tossWinnerSide == 'A',
                onTap: () => provider.setToss('A', setup.tossDecision),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ChoiceButton(
                label: teamB?.teamName ?? 'Team B',
                selected: setup.tossWinnerSide == 'B',
                onTap: () => provider.setToss('B', setup.tossDecision),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text('Decision', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _ChoiceButton(
                label: 'Bat',
                icon: Icons.sports_cricket,
                selected: setup.tossDecision == 'bat',
                onTap: () {
                  if (setup.tossWinnerSide != null) {
                    provider.setToss(setup.tossWinnerSide!, 'bat');
                  } else {
                    provider.setTossDecision('bat');
                  }
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ChoiceButton(
                label: 'Bowl',
                icon: Icons.adjust,
                selected: setup.tossDecision == 'bowl',
                onTap: () {
                  if (setup.tossWinnerSide != null) {
                    provider.setToss(setup.tossWinnerSide!, 'bowl');
                  } else {
                    provider.setTossDecision('bowl');
                  }
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Match Summary', style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                )),
                const SizedBox(height: 12),
                _SummaryRow('Teams', '${teamA?.teamName ?? '-'} vs ${teamB?.teamName ?? '-'}'),
                _SummaryRow('Format', setup.matchFormat ?? '-'),
                _SummaryRow('Overs', '${setup.overs} per innings'),
                _SummaryRow('Squads', '${setup.teamAPlayerIds.length} vs ${setup.teamBPlayerIds.length} players'),
                _SummaryRow(
                  'Toss winner',
                  setup.tossWinnerSide == 'A' ? teamA?.teamName ?? '-' : setup.tossWinnerSide == 'B' ? teamB?.teamName ?? '-' : '-',
                ),
                _SummaryRow('Decision', setup.tossDecision?.toUpperCase() ?? '-'),
                _SummaryRow('Batting first', battingFirst?.teamName ?? '-'),
                _SummaryRow('Bowling first', bowlingFirst?.teamName ?? '-'),
              ],
            ),
          ),
        ),
        if (provider.errorMessage != null) ...[
          const SizedBox(height: 12),
          Text(provider.errorMessage!, style: const TextStyle(color: CricketHubTheme.error)),
        ],
      ],
    );
  }
}

class _ChoiceButton extends StatelessWidget {
  const _ChoiceButton({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: onTap,
    icon: Icon(icon ?? Icons.sports_soccer),
    label: Text(label),
    style: OutlinedButton.styleFrom(
      backgroundColor: selected ? CricketHubTheme.mutedVolt : null,
      side: BorderSide(
        color: selected ? CricketHubTheme.volt : CricketHubTheme.borderDark,
        width: selected ? 2 : 1,
      ),
      foregroundColor: selected ? CricketHubTheme.volt : null,
    ),
  );
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(label, style: TextStyle(color: Theme.of(context).hintColor)),
        ),
        Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w700))),
      ],
    ),
  );
}

class _WizardActions extends StatelessWidget {
  const _WizardActions({
    required this.step,
    required this.provider,
    required this.onBack,
    required this.onContinue,
  });

  final int step;
  final MatchProvider provider;
  final VoidCallback onBack;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
    child: Row(
      children: [
        if (step > 0)
          Expanded(
            child: OutlinedButton(
              onPressed: onBack,
              child: const Text('Back'),
            ),
          ),
        if (step > 0) const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: ElevatedButton(
            onPressed: provider.isCreating ? null : onContinue,
            child: Text(
              provider.isCreating
                  ? 'Saving...'
                  : step == 3
                  ? 'Start Match'
                  : 'Continue',
            ),
          ),
        ),
      ],
    ),
  );
}
