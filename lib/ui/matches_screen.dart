import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../data/models/cricket_match.dart';
import '../logic/app_providers.dart';
import 'live_scoring_preview_screen.dart';
import 'match_setup_screen.dart';
import 'opening_lineup_screen.dart';
import 'scorecard_screen.dart';

class MatchesScreen extends StatefulWidget {
  const MatchesScreen({super.key});

  @override
  State<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends State<MatchesScreen> {
  String filter = 'All';

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MatchProvider>();
    final filtered = provider.matches.where((match) {
      if (filter == 'All') return true;
      if (filter == 'In Progress') return match.status == 'live' || match.status == 'in_progress';
      return match.status == 'completed';
    }).toList();

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          provider.resetSetup();
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const MatchSetupScreen()),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('New Match'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
          children: [
            Text(
              'Matches',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 4),
            const Text('Your game starts here'),
            const SizedBox(height: 14),
            Text(
              '${provider.matches.length} match${provider.matches.length == 1 ? '' : 'es'}',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: CricketHubTheme.volt,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'All', label: Text('All')),
                ButtonSegment(value: 'In Progress', label: Text('In Progress')),
                ButtonSegment(value: 'Completed', label: Text('Completed')),
              ],
              selected: {filter},
              onSelectionChanged: (value) => setState(() => filter = value.first),
            ),
            const SizedBox(height: 16),
            if (provider.isLoading)
              const Center(child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ))
            else if (filtered.isEmpty)
              const _EmptyMatches()
            else
              for (final match in filtered)
                _MatchCard(
                  match: match,
                  provider: provider,
                  onResume: () => _resume(context, provider, match),
                ),
          ],
        ),
      ),
    );
  }

  Future<void> _resume(
    BuildContext context,
    MatchProvider provider,
    CricketMatch match,
  ) async {
    if (match.status == 'completed') {
      if (!context.mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ScorecardScreen(matchId: match.matchId!),
        ),
      );
      return;
    }
    await provider.resumeMatch(match);
    if (!context.mounted) return;
    final lineupMissing = match.openingStrikerId == null ||
        match.openingNonStrikerId == null ||
        match.openingBowlerId == null;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => lineupMissing
            ? const OpeningLineupScreen()
            : const LiveScoringPreviewScreen(),
      ),
    );
  }
}

class _MatchCard extends StatelessWidget {
  const _MatchCard({
    required this.match,
    required this.provider,
    required this.onResume,
  });

  final CricketMatch match;
  final MatchProvider provider;
  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    final teamAName =
        provider.teamsById[match.teamAId]?.teamName ?? 'Team ${match.teamAId}';
    final teamBName =
        provider.teamsById[match.teamBId]?.teamName ?? 'Team ${match.teamBId}';
    final isLive = match.status == 'live' || match.status == 'in_progress';
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onResume,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(child: Text(teamAName, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w900))),
                  const Text('VS', style: TextStyle(color: CricketHubTheme.volt, fontWeight: FontWeight.w900)),
                  Expanded(child: Text(teamBName, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w900))),
                ],
              ),
              const SizedBox(height: 12),
              Text('${match.overs} overs • ${DateFormat('dd MMM yyyy, HH:mm').format(match.matchDate)}'),
              const SizedBox(height: 10),
              if (match.status == 'completed' && match.result != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    match.result!,
                    style: const TextStyle(
                      color: CricketHubTheme.volt,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: isLive ? CricketHubTheme.mutedVolt : CricketHubTheme.elevatedCarbon,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isLive ? Icons.play_circle_fill : Icons.check_circle,
                          size: 14,
                          color: isLive ? CricketHubTheme.volt : CricketHubTheme.secondaryTextDark,
                        ),
                        const SizedBox(width: 6),
                        Text(isLive ? 'IN PROGRESS' : 'COMPLETED'),
                      ],
                    ),
                  ),
                  if (isLive)
                    TextButton(onPressed: onResume, child: const Text('Resume Match')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyMatches extends StatelessWidget {
  const _EmptyMatches();

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        children: [
          const Icon(Icons.sports_cricket, size: 56, color: CricketHubTheme.volt),
          const SizedBox(height: 12),
          const Text(
            'No matches yet',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          const Text(
            'Start a new match and build your opening lineup.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}
