import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/app_providers.dart';
import '../core/theme.dart';
import 'matches_screen.dart';
import 'player_team_screen.dart';
import 'match_setup_screen.dart';
import 'player_stats_screen.dart';
import 'live_scoring_preview_screen.dart';
import '../data/repositories/delivery_repository.dart';
import '../data/models/delivery.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}
class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  static const List<_AppTab> _tabs = [
    _AppTab(label: 'Home', icon: Icons.home_outlined),
    _AppTab(label: 'Players/Teams', icon: Icons.groups_outlined),
    _AppTab(label: 'Matches', icon: Icons.sports_cricket_outlined),
    _AppTab(label: 'Stats', icon: Icons.bar_chart_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    bool hasProviders = true;
    try {
      context.read<MatchProvider>();
    } catch (_) {
      hasProviders = false;
    }
    final body = switch (_selectedIndex) {
      1 => const PlayerTeamScreen(),
      2 => const MatchesScreen(),
      3 => hasProviders
          ? const PlayerStatsScreen()
          : const _ProviderFreePlaceholder(
              title: 'Stats',
              icon: Icons.bar_chart_outlined,
            ),
      _ => hasProviders
          ? const _HomeScreen()
          : const _ProviderFreePlaceholder(
              title: 'Home',
              icon: Icons.home_outlined,
            ),
    };
    return Scaffold(
      body: SafeArea(child: body),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        destinations: [
          for (final item in _tabs)
            NavigationDestination(icon: Icon(item.icon), label: item.label),
        ],
      ),
    );
  }
}

class _AppTab {
  const _AppTab({required this.label, required this.icon});

  final String label;
  final IconData icon;
}

class _ProviderFreePlaceholder extends StatelessWidget {
  const _ProviderFreePlaceholder({
    required this.title,
    required this.icon,
  });

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: CricketHubTheme.volt),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.headlineSmall),
          ],
        ),
      );
}

class _DashboardStat extends StatelessWidget {
  const _DashboardStat(this.label, this.value, this.icon);

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 160,
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: CricketHubTheme.volt),
                const SizedBox(height: 8),
                Text(value,
                    style: const TextStyle(
                        fontWeight: FontWeight.w900, fontSize: 20)),
                Text(label),
              ],
            ),
          ),
        ),
      );
}

class _HomeScreen extends StatelessWidget {
  const _HomeScreen();

  @override
  Widget build(BuildContext context) {
    final matchProvider = context.watch<MatchProvider>();
    final playerProvider = context.watch<PlayerProvider>();
    final teamProvider = context.watch<TeamProvider>();
    final deliveryRepository = context.read<DeliveryRepository>();
    final inProgress = matchProvider.matches
        .where((match) =>
            match.status == 'live' || match.status == 'in_progress')
        .toList();
    final recent = matchProvider.matches.take(3).toList();

    return FutureBuilder<List<Delivery>>(
      future: () async {
        final lists = await Future.wait(
          matchProvider.matches.map(
            (match) =>
                deliveryRepository.deliveriesForMatch(match.matchId!),
          ),
        );
        return lists.expand((items) => items).toList(growable: false);
      }(),
      builder: (context, snapshot) {
        final deliveries = snapshot.data ?? const <Delivery>[];
        final runTotals = <int, int>{};
        final wicketTotals = <int, int>{};
        for (final delivery in deliveries) {
          runTotals[delivery.strikerId] =
              (runTotals[delivery.strikerId] ?? 0) +
                  (delivery.extraType == null ||
                          delivery.extraType == 'no_ball'
                      ? delivery.runsOffBat
                      : 0);
          if (delivery.isWicket &&
              delivery.wicketType != null &&
              delivery.wicketType != 'run_out') {
            wicketTotals[delivery.bowlerId] =
                (wicketTotals[delivery.bowlerId] ?? 0) + 1;
          }
        }
        int topId(Map<int, int> values) => values.isEmpty
            ? 0
            : values.entries
                .reduce((a, b) => a.value >= b.value ? a : b)
                .key;
        String playerName(int id) =>
            playerProvider.players
                .where((player) => player.playerId == id)
                .firstOrNull
                ?.name ??
            'No recorded performance';

        final topRunsId = topId(runTotals);
        final topWicketsId = topId(wicketTotals);
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 8),
            Text(
              'CRICKETHUB.',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
            const Text('YOUR GAME. YOUR STATS.'),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ready to play?',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    const SizedBox(height: 6),
                    const Text('Create or resume a cricket match'),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          matchProvider.resetSetup();
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const MatchSetupScreen(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.add),
                        label: const Text('New Match'),
                      ),
                    ),
                    if (inProgress.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final match = inProgress.first;
                            await matchProvider.resumeMatch(match);
                            if (!context.mounted) return;
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    const LiveScoringPreviewScreen(),
                              ),
                            );
                          },
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('Resume Match'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _DashboardStat(
                    'Players', '${playerProvider.players.length}', Icons.person),
                _DashboardStat(
                    'Teams', '${teamProvider.teams.length}', Icons.groups),
                _DashboardStat(
                    'Matches', '${matchProvider.matches.length}', Icons.sports_cricket),
                _DashboardStat(
                    'Completed',
                    '${matchProvider.matches.where((match) => match.status == 'completed').length}',
                    Icons.check_circle),
              ],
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
                    Text(topRunsId == 0
                        ? 'Top run scorer: No recorded performance'
                        : 'Top run scorer: ${playerName(topRunsId)} (${runTotals[topRunsId]} runs)'),
                    Text(topWicketsId == 0
                        ? 'Top wicket taker: No recorded performance'
                        : 'Top wicket taker: ${playerName(topWicketsId)} (${wicketTotals[topWicketsId]} wickets)'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text('Recent matches',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
            const SizedBox(height: 8),
            if (recent.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No matches recorded yet'),
                ),
              )
            else
              for (final match in recent)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text(
                      '${matchProvider.teamsById[match.teamAId]?.teamName ?? 'Team A'} '
                      'vs ${matchProvider.teamsById[match.teamBId]?.teamName ?? 'Team B'}',
                    ),
                    subtitle: Text(
                      '${match.overs} overs • ${match.status == 'completed' ? (match.result ?? 'Completed') : 'In progress'}',
                    ),
                  ),
                ),
          ],
        );
      },
    );
  }
}
