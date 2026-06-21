import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

class SystemLog {
  final String timestamp;
  final String message;
  final String category; // 'critical', 'warning', 'info'

  SystemLog({
    required this.timestamp,
    required this.message,
    required this.category,
  });

  Map<String, dynamic> toJson() => {
        'timestamp': timestamp,
        'message': message,
        'category': category,
      };

  factory SystemLog.fromJson(Map<String, dynamic> json) => SystemLog(
        timestamp: json['timestamp'] as String,
        message: json['message'] as String,
        category: json['category'] as String,
      );
}

class LogNotifier extends Notifier<List<SystemLog>> {
  late final Box _box;

  @override
  List<SystemLog> build() {
    _box = Hive.box('logs_box');
    if (_box.isEmpty) {
      // Dữ liệu mẫu ban đầu để giao diện không bị trống
      final initialLogs = [
        SystemLog(
          timestamp: '12:45:10',
          message: 'Hệ thống vận hành an toàn trên lưới điện 3 pha.',
          category: 'info',
        ),
        SystemLog(
          timestamp: '11:30:22',
          message: 'Cảnh báo: Dòng RMS tăng cao đột ngột (5.8A).',
          category: 'warning',
        ),
        SystemLog(
          timestamp: '09:12:05',
          message: '⚠️ MẤT ĐIỆN LƯỚI! Hệ thống đã chuyển sang Pin dự phòng.',
          category: 'critical',
        ),
      ];
      for (var log in initialLogs) {
        _box.add(log.toJson());
      }
    }
    
    return _box.values
        .map((e) => SystemLog.fromJson(Map<String, dynamic>.from(e)))
        .toList()
        .reversed // log mới nhất đưa lên đầu
        .toList();
  }

  void addLog(String message, String category) {
    final now = DateTime.now();
    final timeStr =
        "${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}";
    
    final log = SystemLog(
      timestamp: timeStr,
      message: message,
      category: category,
    );
    
    // Lưu Hive
    _box.add(log.toJson());
    
    // Cập nhật state
    state = [log, ...state];
  }

  void clearLogs() {
    _box.clear();
    state = [];
  }
}

final logProvider = NotifierProvider<LogNotifier, List<SystemLog>>(() {
  return LogNotifier();
});
