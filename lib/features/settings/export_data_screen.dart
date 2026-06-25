import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:csv/csv.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme/app_theme.dart';
import '../../core/database/telemetry_db.dart';

class ExportDataScreen extends StatefulWidget {
  const ExportDataScreen({super.key});

  @override
  State<ExportDataScreen> createState() => _ExportDataScreenState();
}

class _ExportDataScreenState extends State<ExportDataScreen> {
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 7));
  DateTime _endDate = DateTime.now();
  bool _isExporting = false;

  Future<void> _selectDateRange(BuildContext context) async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
      builder: (context, child) {
        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: isDark ? ColorScheme.dark(
              primary: AppColors.cyberCyan,
              onPrimary: Colors.black,
              surface: AppColors.darkCardBg,
              onSurface: Colors.white,
            ) : ColorScheme.light(
              primary: AppColors.royalBlue,
              onPrimary: Colors.white,
              surface: AppColors.lightCardBg,
              onSurface: AppColors.lightTextPrimary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
    }
  }

  Future<void> _exportData() async {
    setState(() {
      _isExporting = true;
    });
    
    HapticFeedback.heavyImpact();

    try {
      // 1. Lấy dữ liệu từ SQLite
      final logs = await TelemetryDatabase.instance.getLogsByDateRange(
        _startDate.copyWith(hour: 0, minute: 0, second: 0), 
        _endDate.copyWith(hour: 23, minute: 59, second: 59)
      );

      if (logs.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Không có dữ liệu trong khoảng thời gian này.')),
          );
        }
        setState(() { _isExporting = false; });
        return;
      }

      // 2. Chuyển sang định dạng CSV
      List<List<dynamic>> rows = [];
      // Tiêu đề cột
      rows.add([
        "Thời gian",
        "Mã Ao (Gateway ID)",
        "Mã Thiết bị (Device ID)",
        "Nhiệt độ (°C)",
        "pH",
        "Oxy hòa tan (mg/L)",
        "Dòng tải 1 (A)",
        "Dòng tải 2 / Điện áp Pin"
      ]);

      for (var log in logs) {
        rows.add([
          DateFormat('yyyy-MM-dd HH:mm:ss').format(log.timestamp),
          log.gatewayId,
          log.deviceId,
          log.temperature,
          log.ph,
          log.doValue,
          log.sctCurrent,
          log.sct2Current,
        ]);
      }

      String csvData = const CsvEncoder().convert(rows);

      // 3. Lưu vào file tạm
      final directory = await getTemporaryDirectory();
      final String filePath = '${directory.path}/AquaIOT_DataExport_${DateFormat('yyyyMMdd').format(DateTime.now())}.csv';
      final File file = File(filePath);
      await file.writeAsString(csvData);

      // 4. Mở hộp thoại Share
      if (mounted) {
        final box = context.findRenderObject() as RenderBox?;
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(filePath)],
            text: 'Dữ liệu môi trường & dòng điện AquaIOT',
            subject: 'AquaIOT Export Data',
            sharePositionOrigin: box!.localToGlobal(Offset.zero) & box.size,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi khi xuất dữ liệu: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isExporting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: isDark ? Colors.white : AppColors.lightTextPrimary),
          onPressed: () {
            HapticFeedback.selectionClick();
            Navigator.of(context).pop();
          },
        ),
        title: Text(
          'XUẤT DỮ LIỆU',
          style: textTheme.titleLarge?.copyWith(
            fontSize: 20,
            color: isDark ? Colors.white : AppColors.lightTextPrimary,
          ),
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'LỌC VÀ TRÍCH XUẤT LỊCH SỬ',
              style: textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.bold,
                letterSpacing: 0.8,
                color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkCardBg : AppColors.lightCardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? AppColors.offlineGray.withOpacity(0.12) : AppColors.offlineGray.withOpacity(0.35),
                ),
                boxShadow: isDark ? [] : [
                  BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2)),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Chọn khoảng thời gian:', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () => _selectDateRange(context),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkBg : AppColors.lightBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${DateFormat('dd/MM/yyyy').format(_startDate)}  -  ${DateFormat('dd/MM/yyyy').format(_endDate)}',
                            style: TextStyle(
                              color: isDark ? Colors.white : AppColors.lightTextPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Icon(Icons.calendar_month_rounded, color: AppColors.cyberCyan),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton.icon(
                      onPressed: _isExporting ? null : _exportData,
                      icon: _isExporting 
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                          : const Icon(Icons.download_rounded, color: Colors.black),
                      label: Text(
                        _isExporting ? 'ĐANG XUẤT...' : 'XUẤT RA FILE CSV',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.onlineNeon,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
