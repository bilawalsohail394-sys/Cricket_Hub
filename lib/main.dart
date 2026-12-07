import 'package:flutter/material.dart';

import 'core/theme.dart';
import 'data/database_helper.dart';
import 'logic/app_providers.dart';
import 'ui/app_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final database = await DatabaseHelper.instance.database;

  runApp(AppProviders(database: database, child: const CricketHubApp()));
}

class CricketHubApp extends StatelessWidget {
  const CricketHubApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CricketHub',
      theme: CricketHubTheme.light,
      darkTheme: CricketHubTheme.dark,
      themeMode: ThemeMode.system,
      home: const AppShell(),
    );
  }
}
