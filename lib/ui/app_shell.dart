import 'package:flutter/material.dart';
import 'player_team_screen.dart';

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
      2 => _PlaceholderScreen(
        title: tab.label,
        icon: tab.icon,
        message: 'Match features will be available on Day 3.',
      ),
      3 => _PlaceholderScreen(
        title: tab.label,
        icon: tab.icon,
        message: 'Statistics will be available in future modules.',
      ),
      _ => _PlaceholderScreen(
        title: tab.label,
        icon: tab.icon,
        message: 'Welcome to CRICKETHUB.',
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
