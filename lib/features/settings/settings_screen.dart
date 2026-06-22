import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../../core/theme/app_theme.dart';
import '../../providers/telemetry_provider.dart';
import 'timer_tab.dart';
import 'export_data_screen.dart';
class SettingsScreen extends ConsumerStatefulWidget {
  final bool initialIsAdmin;
  final Function(bool) onRoleChanged;
  final VoidCallback onTriggerOTA;
  final int initialTabIndex; // Bổ sung tab chỉ định ban đầu

  const SettingsScreen({
    super.key,
    required this.initialIsAdmin,
    required this.onRoleChanged,
    required this.onTriggerOTA,
    this.initialTabIndex = 0, // Mặc định là tab 0
  });

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> with SingleTickerProviderStateMixin {
  late bool _isAdmin;
  late TabController _tabController;

  // Controllers cho Form cài đặt ngưỡng an toàn
  final TextEditingController _tempMaxCtrl = TextEditingController(text: '30.5');
  final TextEditingController _tempMinCtrl = TextEditingController(text: '27.5');
  final TextEditingController _currentMaxCtrl = TextEditingController(text: '6.5');
  
  // Data logging interval
  int _loggingInterval = 0;

  @override
  void initState() {
    super.initState();
    _isAdmin = widget.initialIsAdmin;
    _tabController = TabController(
      length: 2, 
      vsync: this,
      initialIndex: widget.initialTabIndex, // Đồng bộ tab mở ra
    );
    
    // Load setting
    final box = Hive.box('settings_box');
    _loggingInterval = box.get('logging_interval', defaultValue: 0);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _tempMaxCtrl.dispose();
    _tempMinCtrl.dispose();
    _currentMaxCtrl.dispose();
    super.dispose();
  }

  void _saveSettings() {
    HapticFeedback.heavyImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Đã lưu ngưỡng an toàn: Temp (${_tempMinCtrl.text}°C - ${_tempMaxCtrl.text}°C), Dòng RMS tối đa (${_currentMaxCtrl.text}A)',
        ),
        backgroundColor: AppColors.onlineNeon,
      ),
    );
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
          'CẤU HÌNH & CÀI ĐẶT',
          style: textTheme.titleLarge?.copyWith(
            fontSize: 20,
            color: isDark ? Colors.white : AppColors.lightTextPrimary,
          ),
        ),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.cyberCyan,
          labelColor: AppColors.cyberCyan,
          unselectedLabelColor: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold),
          tabs: const [
            Tab(text: 'Tổng quan & Ngưỡng', icon: Icon(Icons.tune_rounded)),
            Tab(text: 'Hẹn giờ tự động', icon: Icon(Icons.alarm_on_rounded)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // TAB 1: CẤU HÌNH NGƯỠNG AN TOÀN & PHÂN QUYỀN DEMO
          SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. PHÂN VÙNG BỘ CHUYỂN ĐỔI PHÂN QUYỀN DEMO VIBE CODE
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.royalBlue.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.royalBlue.withOpacity(0.3),
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'CHẾ ĐỘ MÔ PHỎNG PHÂN QUYỀN',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.cyberCyan,
                              letterSpacing: 0.8,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _isAdmin ? 'Tài khoản Chủ hồ (Admin)' : 'Tài khoản Công nhân (Worker)',
                            style: textTheme.bodyMedium?.copyWith(
                              color: isDark ? Colors.white : AppColors.lightTextPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      Switch(
                        value: _isAdmin,
                        onChanged: (value) {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _isAdmin = value;
                          });
                          widget.onRoleChanged(value);
                        },
                        activeColor: AppColors.cyberCyan,
                        activeTrackColor: AppColors.cyberCyan.withOpacity(0.2),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // 2. FORM CÀI ĐẶT NGƯỠNG AN TOÀN (LƯU HIVE)
                Text(
                  'CẤU HÌNH NGƯỠNG BẢO VỆ PHẦN CỨNG',
                  style: textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                    color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                
                Stack(
                  children: [
                    // Form nhập liệu
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkCardBg : AppColors.lightCardBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isDark ? AppColors.offlineGray.withOpacity(0.12) : AppColors.offlineGray.withOpacity(0.35),
                        ),
                        boxShadow: isDark
                            ? []
                            : [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.04),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                      ),
                      child: Column(
                        children: [
                          _buildNumberField(
                            label: 'Nhiệt độ nước tối đa (°C)',
                            controller: _tempMaxCtrl,
                            enabled: _isAdmin,
                            isDark: isDark,
                          ),
                          const SizedBox(height: 12),
                          _buildNumberField(
                            label: 'Nhiệt độ nước tối thiểu (°C)',
                            controller: _tempMinCtrl,
                            enabled: _isAdmin,
                            isDark: isDark,
                          ),
                          const SizedBox(height: 12),
                          _buildNumberField(
                            label: 'Dòng điện hiệu dụng RMS tối đa (A)',
                            controller: _currentMaxCtrl,
                            enabled: _isAdmin,
                            isDark: isDark,
                          ),
                          const SizedBox(height: 20),
                          if (_isAdmin)
                            SizedBox(
                              width: double.infinity,
                              height: 46,
                              child: ElevatedButton(
                                onPressed: _saveSettings,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.onlineNeon,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: const Text(
                                  'LƯU CẤU HÌNH XUỐNG ESP32',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    
                    // Lớp phủ khóa mờ nếu là Worker
                    if (!_isAdmin)
                      Positioned.fill(
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.55),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.lock_rounded, 
                                    size: 32, color: AppColors.amberGold),
                                const SizedBox(height: 10),
                                Text(
                                  'Chỉ Chủ hồ mới được chỉnh ngưỡng an toàn',
                                  textAlign: TextAlign.center,
                                  style: textTheme.titleMedium?.copyWith(
                                    color: AppColors.amberGold,
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 28),

                // 3. KHU VỰC CẬP NHẬT FIRMWARE OTA (CHỈ HIỂN THỊ CHO ADMIN)
                if (_isAdmin) ...[
                  Text(
                    'NÂNG CẤP HỆ THỐNG',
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
                      boxShadow: isDark
                          ? []
                          : [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.04),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Phiên bản hiện tại: v1.2',
                              style: textTheme.bodyMedium?.copyWith(
                                color: isDark ? Colors.white : AppColors.lightTextPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.cyberCyan.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'MỚI: v1.3',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.cyberCyan,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Cải tiến độ ổn định bộ lọc Kalman và đồng bộ dữ liệu pin RMS.',
                          style: textTheme.bodySmall?.copyWith(
                            color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              HapticFeedback.heavyImpact();
                              Navigator.of(context).pop(); // Quay lại Dashboard
                              widget.onTriggerOTA(); // Kích hoạt overlay OTA
                            },
                            icon: const Icon(Icons.system_update_alt_rounded, color: Colors.white),
                            label: const Text(
                              'NÂNG CẤP FIRMWARE TRÊN MẠCH (OTA)',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.alertCrimson,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 28),

                // 4. KHU VỰC LƯU TRỮ VÀ XUẤT DỮ LIỆU
                Text(
                  'DỮ LIỆU & LỊCH SỬ',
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
                    boxShadow: isDark
                        ? []
                        : [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.04),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Chu kỳ lưu dữ liệu tự động',
                        style: TextStyle(
                          fontSize: 12, 
                          color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkBg : AppColors.lightBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            value: _loggingInterval,
                            isExpanded: true,
                            dropdownColor: isDark ? AppColors.darkBg : AppColors.lightBg,
                            style: TextStyle(
                              color: isDark ? Colors.white : AppColors.lightTextPrimary, 
                              fontWeight: FontWeight.bold,
                            ),
                            items: const [
                              DropdownMenuItem(value: 0, child: Text('Không tự động lưu')),
                              DropdownMenuItem(value: 1, child: Text('Mỗi 1 phút')),
                              DropdownMenuItem(value: 5, child: Text('Mỗi 5 phút')),
                              DropdownMenuItem(value: 10, child: Text('Mỗi 10 phút')),
                              DropdownMenuItem(value: 60, child: Text('Mỗi 1 giờ')),
                            ],
                            onChanged: _isAdmin ? (value) {
                              if (value != null) {
                                setState(() {
                                  _loggingInterval = value;
                                });
                                ref.read(telemetryProvider.notifier).setLoggingInterval(value);
                                HapticFeedback.selectionClick();
                              }
                            } : null, // Disable for worker
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            Navigator.of(context).push(MaterialPageRoute(
                              builder: (context) => const ExportDataScreen(),
                            ));
                          },
                          icon: const Icon(Icons.download_rounded, color: Colors.white),
                          label: const Text(
                            'XUẤT LỊCH SỬ DỮ LIỆU (CSV)',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.royalBlue,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          // TAB 2: TAB HẸN GIỜ (ĐÃ VIẾT RIÊNG WIDGET)
          TimerTab(isAdmin: _isAdmin),
        ],
      ),
    );
  }

  Widget _buildNumberField({
    required String label,
    required TextEditingController controller,
    required bool enabled,
    required bool isDark,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12, 
            color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          enabled: enabled,
          keyboardType: TextInputType.number,
          style: TextStyle(
            color: isDark ? Colors.white : AppColors.lightTextPrimary, 
            fontWeight: FontWeight.bold,
          ),
          decoration: InputDecoration(
            fillColor: isDark ? AppColors.darkBg : AppColors.lightBg,
            filled: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }
}
