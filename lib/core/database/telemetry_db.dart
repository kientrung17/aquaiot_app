import 'dart:io';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path_provider/path_provider.dart';

class TelemetryLog {
  final int? id;
  final int gatewayId;
  final int deviceId; // 0 for gateway, > 0 for monitor nodes
  final DateTime timestamp;
  final double ph;
  final double doValue;
  final double temperature;
  final double sctCurrent; // or channel 1 current
  final double sct2Current; // gateway channel 2, or monitor voltage etc.

  TelemetryLog({
    this.id,
    required this.gatewayId,
    required this.deviceId,
    required this.timestamp,
    required this.ph,
    required this.doValue,
    required this.temperature,
    required this.sctCurrent,
    required this.sct2Current,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'gateway_id': gatewayId,
      'device_id': deviceId,
      'timestamp': timestamp.toIso8601String(),
      'ph': ph,
      'do_value': doValue,
      'temperature': temperature,
      'sct_current': sctCurrent,
      'sct2_current': sct2Current,
    };
  }

  factory TelemetryLog.fromMap(Map<String, dynamic> map) {
    return TelemetryLog(
      id: map['id'],
      gatewayId: map['gateway_id'],
      deviceId: map['device_id'],
      timestamp: DateTime.parse(map['timestamp']),
      ph: map['ph'],
      doValue: map['do_value'],
      temperature: map['temperature'],
      sctCurrent: map['sct_current'],
      sct2Current: map['sct2_current'],
    );
  }
}

class TelemetryDatabase {
  static final TelemetryDatabase instance = TelemetryDatabase._init();
  static Database? _database;

  TelemetryDatabase._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('telemetry_logs.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    Directory documentsDirectory = await getApplicationDocumentsDirectory();
    String path = join(documentsDirectory.path, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
CREATE TABLE telemetry_logs (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  gateway_id INTEGER NOT NULL,
  device_id INTEGER NOT NULL,
  timestamp TEXT NOT NULL,
  ph REAL NOT NULL,
  do_value REAL NOT NULL,
  temperature REAL NOT NULL,
  sct_current REAL NOT NULL,
  sct2_current REAL NOT NULL
)
''');
  }

  Future<int> insertLog(TelemetryLog log) async {
    final db = await instance.database;
    return await db.insert('telemetry_logs', log.toMap());
  }

  Future<List<TelemetryLog>> getLogsByDateRange(DateTime start, DateTime end) async {
    final db = await instance.database;
    final maps = await db.query(
      'telemetry_logs',
      where: 'timestamp >= ? AND timestamp <= ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: 'timestamp ASC',
    );

    if (maps.isNotEmpty) {
      return maps.map((map) => TelemetryLog.fromMap(map)).toList();
    } else {
      return [];
    }
  }

  Future<int> deleteOldLogs(int daysOld) async {
    final db = await instance.database;
    final dateThreshold = DateTime.now().subtract(Duration(days: daysOld));
    return await db.delete(
      'telemetry_logs',
      where: 'timestamp < ?',
      whereArgs: [dateThreshold.toIso8601String()],
    );
  }

  Future close() async {
    final db = await instance.database;
    db.close();
  }
}
