import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../logic/app_providers.dart';
import '../logic/engine/scoring_engine.dart';
import '../logic/engine/stats_calculator.dart';
import 'match_result_screen.dart';

class LiveScoringPreviewScreen extends StatefulWidget {
  const LiveScoringPreviewScreen({super.key});

  @override
  State<LiveScoringPreviewScreen> createState() =>
      _LiveScoringPreviewScreenState();
}

class _LiveScoringPreviewScreenState
    extends State<LiveScoringPreviewScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final matchProvider = context.read<MatchProvider>();
      final matchId = matchProvider.currentMatchId;
      if (matchId != null) {
        context.read<ScoringProvider>().loadMatch(matchId);
      }
    });
  }

  Future<void> _record(ScoringProvider provider, DeliveryInput input) async {
    final saved = await provider.recordDelivery(input);
    if (!mounted) return;
    if (!saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.errorMessage ?? 'Delivery rejected')),
      );
      return;
    }
    await _handleRequiredSelection(provider);
  }

  Future<void> _handleRequiredSelection(ScoringProvider provider) async {
    if (provider.state?.replacementBatterRequired == true) {
      await _showReplacementDialog(provider);
    } else if (provider.state?.newBowlerRequired == true) {
      await _showNewBowlerDialog(provider);
    } else if (provider.state?.inningsComplete == true &&
        provider.innings == 1) {
      await _showSecondInningsDialog(provider);
    } else if (provider.match?.status == 'completed') {
      if (mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MatchResultScreen(matchId: provider.match!.matchId!),
          ),
        );
      }
    }
  }

  Future<void> _showExtras(
    ScoringProvider provider,
    String extraType,
  ) async {
    int additionalRuns = 0;
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(extraType == 'wide'
              ? 'Wide'
              : extraType == 'no_ball'
                  ? 'No-ball'
                  : extraType == 'bye'
                      ? 'Bye'
                      : 'Leg-bye'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Completed / additional runs'),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: List.generate(7, (runs) => ChoiceChip(
                  label: Text('$runs'),
                  selected: additionalRuns == runs,
                  onSelected: (_) =>
                      setDialogState(() => additionalRuns = runs),
                )),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Record'),
            ),
          ],
        ),
      ),
    );
    if (result != true) return;

    final extraRuns = extraType == 'wide'
        ? 1 + additionalRuns
        : extraType == 'no_ball'
            ? 1
            : additionalRuns;
    await _record(
      provider,
      DeliveryInput(
        runsOffBat: extraType == 'no_ball' ? additionalRuns : 0,
        extraType: extraType,
        extraRuns: extraRuns,
        completedRuns: additionalRuns,
      ),
    );
  }

  Future<void> _showWicket(ScoringProvider provider) async {
    String wicketType = 'bowled';
    int? dismissedId = provider.state?.currentStriker;
    int completedRuns = 0;
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Record wicket'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RadioGroup<String>(
                  groupValue: wicketType,
                  onChanged: (value) {
                    if (value == null) return;
                    setDialogState(() {
                      wicketType = value;
                      dismissedId = value == 'run_out'
                          ? dismissedId
                          : provider.state?.currentStriker;
                    });
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final type in const [
                        'bowled',
                        'caught',
                        'lbw',
                        'run_out',
                        'stumped',
                        'hit_wicket',
                      ])
                        RadioListTile<String>(
                          value: type,
                          title:
                              Text(type.replaceAll('_', ' ').toUpperCase()),
                        ),
                    ],
                  ),
                ),
                if (wicketType == 'run_out') ...[
                  const SizedBox(height: 8),
                  DropdownButtonFormField<int>(
                    initialValue: dismissedId,
                    decoration: const InputDecoration(labelText: 'Dismissed batter'),
                    items: [
                      if (provider.state?.currentStriker != null)
                        DropdownMenuItem(
                          value: provider.state!.currentStriker,
                          child: Text(provider.playerById(
                                  provider.state!.currentStriker!)?.name ??
                              'Striker'),
                        ),
                      if (provider.state?.currentNonStriker != null)
                        DropdownMenuItem(
                          value: provider.state!.currentNonStriker,
                          child: Text(provider.playerById(
                                  provider.state!.currentNonStriker!)?.name ??
                              'Non-striker'),
                        ),
                    ],
                    onChanged: (value) =>
                        setDialogState(() => dismissedId = value),
                  ),
                  const SizedBox(height: 12),
                  const Text('Completed runs before dismissal'),
                  Wrap(
                    spacing: 8,
                    children: List.generate(
                      7,
                      (runs) => ChoiceChip(
                        label: Text('$runs'),
                        selected: completedRuns == runs,
                        onSelected: (_) =>
                            setDialogState(() => completedRuns = runs),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Record'),
            ),
          ],
        ),
      ),
    );
    if (result != true) return;
    await _record(
      provider,
      DeliveryInput(
        wicketType: wicketType,
        dismissedPlayerId: dismissedId,
        completedRuns: completedRuns,
      ),
    );
  }

  Future<void> _showReplacementDialog(ScoringProvider provider) async {
    int? selectedId;
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Replacement batter'),
          content: DropdownButtonFormField<int>(
            initialValue: selectedId,
            decoration: const InputDecoration(labelText: 'Select batter'),
            items: provider.battingPlayers
                .where((player) => ScoringEngine.isEligibleReplacement(
                      playerId: player.playerId!,
                      battingSquad: provider.battingSquad,
                      dismissedPlayers: provider.state!.dismissedPlayers,
                      currentStriker: provider.state!.currentStriker,
                      currentNonStriker: provider.state!.currentNonStriker,
                    ))
                .map((player) => DropdownMenuItem(
                      value: player.playerId,
                      child: Text(player.name),
                    ))
                .toList(),
            onChanged: (value) => setDialogState(() => selectedId = value),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: selectedId == null
                  ? null
                  : () => Navigator.pop(dialogContext, true),
              child: const Text('Confirm'),
            ),
          ],
        ),
      ),
    );
    if (result == true && selectedId != null) {
      await provider.saveReplacementBatter(selectedId!);
    }
  }

  Future<void> _showNewBowlerDialog(ScoringProvider provider) async {
    int? selectedId;
    final oversByBowler = <int, int>{};
    for (final delivery in provider.deliveries) {
      oversByBowler[delivery.bowlerId] =
          oversByBowler[delivery.bowlerId] ?? 0;
    }
    for (final bowlerId in oversByBowler.keys.toList()) {
      final balls = provider.deliveries
          .where((delivery) => delivery.bowlerId == bowlerId)
          .where((delivery) => delivery.isLegal)
          .length;
      oversByBowler[bowlerId] = balls ~/ 6;
    }
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('New bowler'),
          content: DropdownButtonFormField<int>(
            initialValue: selectedId,
            decoration: const InputDecoration(labelText: 'Select bowler'),
            items: provider.bowlingPlayers
                .where((player) => ScoringEngine.isEligibleNewBowler(
                      bowlerId: player.playerId!,
                      previousBowler: provider.state!.currentBowler,
                      bowlingSquad: provider.bowlingSquad,
                      maximumOvers: provider.match!.overs,
                      oversByBowler: oversByBowler,
                    ))
                .map((player) => DropdownMenuItem(
                      value: player.playerId,
                      child: Text(player.name),
                    ))
                .toList(),
            onChanged: (value) => setDialogState(() => selectedId = value),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: selectedId == null
                  ? null
                  : () => Navigator.pop(dialogContext, true),
              child: const Text('Confirm'),
            ),
          ],
        ),
      ),
    );
    if (result == true && selectedId != null) {
      await provider.saveNewBowler(selectedId!);
    }
  }

  Future<void> _showSecondInningsDialog(ScoringProvider provider) async {
    int? strikerId;
    int? nonStrikerId;
    int? bowlerId;
    final match = provider.match!;
    final secondBattingId =
        match.battingFirst == match.teamAId ? match.teamBId : match.teamAId;
    final squads =
        await provider.matchRepository.squadsForMatch(match.matchId!);
    final battingIds = squads
        .where((item) => item.teamId == secondBattingId)
        .map((item) => item.playerId)
        .toSet();
    final bowlingIds = squads
        .where((item) => item.teamId == match.battingFirst)
        .map((item) => item.playerId)
        .toSet();
    final battingForSecond = (await provider.teamRepository
            .playersOfTeam(secondBattingId))
        .where((player) => battingIds.contains(player.playerId))
        .toList();
    final bowlingForSecond = (await provider.teamRepository
            .playersOfTeam(match.battingFirst!))
        .where((player) => bowlingIds.contains(player.playerId))
        .toList();
    if (!mounted) return;

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Start second innings'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                initialValue: strikerId,
                decoration: const InputDecoration(labelText: 'Striker'),
                items: battingForSecond
                    .map((player) => DropdownMenuItem(
                          value: player.playerId,
                          child: Text(player.name),
                        ))
                    .toList(),
                onChanged: (value) =>
                    setDialogState(() => strikerId = value),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: nonStrikerId,
                decoration: const InputDecoration(labelText: 'Non-striker'),
                items: battingForSecond
                    .map((player) => DropdownMenuItem(
                          value: player.playerId,
                          child: Text(player.name),
                        ))
                    .toList(),
                onChanged: (value) =>
                    setDialogState(() => nonStrikerId = value),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: bowlerId,
                decoration: const InputDecoration(labelText: 'Bowler'),
                items: bowlingForSecond
                    .map((player) => DropdownMenuItem(
                          value: player.playerId,
                          child: Text(player.name),
                        ))
                    .toList(),
                onChanged: (value) => setDialogState(() => bowlerId = value),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: strikerId == null ||
                      nonStrikerId == null ||
                      bowlerId == null ||
                      strikerId == nonStrikerId
                  ? null
                  : () => Navigator.pop(dialogContext, true),
              child: const Text('Start innings'),
            ),
          ],
        ),
      ),
    );
    if (result == true &&
        strikerId != null &&
        nonStrikerId != null &&
        bowlerId != null) {
      await provider.startSecondInnings(
        strikerId: strikerId!,
        nonStrikerId: nonStrikerId!,
        bowlerId: bowlerId!,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ScoringProvider>();
    final matchProvider = context.watch<MatchProvider>();
    final match = provider.match;
    final state = provider.state;
    if (provider.isLoading || match == null || state == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final battingName =
        matchProvider.teamsById[state.battingTeam]?.teamName ?? 'Batting';
    final bowlingName =
        matchProvider.teamsById[state.bowlingTeam]?.teamName ?? 'Bowling';
    final battingStats = BattingStatsCalculator.calculate(
      provider.deliveries,
      battingSquad: provider.battingSquad,
    );
    final bowlingStats =
        BowlingStatsCalculator.calculate(provider.deliveries);

    final striker = state.currentStriker == null
        ? null
        : battingStats[state.currentStriker];
    final nonStriker = state.currentNonStriker == null
        ? null
        : battingStats[state.currentNonStriker];
    final bowler = state.currentBowler == null
        ? null
        : bowlingStats[state.currentBowler];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Scoring'),
        actions: [
          IconButton(
            tooltip: 'Undo',
            onPressed: provider.isSaving ? null : () => provider.undoLastDelivery(),
            icon: const Icon(Icons.undo),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      '$battingName vs $bowlingName',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${state.totalRuns}/${state.totalWickets}',
                      style: Theme.of(context).textTheme.displayMedium?.copyWith(
                            color: CricketHubTheme.volt,
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    Text(
                      '${state.oversText} overs • CRR ${state.currentRunRate.toStringAsFixed(2)}',
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Innings ${state.innings} • ${match.overs} overs • '
                      '${state.inningsComplete ? state.completionReason : 'In progress'}',
                    ),
                    if (state.innings == 2) ...[
                      const Divider(),
                      Text('Target ${state.target ?? 0}'),
                      Text('Need ${state.runsRequired ?? 0} runs from '
                          '${state.ballsRemaining ?? 0} balls'),
                      Text(
                        'Required RR ${(state.requiredRunRate ?? 0).toStringAsFixed(2)}',
                      ),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      children: state.currentOverDeliveries.map((delivery) {
                        final item = delivery as dynamic;
                        String label = '${item.runsOffBat + item.extraRuns}';
                        if (item.extraType == 'wide') label = 'WD';
                        if (item.extraType == 'no_ball') label = 'NB';
                        if (item.isWicket == true) label = 'W';
                        return Chip(label: Text(label));
                      }).toList(),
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
                    Text('Batting',
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    _BatterRow(
                      provider: provider,
                      stats: striker,
                      striker: true,
                    ),
                    _BatterRow(
                      provider: provider,
                      stats: nonStriker,
                      striker: false,
                    ),
                    const Divider(),
                    Text('Bowling',
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    if (bowler != null)
                      Text(
                        '${provider.playerById(bowler.playerId)?.name ?? 'Bowler'}  '
                        '${bowler.oversText} • ${bowler.runsConceded} runs • '
                        '${bowler.wickets} wkts • Econ ${bowler.economyRate.toStringAsFixed(2)}',
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (provider.errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  provider.errorMessage!,
                  style: const TextStyle(color: CricketHubTheme.error),
                ),
              ),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.25,
              children: [
                for (final runs in const [0, 1, 2, 3, 4, 6])
                  ElevatedButton(
                    onPressed: provider.isSaving
                        ? null
                        : () => _record(
                              provider,
                              DeliveryInput(
                                runsOffBat: runs,
                                completedRuns: runs,
                                isBoundary: runs == 4 || runs == 6,
                              ),
                            ),
                    child: Text('$runs'),
                  ),
                OutlinedButton(
                  onPressed: provider.isSaving
                      ? null
                      : () => _showExtras(provider, 'wide'),
                  child: const Text('Wide'),
                ),
                OutlinedButton(
                  onPressed: provider.isSaving
                      ? null
                      : () => _showExtras(provider, 'no_ball'),
                  child: const Text('No-ball'),
                ),
                OutlinedButton(
                  onPressed: provider.isSaving
                      ? null
                      : () => _showExtras(provider, 'bye'),
                  child: const Text('Bye'),
                ),
                OutlinedButton(
                  onPressed: provider.isSaving
                      ? null
                      : () => _showExtras(provider, 'leg_bye'),
                  child: const Text('Leg-bye'),
                ),
                OutlinedButton(
                  onPressed: provider.isSaving
                      ? null
                      : () => _showWicket(provider),
                  child: const Text('Wicket'),
                ),
                OutlinedButton(
                  onPressed: provider.isSaving
                      ? null
                      : () => provider.undoLastDelivery(),
                  child: const Text('Undo'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BatterRow extends StatelessWidget {
  const _BatterRow({
    required this.provider,
    required this.stats,
    required this.striker,
  });

  final ScoringProvider provider;
  final BattingStats? stats;
  final bool striker;

  @override
  Widget build(BuildContext context) {
    final playerId = striker
        ? provider.state?.currentStriker
        : provider.state?.currentNonStriker;
    final name = playerId == null
        ? '-'
        : provider.playerById(playerId)?.name ?? 'Player';
    if (stats == null) return Text(name);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text(
        '${striker ? '* ' : ''}$name  ${stats!.runs} (${stats!.ballsFaced})  '
        '4s ${stats!.fours}  6s ${stats!.sixes}  '
        'SR ${stats!.strikeRate.toStringAsFixed(1)}',
      ),
    );
  }
}
