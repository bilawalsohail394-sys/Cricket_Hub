import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/app_providers.dart';
import 'matches_screen.dart';
import 'player_team_screen.dart';
import 'match_setup_screen.dart';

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
    final tab = _tabs[_selectedIndex];
    final body = switch (_selectedIndex) {
      1 => const PlayerTeamScreen(),
      2 => const MatchesScreen(),
      3 => _PlaceholderScreen(
        title: tab.label,
        icon: tab.icon,
        message: 'Statistics will be available in future modules.',
      ),
      _ => const _HomeScreen(),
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

class _HomeScreen extends StatelessWidget {
  const _HomeScreen();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
                  const Text('Create and resume cricket matches'),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        final matchProvider = context.read<MatchProvider>();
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
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlaceholderScreen extends StatelessWidget {
  const _PlaceholderScreen({
    required this.title,
    required this.icon,
    required this.message,
  });

  final String title;
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'CRICKET',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w900,
              ),
            ),
            Icon(icon, size: 56, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text(title, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
