import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();
  static const int _version = 3;
  Database? _database;

  Future<Database> get database async {
    final cached = _database;
    if (cached != null) {
      return cached;
    }

    final databasePath = await getDatabasesPath();
    final opened = await _open(
      factory: databaseFactory,
      path: join(databasePath, 'cricket_hub.db'),
    );
    _database = opened;
    return opened;
  }

  static Future<Database> openForTesting({
    required DatabaseFactory factory,
    required String path,
  }) => _open(factory: factory, path: path);

  static Future<Database> _open({
    required DatabaseFactory factory,
    required String path,
  }) => factory.openDatabase(
    path,
    options: OpenDatabaseOptions(
      version: _version,
      onConfigure: (database) async {
        await database.execute('PRAGMA foreign_keys = ON');
      },
      onUpgrade: (database, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await database.execute(
            "ALTER TABLE Matches ADD COLUMN toss_decision TEXT "
            "CHECK (toss_decision IN ('bat', 'bowl'))",
          );
          await database.execute(
            'ALTER TABLE Matches ADD COLUMN opening_striker_id INTEGER '
            'REFERENCES Players(player_id) ON DELETE SET NULL',
          );
          await database.execute(
            'ALTER TABLE Matches ADD COLUMN opening_non_striker_id INTEGER '
            'REFERENCES Players(player_id) ON DELETE SET NULL',
          );
          await database.execute(
            'ALTER TABLE Matches ADD COLUMN opening_bowler_id INTEGER '
            'REFERENCES Players(player_id) ON DELETE SET NULL',
          );
        }
        if (oldVersion < 3) {
          await database.execute(
            'ALTER TABLE Deliveries ADD COLUMN completed_runs INTEGER '
            'NOT NULL DEFAULT 0 CHECK (completed_runs >= 0)',
          );
          await database.execute(
            'ALTER TABLE Deliveries ADD COLUMN is_boundary INTEGER '
            'NOT NULL DEFAULT 0 CHECK (is_boundary IN (0, 1))',
          );
          await database.execute('''
            CREATE TABLE InningsLineups (
              match_id INTEGER NOT NULL,
              innings INTEGER NOT NULL CHECK (innings IN (1, 2)),
              batting_team_id INTEGER NOT NULL,
              bowling_team_id INTEGER NOT NULL,
              opening_striker_id INTEGER NOT NULL,
              opening_non_striker_id INTEGER NOT NULL,
              opening_bowler_id INTEGER NOT NULL,
              PRIMARY KEY (match_id, innings),
              FOREIGN KEY (match_id) REFERENCES Matches(match_id) ON DELETE CASCADE,
              FOREIGN KEY (batting_team_id) REFERENCES Teams(team_id) ON DELETE RESTRICT,
              FOREIGN KEY (bowling_team_id) REFERENCES Teams(team_id) ON DELETE RESTRICT,
              FOREIGN KEY (opening_striker_id) REFERENCES Players(player_id) ON DELETE RESTRICT,
              FOREIGN KEY (opening_non_striker_id) REFERENCES Players(player_id) ON DELETE RESTRICT,
              FOREIGN KEY (opening_bowler_id) REFERENCES Players(player_id) ON DELETE RESTRICT
            )
          ''');
          await database.execute('''
            CREATE TABLE InningsSelections (
              match_id INTEGER NOT NULL,
              innings INTEGER NOT NULL,
              after_delivery_id INTEGER NOT NULL,
              selection_type TEXT NOT NULL CHECK (
                selection_type IN ('replacement_batter', 'new_bowler')
              ),
              player_id INTEGER NOT NULL,
              PRIMARY KEY (match_id, innings, after_delivery_id, selection_type),
              FOREIGN KEY (match_id) REFERENCES Matches(match_id) ON DELETE CASCADE,
              FOREIGN KEY (after_delivery_id) REFERENCES Deliveries(delivery_id) ON DELETE CASCADE,
              FOREIGN KEY (player_id) REFERENCES Players(player_id) ON DELETE RESTRICT
            )
          ''');
        }
      },
      onCreate: (database, version) async {
        await database.execute('''
          CREATE TABLE Players (
            player_id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL CHECK (length(trim(name)) > 0),
            age INTEGER CHECK (age IS NULL OR age BETWEEN 1 AND 120),
            role TEXT NOT NULL CHECK (role IN ('Batter', 'Bowler', 'All-rounder', 'Wicketkeeper')),
            batting_style TEXT,
            bowling_style TEXT,
            jersey_number INTEGER CHECK (jersey_number IS NULL OR jersey_number >= 0)
          )
        ''');
        await database.execute('''
          CREATE TABLE Teams (
            team_id INTEGER PRIMARY KEY AUTOINCREMENT,
            team_name TEXT NOT NULL UNIQUE CHECK (length(trim(team_name)) > 0),
            captain_id INTEGER,
            vice_captain_id INTEGER,
            FOREIGN KEY (captain_id) REFERENCES Players(player_id) ON DELETE SET NULL,
            FOREIGN KEY (vice_captain_id) REFERENCES Players(player_id) ON DELETE SET NULL
          )
        ''');
        await database.execute('''
          CREATE TABLE TeamPlayers (
            team_id INTEGER NOT NULL,
            player_id INTEGER NOT NULL,
            PRIMARY KEY (team_id, player_id),
            FOREIGN KEY (team_id) REFERENCES Teams(team_id) ON DELETE CASCADE,
            FOREIGN KEY (player_id) REFERENCES Players(player_id) ON DELETE CASCADE
          )
        ''');
        await database.execute('''
          CREATE TABLE Matches (
            match_id INTEGER PRIMARY KEY AUTOINCREMENT,
            team_a_id INTEGER NOT NULL,
            team_b_id INTEGER NOT NULL,
            overs INTEGER NOT NULL CHECK (overs > 0),
            toss_winner INTEGER,
            toss_decision TEXT CHECK (toss_decision IN ('bat', 'bowl')),
            batting_first INTEGER,
            opening_striker_id INTEGER,
            opening_non_striker_id INTEGER,
            opening_bowler_id INTEGER,
            result TEXT,
            match_date TEXT NOT NULL,
            status TEXT NOT NULL DEFAULT 'scheduled'
              CHECK (status IN ('scheduled', 'live', 'in_progress', 'completed')),
            CHECK (team_a_id != team_b_id),
            FOREIGN KEY (team_a_id) REFERENCES Teams(team_id) ON DELETE RESTRICT,
            FOREIGN KEY (team_b_id) REFERENCES Teams(team_id) ON DELETE RESTRICT,
            FOREIGN KEY (toss_winner) REFERENCES Teams(team_id) ON DELETE SET NULL,
            FOREIGN KEY (batting_first) REFERENCES Teams(team_id) ON DELETE SET NULL,
            FOREIGN KEY (opening_striker_id) REFERENCES Players(player_id) ON DELETE SET NULL,
            FOREIGN KEY (opening_non_striker_id) REFERENCES Players(player_id) ON DELETE SET NULL,
            FOREIGN KEY (opening_bowler_id) REFERENCES Players(player_id) ON DELETE SET NULL
          )
        ''');
        await database.execute('''
          CREATE TABLE MatchSquads (
            match_id INTEGER NOT NULL,
            team_id INTEGER NOT NULL,
            player_id INTEGER NOT NULL,
            PRIMARY KEY (match_id, team_id, player_id),
            FOREIGN KEY (match_id) REFERENCES Matches(match_id) ON DELETE CASCADE,
            FOREIGN KEY (team_id) REFERENCES Teams(team_id) ON DELETE CASCADE,
            FOREIGN KEY (player_id) REFERENCES Players(player_id) ON DELETE CASCADE
          )
        ''');
        await database.execute('''
          CREATE TABLE Deliveries (
            delivery_id INTEGER PRIMARY KEY AUTOINCREMENT,
            match_id INTEGER NOT NULL,
            innings INTEGER NOT NULL CHECK (innings IN (1, 2)),
            over_no INTEGER NOT NULL CHECK (over_no >= 0),
            ball_no INTEGER NOT NULL CHECK (ball_no >= 1 AND ball_no <= 6),
            striker_id INTEGER NOT NULL,
            non_striker_id INTEGER NOT NULL,
            bowler_id INTEGER NOT NULL,
            runs_off_bat INTEGER NOT NULL DEFAULT 0 CHECK (runs_off_bat >= 0),
            extra_type TEXT CHECK (extra_type IN ('wide', 'no_ball', 'bye', 'leg_bye')),
            extra_runs INTEGER NOT NULL DEFAULT 0 CHECK (extra_runs >= 0),
            is_wicket INTEGER NOT NULL DEFAULT 0 CHECK (is_wicket IN (0, 1)),
            wicket_type TEXT CHECK (wicket_type IN ('bowled', 'caught', 'lbw', 'run_out', 'stumped', 'hit_wicket')),
            dismissed_player_id INTEGER,
            is_legal INTEGER NOT NULL DEFAULT 1 CHECK (is_legal IN (0, 1)),
            completed_runs INTEGER NOT NULL DEFAULT 0 CHECK (completed_runs >= 0),
            is_boundary INTEGER NOT NULL DEFAULT 0 CHECK (is_boundary IN (0, 1)),
            CHECK (
              (is_wicket = 0 AND wicket_type IS NULL AND dismissed_player_id IS NULL)
              OR (is_wicket = 1 AND wicket_type IS NOT NULL AND dismissed_player_id IS NOT NULL)
            ),
            CHECK (
              (extra_type IN ('wide', 'no_ball') AND is_legal = 0)
              OR (extra_type IN ('bye', 'leg_bye') AND is_legal = 1)
              OR (extra_type IS NULL AND is_legal = 1)
            ),
            CHECK (
              extra_type != 'wide'
              OR wicket_type IS NULL
              OR wicket_type IN ('stumped', 'run_out', 'hit_wicket')
            ),
            FOREIGN KEY (match_id) REFERENCES Matches(match_id) ON DELETE CASCADE,
            FOREIGN KEY (striker_id) REFERENCES Players(player_id) ON DELETE RESTRICT,
            FOREIGN KEY (non_striker_id) REFERENCES Players(player_id) ON DELETE RESTRICT,
            FOREIGN KEY (bowler_id) REFERENCES Players(player_id) ON DELETE RESTRICT,
            FOREIGN KEY (dismissed_player_id) REFERENCES Players(player_id) ON DELETE RESTRICT
          )
        ''');
        await database.execute(
          'CREATE INDEX idx_deliveries_match_innings '
          'ON Deliveries(match_id, innings)',
        );
        await database.execute('''
          CREATE TABLE InningsLineups (
            match_id INTEGER NOT NULL,
            innings INTEGER NOT NULL CHECK (innings IN (1, 2)),
            batting_team_id INTEGER NOT NULL,
            bowling_team_id INTEGER NOT NULL,
            opening_striker_id INTEGER NOT NULL,
            opening_non_striker_id INTEGER NOT NULL,
            opening_bowler_id INTEGER NOT NULL,
            PRIMARY KEY (match_id, innings),
            FOREIGN KEY (match_id) REFERENCES Matches(match_id) ON DELETE CASCADE,
            FOREIGN KEY (batting_team_id) REFERENCES Teams(team_id) ON DELETE RESTRICT,
            FOREIGN KEY (bowling_team_id) REFERENCES Teams(team_id) ON DELETE RESTRICT,
            FOREIGN KEY (opening_striker_id) REFERENCES Players(player_id) ON DELETE RESTRICT,
            FOREIGN KEY (opening_non_striker_id) REFERENCES Players(player_id) ON DELETE RESTRICT,
            FOREIGN KEY (opening_bowler_id) REFERENCES Players(player_id) ON DELETE RESTRICT
          )
        ''');
        await database.execute('''
          CREATE TABLE InningsSelections (
            match_id INTEGER NOT NULL,
            innings INTEGER NOT NULL,
            after_delivery_id INTEGER NOT NULL,
            selection_type TEXT NOT NULL CHECK (
              selection_type IN ('replacement_batter', 'new_bowler')
            ),
            player_id INTEGER NOT NULL,
            PRIMARY KEY (match_id, innings, after_delivery_id, selection_type),
            FOREIGN KEY (match_id) REFERENCES Matches(match_id) ON DELETE CASCADE,
            FOREIGN KEY (after_delivery_id) REFERENCES Deliveries(delivery_id) ON DELETE CASCADE,
            FOREIGN KEY (player_id) REFERENCES Players(player_id) ON DELETE RESTRICT
          )
        ''');
      },
    ),
  );
}
