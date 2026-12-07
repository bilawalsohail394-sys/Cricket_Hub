import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:cricket_hub/data/database_helper.dart';

Future<Database> createTestDatabase() => DatabaseHelper.openForTesting(
  factory: databaseFactoryFfi,
  path: inMemoryDatabasePath,
);
