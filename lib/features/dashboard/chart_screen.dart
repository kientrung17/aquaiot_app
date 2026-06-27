import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/database/telemetry_db.dart';
import '../settings/export_data_screen.dart';

class ChartScreen extends StatefulWidget {
  final int gatewayId;
  final int deviceId;

  const ChartScreen({
    super.key,
    this.gatewayId = 1,
    this.deviceId = 1,
  });

  @override
  State<ChartScreen> createState() => _ChartScreenState();
}

class _ChartScreenState extends State<ChartScreen> {
  List<TelemetryLog> _logs = [];
  bool _isLoading = true;
  String _timeRange = '24h'; // '24h', '7d'
  Timer? _updateTimer;

  @override
  void initState() {
    super.initState();
    _loadData().then((_) {
      _startTimer();
    });
  }

  @override
  void dispose() {
    _updateTimer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _updateTimer?.cancel();
    _updateTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (!mounted) return;
      _refreshData();
    });
  }

  Future<void> _refreshData() async {
    final now = DateTime.now();
    DateTime start;
    if (_timeRange == '7d') {
      start = now.subtract(const Duration(days: 7));
    } else {
      start = now.subtract(const Duration(hours: 24));
    }

    // Đọc từ SQLite database
    List<TelemetryLog> dbLogs = await TelemetryDatabase.instance.getLogsByDateRange(start, now);
    
    // Lọc theo gatewayId và deviceId
    dbLogs = dbLogs.where((log) => log.gatewayId == widget.gatewayId && log.deviceId == widget.deviceId).toList();

    if (mounted) {
      setState(() {
        _logs = dbLogs;
      });
    }
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    final now = DateTime.now();
    DateTime start;
    if (_timeRange == '7d') {
      start = now.subtract(const Duration(days: 7));
    } else {
      start = now.subtract(const Duration(hours: 24));
    }

    // Đọc từ SQLite database
    List<TelemetryLog> dbLogs = await TelemetryDatabase.instance.getLogsByDateRange(start, now);
    
    // Lọc theo gatewayId và deviceId
    dbLogs = dbLogs.where((log) => log.gatewayId == widget.gatewayId && log.deviceId == widget.deviceId).toList();

    setState(() {
      _logs = dbLogs;
      _isLoading = false;
    });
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
          'ĐỒ THỊ CHỈ SỐ AO NUÔI',
          style: textTheme.titleLarge?.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : AppColors.lightTextPrimary,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(Icons.download_rounded, color: isDark ? Colors.white : AppColors.lightTextPrimary),
            tooltip: 'Xuất dữ liệu Excel/CSV',
            onPressed: () {
              HapticFeedback.selectionClick();
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ExportDataScreen()),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Bộ chọn khoảng thời gian
                  _buildTimeRangeSelector(),
                  const SizedBox(height: 16),

                  if (_logs.isEmpty)
                    Card(
                      elevation: 0,
                      color: isDark ? AppColors.darkCardBg : Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: isDark ? Colors.white10 : Colors.black12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 64.0, horizontal: 16.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.show_chart_rounded,
                              size: 48,
                              color: isDark ? Colors.white30 : Colors.black26,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Chưa có dữ liệu đo đạc',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white70 : AppColors.lightTextPrimary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Không tìm thấy dữ liệu từ thiết bị trong khoảng thời gian đã chọn.',
                              textAlign: TextAlign.center,
                              style: textTheme.bodySmall?.copyWith(
                                color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else ...[
                    // Đồ thị Nhiệt độ
                    _buildChartCard(
                      title: 'NHIỆT ĐỘ NƯỚC (°C)',
                      color: AppColors.amberGold,
                      spots: _logs.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value.temperature)).toList(),
                      minY: 24,
                      maxY: 36,
                      valueFormatter: (val) => '${val.toStringAsFixed(1)}°C',
                    ),
                    const SizedBox(height: 16),

                    // Đồ thị Oxy hòa tan DO
                    _buildChartCard(
                      title: 'NỒNG ĐỘ OXY HÒA TAN - DO (mg/L)',
                      color: AppColors.royalBlue,
                      spots: _logs.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value.doValue)).toList(),
                      minY: 2,
                      maxY: 10,
                      valueFormatter: (val) => '${val.toStringAsFixed(1)} mg/L',
                    ),
                    const SizedBox(height: 16),

                    // Đồ thị pH
                    _buildChartCard(
                      title: 'CHỈ SỐ pH',
                      color: AppColors.cyberCyan,
                      spots: _logs.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value.ph)).toList(),
                      minY: 6,
                      maxY: 9,
                      valueFormatter: (val) => val.toStringAsFixed(2),
                    ),
                    const SizedBox(height: 24),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildTimeRangeSelector() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(4.0),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCardBg : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? Colors.white12 : Colors.black12),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildTimeButton('24h', '24 Giờ Qua'),
          ),
          Expanded(
            child: _buildTimeButton('7d', '7 Ngày Qua'),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeButton(String value, String label) {
    final isSelected = _timeRange == value;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() {
          _timeRange = value;
        });
        _loadData();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? AppColors.royalBlue : AppColors.royalBlue.withOpacity(0.1))
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected
                ? (isDark ? Colors.white : AppColors.royalBlue)
                : (isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary),
          ),
        ),
      ),
    );
  }

  Widget _buildChartCard({
    required String title,
    required Color color,
    required List<FlSpot> spots,
    required double minY,
    required double maxY,
    required String Function(double) valueFormatter,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      elevation: 0,
      color: isDark ? AppColors.darkCardBg : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: isDark ? Colors.white10 : Colors.black12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: textTheme.titleMedium?.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.1,
                color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 180,
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: true,
                    horizontalInterval: (maxY - minY) / 4,
                    verticalInterval: _logs.length / 4,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: isDark ? Colors.white10 : Colors.black12,
                      strokeWidth: 1,
                    ),
                    getDrawingVerticalLine: (value) => FlLine(
                      color: isDark ? Colors.white10 : Colors.black12,
                      strokeWidth: 1,
                    ),
                  ),
                  titlesData: FlTitlesData(
                    show: true,
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                        interval: _logs.length / 4,
                        getTitlesWidget: (value, meta) {
                          final idx = value.toInt();
                          if (idx >= 0 && idx < _logs.length) {
                            final time = _logs[idx].timestamp;
                            return Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Text(
                                _timeRange == '7d'
                                    ? DateFormat('dd/MM').format(time)
                                    : DateFormat('HH:mm').format(time),
                                style: textTheme.bodySmall?.copyWith(
                                  fontSize: 9,
                                  color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                                ),
                              ),
                            );
                          }
                          return const SizedBox();
                        },
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 42,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            value.toStringAsFixed(1),
                            style: textTheme.bodySmall?.copyWith(
                              fontSize: 9,
                              color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(
                    show: true,
                    border: Border.all(color: isDark ? Colors.white10 : Colors.black12),
                  ),
                  minX: 0,
                  maxX: (_logs.length - 1).toDouble(),
                  minY: minY,
                  maxY: maxY,
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      color: color,
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        color: color.withOpacity(0.1),
                      ),
                    ),
                  ],
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipColor: (touchedBar) => isDark ? AppColors.darkBg : Colors.grey[200]!,
                      getTooltipItems: (touchedSpots) {
                        return touchedSpots.map((barSpot) {
                          final log = _logs[barSpot.x.toInt()];
                          final timeStr = DateFormat('HH:mm (dd/MM)').format(log.timestamp);
                          return LineTooltipItem(
                            '$timeStr\n${valueFormatter(barSpot.y)}',
                            textTheme.bodyMedium!.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : AppColors.lightTextPrimary,
                            ),
                          );
                        }).toList();
                      },
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

}
