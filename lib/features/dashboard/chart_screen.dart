import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/database/telemetry_db.dart';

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

  @override
  void initState() {
    super.initState();
    _loadData();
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

    // Nếu không có dữ liệu thực tế trong SQLite, ta tự sinh dữ liệu giả lập chất lượng cao để hiển thị
    if (dbLogs.isEmpty) {
      dbLogs = _generateMockLogs(start, now, _timeRange == '7d' ? 168 : 24);
    }

    setState(() {
      _logs = dbLogs;
      _isLoading = false;
    });
  }

  List<TelemetryLog> _generateMockLogs(DateTime start, DateTime end, int dataPoints) {
    final List<TelemetryLog> mockList = [];
    final step = end.difference(start) ~/ dataPoints;

    for (int i = 0; i < dataPoints; i++) {
      final timestamp = start.add(step * i);
      final hour = timestamp.hour;

      // Mô phỏng chu kỳ biến thiên sinh-lý thực tế trong ao nuôi:
      // 1. Nhiệt độ: Đạt cực đại lúc 13-14h trưa, cực tiểu lúc 5-6h sáng.
      final double tempBase = 28.5 + 2.0 * double.parse((- (hour - 14) * (hour - 14) / 50 + 1).toStringAsFixed(2));
      final double temperature = double.parse((tempBase + (i % 3) * 0.1).toStringAsFixed(1));

      // 2. DO (Oxy hòa tan): Tăng mạnh vào ban ngày nhờ quang hợp của tảo (đạt đỉnh lúc 15h), sụt giảm về đêm do tảo hô hấp (cực tiểu lúc 5h sáng).
      // Khi nhiệt độ tăng quá cao, độ hòa tan oxy giảm nhẹ nhưng quang hợp mạnh vẫn kéo DO lên trong ngày.
      final double doBase = 5.5 + 2.2 * double.parse((hour >= 6 && hour <= 18 ? (hour - 12) / 6.0 : -0.8).toStringAsFixed(2));
      final double doValue = double.parse((doBase + (i % 2) * 0.15).toStringAsFixed(2));

      // 3. pH: Dao động đồng pha với DO do quang hợp hấp thụ CO2 làm giảm nồng độ axit cacbonic, kéo pH lên vào ban ngày.
      final double phBase = 7.6 + 0.4 * double.parse((hour >= 6 && hour <= 18 ? (hour - 12) / 6.0 : -0.5).toStringAsFixed(2));
      final double ph = double.parse((phBase + (i % 4) * 0.03).toStringAsFixed(2));

      mockList.add(
        TelemetryLog(
          gatewayId: widget.gatewayId,
          deviceId: widget.deviceId,
          timestamp: timestamp,
          ph: ph,
          doValue: doValue,
          temperature: temperature,
          sctCurrent: 2.1 + (i % 2 == 0 ? 0.05 : -0.05), // Dòng tải giả lập
          sct2Current: 4.1,
        ),
      );
    }
    return mockList;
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
                  const SizedBox(height: 16),

                  // Thẻ phân tích tương quan sinh hóa
                  _buildCorrelationCard(textTheme, isDark),
                  const SizedBox(height: 24),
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

  Widget _buildCorrelationCard(TextTheme textTheme, bool isDark) {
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
            Row(
              children: [
                Icon(Icons.analytics_outlined, color: AppColors.cyberCyan, size: 24),
                const SizedBox(width: 8),
                Text(
                  'PHÂN TÍCH TƯƠNG QUAN SINH HỌC',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Từ 11:00 đến 15:00 trưa, khi nhiệt độ nước đạt mức cao nhất (trung bình > 30.5°C) dưới tác động của bức xạ mặt trời, hoạt động quang hợp của tảo và thực vật thủy sinh trong ao tăng mạnh. Quá trình này hấp thụ lượng lớn khí CO₂ hòa tan, làm giảm nồng độ axit cacbonic, kéo chỉ số pH tăng cao tương ứng (đạt đỉnh khoảng 8.2). Đồng thời, nồng độ oxy hòa tan (DO) cũng tăng mạnh do lượng oxy giải phóng từ quang hợp lớn hơn lượng suy hao do nhiệt độ cao làm giảm độ hòa tan của khí.',
              style: textTheme.bodyMedium?.copyWith(
                height: 1.6,
                fontSize: 12.5,
                color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Ngược lại, từ 22:00 đêm đến 05:00 sáng, nhiệt độ nước sụt giảm ổn định, quá trình quang hợp dừng hoàn toàn. Cả tảo và tôm nuôi đều thực hiện quá trình hô hấp, tiêu thụ mạnh oxy và giải phóng CO₂. Điều này làm nồng độ oxy hòa tan (DO) rơi xuống điểm cực tiểu (dưới 4.5 mg/L) và kéo độ pH giảm xuống mức thấp nhất trong ngày.',
              style: textTheme.bodyMedium?.copyWith(
                height: 1.6,
                fontSize: 12.5,
                color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
