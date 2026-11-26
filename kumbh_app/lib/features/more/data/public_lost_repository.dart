import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/storage/app_database.dart';
import 'models/public_lost_report.dart';

abstract class PublicLostRepository {
  Future<List<PublicLostReport>> getPublicReports({
    int page = 1,
    int limit = 20,
    String? type,
    String? search,
  });
}

class HybridPublicLostRepository implements PublicLostRepository {
  final DioClient _dioClient;
  final AppDatabase _dbHelper;

  // In-memory cache for fast responsive display
  List<PublicLostReport> _cachedReports = [];

  HybridPublicLostRepository(this._dioClient, this._dbHelper);

  @override
  Future<List<PublicLostReport>> getPublicReports({
    int page = 1,
    int limit = 20,
    String? type,
    String? search,
  }) async {
    try {
      final response = await _dioClient.getPublicLostFoundReports(
        page: page,
        limit: limit,
        type: type,
        search: search,
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        List<dynamic> items = [];
        if (data is Map<String, dynamic> && data['data'] is List) {
          items = data['data'] as List<dynamic>;
        } else if (data is List) {
          items = data;
        }

        final parsed = items
            .map((item) => PublicLostReport.fromMap(item as Map<String, dynamic>))
            .toList();

        // Update cache
        if (page == 1 && (search == null || search.isEmpty) && (type == null || type == 'All')) {
          _cachedReports = parsed;
          _persistToLocalDb(parsed);
        }

        return parsed;
      }
    } catch (e) {
      debugPrint('PublicLostRepository network fetch failed, using offline fallback: $e');
    }

    // Offline fallback from database or cache
    return _getLocalFallbackReports(type: type, search: search);
  }

  Future<void> _persistToLocalDb(List<PublicLostReport> reports) async {
    try {
      final db = await _dbHelper.database;
      await db.execute('''
        CREATE TABLE IF NOT EXISTS public_cached_reports (
          id INTEGER PRIMARY KEY,
          report_type TEXT,
          person_or_item_name TEXT,
          description TEXT,
          age INTEGER,
          gender TEXT,
          last_seen_location TEXT,
          image_url TEXT,
          status TEXT,
          created_at TEXT
        )
      ''');

      final batch = db.batch();
      for (final r in reports) {
        batch.insert(
          'public_cached_reports',
          r.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    } catch (e) {
      debugPrint('Failed to cache public reports in sqlite: $e');
    }
  }

  Future<List<PublicLostReport>> _getLocalFallbackReports({
    String? type,
    String? search,
  }) async {
    try {
      final db = await _dbHelper.database;
      final tables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name='public_cached_reports'",
      );
      if (tables.isNotEmpty) {
        String query = "SELECT * FROM public_cached_reports WHERE 1=1";
        final params = <dynamic>[];

        if (type != null && type.isNotEmpty && type != 'All') {
          final normType = type.toUpperCase().replaceAll(' ', '_');
          query += " AND UPPER(REPLACE(report_type, ' ', '_')) = ?";
          params.add(normType);
        }

        if (search != null && search.trim().isNotEmpty) {
          query += " AND (person_or_item_name LIKE ? OR description LIKE ? OR last_seen_location LIKE ?)";
          final term = '%${search.trim()}%';
          params.addAll([term, term, term]);
        }

        query += " ORDER BY id DESC";

        final rows = await db.rawQuery(query, params);
        if (rows.isNotEmpty) {
          return rows.map((r) => PublicLostReport.fromMap(r)).toList();
        }
      }
    } catch (_) {}

    // In-memory cache fallback
    if (_cachedReports.isNotEmpty) {
      return _filterReports(_cachedReports, type: type, search: search);
    }

    // Safe offline fallback: return empty list rather than fabricated demo records
    return [];
  }

  List<PublicLostReport> _filterReports(
    List<PublicLostReport> source, {
    String? type,
    String? search,
  }) {
    return source.where((r) {
      if (type != null && type.isNotEmpty && type != 'All') {
        final norm = type.toUpperCase().replaceAll(' ', '_');
        if (r.reportType.toUpperCase().replaceAll(' ', '_') != norm) {
          return false;
        }
      }
      if (search != null && search.trim().isNotEmpty) {
        final s = search.toLowerCase();
        final matchesName = r.personOrItemName.toLowerCase().contains(s);
        final matchesLoc = r.lastSeenLocation.toLowerCase().contains(s);
        final matchesDesc = r.description.toLowerCase().contains(s);
        if (!matchesName && !matchesLoc && !matchesDesc) {
          return false;
        }
      }
      return true;
    }).toList();
  }
}
