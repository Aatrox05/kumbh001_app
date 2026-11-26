import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'db_tables.dart';

class AppDatabase {
  AppDatabase._internal();

  static final AppDatabase _instance = AppDatabase._internal();
  factory AppDatabase() => _instance;

  Database? _database;

  Database get db {
    if (_database == null) {
      throw StateError("Database is not initialized. Call AppDatabase().init() first.");
    }
    return _database!;
  }

  Future<Database> get database async {
    if (_database != null) return _database!;
    await init();
    return _database!;
  }

  Future<void> init() async {
    if (_database != null) return;

    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'kumbh_mela.db');

    _database = await openDatabase(
      path,
      version: 6,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // 1. Places table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS ${DbTables.places} (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        image_url TEXT,
        distance_km REAL,
        crowd_level TEXT,
        category TEXT,
        description TEXT,
        latitude REAL,
        longitude REAL,
        address TEXT,
        opening_hours TEXT,
        is_verified INTEGER DEFAULT 1
      )
    ''');

    // 2. Events table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS ${DbTables.events} (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        location_name TEXT,
        start_time TEXT,
        end_time TEXT,
        audio_url TEXT,
        description TEXT,
        image_url TEXT,
        category TEXT,
        latitude REAL,
        longitude REAL,
        organizer TEXT,
        is_verified INTEGER DEFAULT 1
      )
    ''');

    // 3. Announcements table — includes status column for soft-delete support and source metadata
    await db.execute('''
      CREATE TABLE IF NOT EXISTS ${DbTables.announcements} (
        id INTEGER PRIMARY KEY,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        priority TEXT DEFAULT 'NORMAL',
        category TEXT DEFAULT 'GENERAL',
        target_group TEXT DEFAULT 'ALL',
        published_at TEXT,
        expires_at TEXT,
        source_name TEXT,
        source_url TEXT,
        source_type TEXT DEFAULT 'OFFICIAL_GOVERNMENT',
        document_url TEXT,
        content_hash TEXT,
        version INTEGER DEFAULT 1,
        is_read INTEGER DEFAULT 0,
        status TEXT DEFAULT 'ACTIVE'
      )
    ''');

    // 4. Emergency Contacts table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS ${DbTables.contacts} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        phone TEXT NOT NULL,
        type TEXT DEFAULT 'PERSONAL'
      )
    ''');

    // 5. Lost & Found reports table — includes image_base64 for photo upload and cloud tracking
    await db.execute('''
      CREATE TABLE IF NOT EXISTS ${DbTables.lostFound} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        server_id INTEGER,
        client_reference_id TEXT,
        name TEXT NOT NULL,
        age INTEGER,
        gender TEXT,
        location TEXT,
        contact TEXT,
        description TEXT,
        is_lost INTEGER,
        image_base64 TEXT,
        image_url TEXT,
        status TEXT DEFAULT 'WAITING_TO_UPLOAD',
        created_at TEXT,
        synced INTEGER DEFAULT 0
      )
    ''');

    // 6. Emergency Facilities table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS emergency_facilities (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        phone TEXT NOT NULL,
        secondary_phone TEXT,
        address TEXT NOT NULL,
        latitude REAL,
        longitude REAL,
        capacity INTEGER,
        current_status TEXT,
        is_verified INTEGER DEFAULT 1
      )
    ''');

    // 7. Sync State table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS sync_state (
        key TEXT PRIMARY KEY,
        value TEXT
      )
    ''');

    // 8. Performance Indexes for instant database queries
    await db.execute('CREATE INDEX IF NOT EXISTS idx_places_cat ON places(category, crowd_level, is_verified)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_events_cat ON events(category, is_verified)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_announcements_cat ON announcements(category, status)');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // 1. Ensure all core tables exist (non-destructive if already created)
    await _onCreate(db, newVersion);

    // 2. Incremental column migrations — preserve user data across schema changes
    if (oldVersion < 2) {
      // v1 → v2: Add image_base64 to lost_found_reports if missing
      await _addColumnIfNotExists(db, DbTables.lostFound, 'image_base64', 'TEXT');
    }
    if (oldVersion < 3) {
      // v2 → v3: Add status column to announcements
      await _addColumnIfNotExists(db, DbTables.announcements, 'status', "TEXT DEFAULT 'ACTIVE'");
    }
    if (oldVersion < 4) {
      // v3 → v4: Add is_verified to emergency_facilities
      await _addColumnIfNotExists(db, 'emergency_facilities', 'is_verified', 'INTEGER DEFAULT 1');
    }
    if (oldVersion < 5) {
      // v4 → v5: Add source_url, source_type, document_url, content_hash to announcements
      await _addColumnIfNotExists(db, DbTables.announcements, 'source_url', 'TEXT');
      await _addColumnIfNotExists(db, DbTables.announcements, 'source_type', "TEXT DEFAULT 'OFFICIAL_GOVERNMENT'");
      await _addColumnIfNotExists(db, DbTables.announcements, 'document_url', 'TEXT');
      await _addColumnIfNotExists(db, DbTables.announcements, 'content_hash', 'TEXT');
    }
    if (oldVersion < 6) {
      await _addColumnIfNotExists(db, DbTables.lostFound, 'server_id', 'INTEGER');
      await _addColumnIfNotExists(db, DbTables.lostFound, 'client_reference_id', 'TEXT');
      await _addColumnIfNotExists(db, DbTables.lostFound, 'status', "TEXT DEFAULT 'WAITING_TO_UPLOAD'");
      await _addColumnIfNotExists(db, DbTables.lostFound, 'image_url', 'TEXT');
      await _addColumnIfNotExists(db, DbTables.lostFound, 'created_at', 'TEXT');
    }
  }

  Future<void> _addColumnIfNotExists(
      Database db, String table, String column, String type) async {
    try {
      final cols = await db.rawQuery('PRAGMA table_info($table)');
      final exists = cols.any((c) => c['name'] == column);
      if (!exists) {
        await db.execute('ALTER TABLE $table ADD COLUMN $column $type');
      }
    } catch (_) {
      // Table may not exist yet — ignore
    }
  }

  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}
