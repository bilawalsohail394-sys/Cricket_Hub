import 'package:flutter/material.dart';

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
    return Scaffold(
      appBar: AppBar(title: Text(tab.label)),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              tab.icon,
              size: 56,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(tab.label, style: Theme.of(context).textTheme.headlineSmall),
          ],
        ),
      ),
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
