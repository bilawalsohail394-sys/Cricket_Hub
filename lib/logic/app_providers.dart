import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:sqflite/sqflite.dart';

import '../data/repositories/delivery_repository.dart';
import '../data/repositories/match_repository.dart';
import '../data/repositories/player_repository.dart';
import '../data/repositories/team_repository.dart';

class AppProviders extends StatelessWidget {
  const AppProviders({required this.database, required this.child, super.key});

  final Database database;
  final Widget child;

  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: <SingleChildWidget>[
      Provider<Database>.value(value: database),
      Provider<PlayerRepository>(
        create: (_) => PlayerRepository(database: database),
      ),
      Provider<TeamRepository>(
        create: (_) => TeamRepository(database: database),
      ),
      Provider<MatchRepository>(
        create: (_) => MatchRepository(database: database),
      ),
      Provider<DeliveryRepository>(
        create: (_) => DeliveryRepository(database: database),
      ),
    ],
    child: child,
  );
}
