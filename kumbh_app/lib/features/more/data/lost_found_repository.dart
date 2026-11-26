import '../../../core/storage/app_database.dart';
import 'lost_found_report_model.dart';

abstract class LostFoundRepository {
  Future<List<LostFoundReport>> getReports();
  Future<List<LostFoundReport>> getUnsyncedReports();
  Future<int> insertReport(LostFoundReport report);
  Future<int> markAsSynced(
    int id, {
    int? serverId,
    String? status,
    String? imageUrl,
  });
  Future<int> updateReportStatus(int id, String status);
}

class SqliteLostFoundRepository implements LostFoundRepository {
  final AppDatabase _dbHelper;

  SqliteLostFoundRepository(this._dbHelper);

  @override
  Future<List<LostFoundReport>> getReports() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'lost_found_reports',
      orderBy: 'id DESC',
    );
    return List.generate(maps.length, (i) => LostFoundReport.fromMap(maps[i]));
  }

  @override
  Future<List<LostFoundReport>> getUnsyncedReports() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'lost_found_reports',
      where: 'synced = 0',
      orderBy: 'id ASC',
    );
    return List.generate(maps.length, (i) => LostFoundReport.fromMap(maps[i]));
  }

  @override
  Future<int> insertReport(LostFoundReport report) async {
    final db = await _dbHelper.database;
    return await db.insert('lost_found_reports', report.toMap());
  }

  @override
  Future<int> markAsSynced(
    int id, {
    int? serverId,
    String? status,
    String? imageUrl,
  }) async {
    final db = await _dbHelper.database;
    final values = <String, dynamic>{
      'synced': 1,
      if (serverId != null) 'server_id': serverId,
      if (status != null) 'status': status,
      if (imageUrl != null) 'image_url': imageUrl,
    };
    return await db.update(
      'lost_found_reports',
      values,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<int> updateReportStatus(int id, String status) async {
    final db = await _dbHelper.database;
    return await db.update(
      'lost_found_reports',
      {'status': status},
      where: 'id = ? OR server_id = ?',
      whereArgs: [id, id],
    );
  }
}
