import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/theme_provider.dart';
import '../../providers/telemetry_provider.dart';
import '../alerts/log_screen.dart';
import '../settings/settings_screen.dart';
import 'chart_screen.dart';
import 'widgets/alert_banner.dart';
import 'widgets/lwt_overlay.dart';
import 'widgets/ota_overlay.dart';
import 'device_setup_screen.dart';
import 'widgets/relay_button.dart';
import 'widgets/scene_button.dart';
import 'widgets/sensor_card.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  // TRẠNG THÁI HỆ THỐNG GIẢ LẬP ĐỂ DEMO VIBE CODE (PHASE 2)
  bool _isAdmin = true; // Quyền tài khoản hiện tại
  // _isLostElectric và _isOffline giờ lấy từ TelemetryProvider (gateway.isLostElectric, !gateway.isOnline)
  bool _isOTAUpdating = false; // Đang chạy nạp firmware OTA
  bool _isScenesExpanded =
      false; // Trạng thái thu gọn/mở rộng kịch bản (mặc định đóng)

  // Trạng thái bật/tắt của 6 rơ-le (Lifting State Up)
  final List<bool> _relayStates = List.filled(6, false);
  // Lưu thời điểm bấm nút cuối cùng để tránh giật trạng thái khi chờ cập nhật từ mạch
  final List<DateTime?> _lastToggled = List.filled(6, null);

  // Trạng thái khóa liên động (Interlocking) khi chạy kịch bản
  bool _isSceneActive = false;
  String _activeSceneLabel = '';

  // Trạng thái đóng/hiện overlay mất kết nối
  bool _isOfflineOverlayDismissed = false;

  // Các giá trị cảm biến thời gian thực giả lập
  double _voltagePin = 4.15; // Điện áp pin (Max: 4.2V)
  double _batteryPercent = 95.0;

  // Hẹn giờ khôi phục 3 giây khi có điện lưới trở lại
  bool _isPowerRestoring = false;

  void _triggerScene(String label) async {
    if (_isSceneActive) return;

    setState(() {
      _isSceneActive = true;
      _activeSceneLabel = label;
    });

    // Kịch bản chạy trong 5 giây rồi kết thúc
    await Future.delayed(const Duration(seconds: 5));

    if (mounted) {
      setState(() {
        _isSceneActive = false;
        _activeSceneLabel = '';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kịch bản "$label" đã hoàn thành an toàn!'),
          backgroundColor: AppColors.onlineNeon,
        ),
      );
    }
  }

  // _togglePowerState đã bị loại bỏ — trạng thái mất điện lưới giờ đọc trực tiếp
  // từ gateway.isLostElectric (firmware data) thay vì giả lập bằng biến local.

  void _showRelayBlockedBottomSheet() {
    HapticFeedback.vibrate();
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.darkCardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.battery_alert_rounded,
                size: 54,
                color: AppColors.amberGold,
              ),
              const SizedBox(height: 16),
              const Text(
                'CHẾ ĐỘ NĂNG LƯỢNG BẢO VỆ',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.amberGold,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Hệ thống đang MẤT ĐIỆN LƯỚI. Bạn KHÔNG được phép bật các tải công suất lớn như máy bơm/sục khí để bảo vệ tủ nguồn.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.amberGold,
                  ),
                  child: const Text(
                    'ĐÃ HIỂU',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showRenameGatewayDialog(
    BuildContext context,
    int gatewayId,
    String currentName,
  ) {
    final controller = TextEditingController(text: currentName);
    showDialog(
      context: context,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? AppColors.darkCardBg : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'SỬA TÊN AO NUÔI',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : AppColors.lightTextPrimary,
            ),
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            style: TextStyle(
              color: isDark ? Colors.white : AppColors.lightTextPrimary,
            ),
            decoration: InputDecoration(
              hintText: 'Nhập tên ao nuôi mới...',
              hintStyle: const TextStyle(color: Colors.grey),
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(
                  color: isDark ? Colors.white30 : Colors.black26,
                ),
              ),
              focusedBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.cyberCyan, width: 2),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'HỦY',
                style: TextStyle(
                  color: Colors.grey,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                final newName = controller.text.trim();
                if (newName.isNotEmpty) {
                  ref
                      .read(telemetryProvider.notifier)
                      .renameGateway(gatewayId, newName);
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'ĐÃ ĐỔI TÊN AO THÀNH: "${newName.toUpperCase()}"',
                      ),
                      backgroundColor: AppColors.onlineNeon,
                    ),
                  );
                }
              },
              child: const Text(
                'LƯU',
                style: TextStyle(
                  color: AppColors.cyberCyan,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showDeleteGatewayConfirmDialog(
    BuildContext context,
    int gatewayId,
    String name,
  ) {
    showDialog(
      context: context,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? AppColors.darkCardBg : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'XÓA AO NUÔI',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : AppColors.lightTextPrimary,
            ),
          ),
          content: Text(
            'Bạn có chắc chắn muốn xóa ao nuôi "${name.toUpperCase()}" khỏi danh sách theo dõi không?',
            style: TextStyle(
              color: isDark ? Colors.white70 : AppColors.lightTextSecondary,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'HỦY',
                style: TextStyle(
                  color: Colors.grey,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                ref
                    .read(telemetryProvider.notifier)
                    .deleteGateway(gatewayId);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'ĐÃ XÓA AO NUÔI: "${name.toUpperCase()}"',
                    ),
                    backgroundColor: AppColors.alertCrimson,
                  ),
                );
              },
              child: const Text(
                'XÓA',
                style: TextStyle(
                  color: AppColors.alertCrimson,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showPondSelectionBottomSheet(BuildContext context, TelemetryState telemetry) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? AppColors.darkCardBg : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20.0, 16.0, 20.0, 10.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white24 : Colors.black12,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'CHỌN AO NUÔI',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.0,
                    color: isDark ? Colors.white : AppColors.lightTextPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Chọn ao để theo dõi dữ liệu cảm biến và vận hành thiết bị phụ tải',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: telemetry.gateways.length,
                    itemBuilder: (context, index) {
                      final g = telemetry.gateways[index];
                      final isSelected = g.gatewayId == telemetry.selectedGatewayId;
                      final isPhaseLost = g.phaseALost || g.phaseBLost || g.phaseCLost;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? (isDark ? AppColors.royalBlue.withOpacity(0.15) : AppColors.royalBlue.withOpacity(0.08))
                              : (isDark ? AppColors.darkBg : AppColors.lightBg),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.royalBlue
                                : (isDark ? Colors.white12 : Colors.black12),
                            width: 1.5,
                          ),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            ref.read(telemetryProvider.notifier).selectGateway(g.gatewayId);
                            Navigator.pop(context);
                          },
                          leading: Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isPhaseLost
                                  ? AppColors.alertCrimson
                                  : AppColors.onlineNeon,
                            ),
                          ),
                          title: Text(
                            g.name.toUpperCase(),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              fontSize: 14.5,
                              color: isDark ? Colors.white : AppColors.lightTextPrimary,
                            ),
                          ),
                          subtitle: Text(
                            'ID Thiết bị: ${g.gatewayId} • ${g.monitors.length} Node Cảm Biến',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 11,
                              color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: Icon(
                                  Icons.edit_note_rounded,
                                  color: isDark ? AppColors.cyberCyan : AppColors.royalBlue,
                                  size: 20,
                                ),
                                tooltip: 'Sửa tên ao',
                                onPressed: () {
                                  Navigator.pop(context); // Đóng BottomSheet trước
                                  _showRenameGatewayDialog(context, g.gatewayId, g.name);
                                },
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_forever_rounded,
                                  color: AppColors.alertCrimson,
                                  size: 20,
                                ),
                                tooltip: 'Xóa ao nuôi',
                                onPressed: () {
                                  Navigator.pop(context); // Đóng BottomSheet trước
                                  _showDeleteGatewayConfirmDialog(context, g.gatewayId, g.name);
                                },
                              ),
                              if (isSelected) ...[
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: AppColors.royalBlue,
                                  size: 20,
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDark ? AppColors.cyberCyan : AppColors.royalBlue,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      Navigator.pop(context); // Đóng BottomSheet trước
                      _showAddGatewayDialog(context);
                    },
                    icon: Icon(
                      Icons.add_rounded,
                      color: isDark ? Colors.black : Colors.white,
                    ),
                    label: Text(
                      'THÊM AO NUÔI MỚI',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.black : Colors.white,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showAddGatewayDialog(BuildContext context) {
    Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (context) => const DeviceSetupScreen(),
      ),
    ).then((result) {
      // result == null khi user bấm Back / Hủy setup
      if (result == null || !mounted) return;

      final sw = Stopwatch()..start();
      debugPrint('[DIAG] .then() callback START — pop animation completed');

      final id = result['id'] as int;
      final name = result['name'] as String;
      final monitorCount = result['monitorCount'] as int;
      final mqttDeviceId = result['mqttDeviceId'] as String;

      debugPrint('[DIAG] .then() parsed result: ${sw.elapsedMilliseconds}ms');

      // Pop animation đã hoàn tất ở thời điểm này.
      ref.read(telemetryProvider.notifier).addGateway(
        id, name, monitorCount, mqttDeviceId: mqttDeviceId,
      );
      debugPrint('[DIAG] .then() addGateway returned: ${sw.elapsedMilliseconds}ms');

      // Hiện thông báo thành công
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                '⚡ ĐÃ THÊM THÀNH CÔNG AO: ${name.toUpperCase()} (ID: $id)!'),
            backgroundColor: AppColors.onlineNeon,
          ),
        );
      }
      debugPrint('[DIAG] .then() snackbar shown: ${sw.elapsedMilliseconds}ms');

      // Trì hoãn MQTT connect 5 giây để điện thoại chuyển lại WiFi trang trại / 4G
      Future.delayed(const Duration(seconds: 5), () {
        debugPrint('[DashboardScreen] Executing deferred connectMqtt...');
        ref.read(telemetryProvider.notifier).connectMqtt();
      });

      debugPrint('[DIAG] .then() callback TOTAL: ${sw.elapsedMilliseconds}ms');
    });
  }

  Widget _buildPhaseLed(String label, bool isLost, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: isLost
            ? AppColors.alertCrimson.withOpacity(0.15)
            : AppColors.onlineNeon.withOpacity(0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isLost ? AppColors.alertCrimson : AppColors.onlineNeon,
          width: 1.0,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isLost ? AppColors.alertCrimson : AppColors.onlineNeon,
              boxShadow: [
                if (!isLost)
                  const BoxShadow(
                    color: AppColors.onlineNeon,
                    blurRadius: 4,
                    spreadRadius: 0.5,
                  ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: isLost
                  ? AppColors.alertCrimson
                  : (isDark ? Colors.white : Colors.black),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniMetric(String label, String val, bool isAlert, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10.0,
            color: AppColors.offlineGray,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          val,
          style: TextStyle(
            fontSize: 18.0,
            fontWeight: FontWeight.bold,
            color: isAlert
                ? AppColors.alertCrimson
                : (isDark ? Colors.white : AppColors.lightTextPrimary),
          ),
        ),
      ],
    );
  }

  Widget _buildMiniPhaseLed(String label, bool isLost, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: BoxDecoration(
        color: isLost
            ? AppColors.alertCrimson.withOpacity(0.15)
            : AppColors.onlineNeon.withOpacity(0.15),
        borderRadius: BorderRadius.circular(3),
        border: Border.all(
          color: isLost ? AppColors.alertCrimson : AppColors.onlineNeon,
          width: 0.5,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 7.5,
          fontWeight: FontWeight.bold,
          color: isLost
              ? AppColors.alertCrimson
              : (isDark ? Colors.white : Colors.black),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final buildSw = Stopwatch()..start();
    final textTheme = Theme.of(context).textTheme;

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // ĐỌC TRẠNG THÁI TELEMETRY TỪ PROVIDER
    final telemetry = ref.watch(telemetryProvider);
    final gateway = telemetry.selectedGatewayOrNull;
    final bool hasGateway = gateway != null;
    debugPrint('[DIAG] Dashboard.build() ref.watch done: ${buildSw.elapsedMilliseconds}ms, hasGateway=$hasGateway');

    if (gateway != null) {
      final now = DateTime.now();
      for (int i = 0; i < 6; i++) {
        final lastToggledTime = _lastToggled[i];
        // Đồng bộ trạng thái từ mạch nếu chưa từng điều khiển hoặc đã quá 3 giây (tránh giật trạng thái)
        if (lastToggledTime == null || now.difference(lastToggledTime).inSeconds > 3) {
          _relayStates[i] = gateway.relayStates[i];
        }
      }
    }

    // Trạng thái offline thực tế: thiết bị đã từng online nhưng giờ mất kết nối
    final bool isDeviceOffline = hasGateway && !gateway.isOnline && gateway.lastSeen != null;
    // Reset trạng thái dismiss khi thiết bị online trở lại
    if (hasGateway && gateway.isOnline && _isOfflineOverlayDismissed) {
      // Dùng addPostFrameCallback để tránh setState trong build
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _isOfflineOverlayDismissed = false);
      });
    }
    // Trạng thái mất điện lưới từ firmware (thay thế biến giả lập cũ)
    final bool isLostElectric = hasGateway && gateway.isLostElectric;

    // RẮP RÁP BỘ LỌC XÁM GRAYSCALE CHO TRẠNG THÁI LWT OFFLINE
    Widget mainContent = Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Row(
          children: [
            // Trạng thái LED kết nối
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: hasGateway && !isDeviceOffline
                    ? AppColors.onlineNeon
                    : AppColors.offlineGray,
                boxShadow: [
                  if (hasGateway && !isDeviceOffline)
                    const BoxShadow(
                      color: AppColors.onlineNeon,
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: hasGateway
                  ? InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        _showPondSelectionBottomSheet(context, telemetry);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 4.0),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                gateway.name.toUpperCase(),
                                style: textTheme.titleLarge?.copyWith(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? Colors.white : AppColors.lightTextPrimary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: isDark ? AppColors.cyberCyan : AppColors.royalBlue,
                              size: 18,
                            ),
                          ],
                        ),
                      ),
                    )
                  : Text(
                      'AQUA IOT',
                      style: textTheme.titleLarge?.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : AppColors.lightTextPrimary,
                        letterSpacing: 1.5,
                      ),
                    ),
            ),
          ],
        ),
        actions: [
          // Nút đổi giao diện Sáng/Tối
          IconButton(
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              color: isDark ? AppColors.amberGold : Colors.amber.shade800,
            ),
            onPressed: () {
              HapticFeedback.mediumImpact();
              ref.read(themeModeProvider.notifier).toggleTheme();
            },
          ),
          // Nút Biểu đồ
          IconButton(
            icon: Icon(
              Icons.bar_chart_rounded,
              color: isDark ? Colors.white : AppColors.lightTextPrimary,
            ),
            onPressed: () {
              HapticFeedback.selectionClick();
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ChartScreen()),
              );
            },
          ),
          // Nút Nhật ký
          IconButton(
            icon: Icon(
              Icons.history_rounded,
              color: isDark ? Colors.white : AppColors.lightTextPrimary,
            ),
            onPressed: () {
              HapticFeedback.selectionClick();
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const LogScreen()),
              );
            },
          ),
          // Nút Cài đặt
          IconButton(
            icon: Icon(
              Icons.settings_rounded,
              color: isDark ? Colors.white : AppColors.lightTextPrimary,
            ),
            onPressed: () {
              HapticFeedback.selectionClick();
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => SettingsScreen(
                    initialIsAdmin: _isAdmin,
                    onRoleChanged: (newRole) {
                      setState(() => _isAdmin = newRole);
                    },
                    onTriggerOTA: () {
                      setState(() => _isOTAUpdating = true);
                    },
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          // EMPTY STATE — khi chưa có ao nuôi nào
          if (!hasGateway)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.water_rounded,
                      size: 80,
                      color: isDark
                          ? AppColors.cyberCyan.withOpacity(0.3)
                          : AppColors.royalBlue.withOpacity(0.2),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'CHƯA CÓ AO NUÔI NÀO',
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                        color: isDark ? Colors.white70 : AppColors.lightTextSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Thêm ao nuôi và kết nối mạch Control Hub\nđể bắt đầu theo dõi dữ liệu cảm biến.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(
                        height: 1.5,
                        color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                      ),
                    ),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: 220,
                      height: 50,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isDark ? AppColors.cyberCyan : AppColors.royalBlue,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () => _showAddGatewayDialog(context),
                        icon: Icon(
                          Icons.add_rounded,
                          color: isDark ? Colors.black : Colors.white,
                        ),
                        label: Text(
                          'THÊM AO NUÔI',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.black : Colors.white,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          // TOÀN BỘ PHÂN KHU GIAO DIỆN CUỘN (chỉ hiện khi có ao nuôi)
          if (hasGateway)
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Banner cảnh báo khẩn cấp khi mất điện
                CriticalAlertBanner(
                  isLostElectric: isLostElectric,
                  voltagePin: isLostElectric ? 3.75 : 4.20,
                  batteryPercentage: isLostElectric ? 48.0 : 100.0,
                ),

                // 2. Chỉ báo quá độ khôi phục nguồn 3 giây
                if (_isPowerRestoring)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.amberGold.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.amberGold,
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              AppColors.amberGold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'LOADING ổn định điện lưới... (3s)',
                          style: textTheme.titleMedium?.copyWith(
                            color: AppColors.amberGold,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),

                // 🟢 Tầng 1: Khối Cảm Biến Môi Trường (Hiển thị Dải Min-Max & Cảnh báo tệ nhất)
                Row(
                  children: [
                    Expanded(
                      child: SensorCard(
                        title: 'Độ pH',
                        value:
                            '${gateway.minPh.toStringAsFixed(1)} - ${gateway.maxPh.toStringAsFixed(1)}',
                        unit: 'pH',
                        subtitle: gateway.worstPh < 7.5
                            ? 'Kiềm thấp (${gateway.worstPh})'
                            : (gateway.worstPh > 8.5
                                  ? 'Kiềm cao (${gateway.worstPh})'
                                  : 'Ổn định (${gateway.worstPh})'),
                        icon: Icons.water_rounded,
                        statusColor:
                            (gateway.worstPh < 7.5 || gateway.worstPh > 8.5)
                            ? AppColors.alertCrimson
                            : AppColors.onlineNeon,
                        isOffline: isDeviceOffline,
                        isCompact: true,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SensorCard(
                        title: 'Oxy DO',
                        value:
                            '${gateway.minDo.toStringAsFixed(1)} - ${gateway.maxDo.toStringAsFixed(1)}',
                        unit: 'mg/L',
                        subtitle: gateway.worstDo < 5.0
                            ? 'Thiếu Oxy (${gateway.worstDo})'
                            : 'Ổn định (${gateway.worstDo})',
                        icon: Icons.waves_rounded,
                        statusColor: gateway.worstDo < 5.0
                            ? AppColors.alertCrimson
                            : AppColors.cyberCyan,
                        isOffline: isDeviceOffline,
                        isCompact: true,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SensorCard(
                        title: 'Nhiệt độ',
                        value:
                            '${gateway.minTemp.toStringAsFixed(1)} - ${gateway.maxTemp.toStringAsFixed(1)}',
                        unit: '°C',
                        subtitle:
                            (gateway.worstTemp < 26.0 ||
                                gateway.worstTemp > 31.0)
                            ? 'Bất thường'
                            : 'Ổn định (${gateway.worstTemp}°C)',
                        icon: Icons.thermostat_rounded,
                        statusColor:
                            (gateway.worstTemp < 26.0 ||
                                gateway.worstTemp > 31.0)
                            ? AppColors.alertCrimson
                            : AppColors.onlineNeon,
                        isOffline: isDeviceOffline,
                        isCompact: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 🟢 Tầng 1.5: CHI TIẾT TỪNG MONITOR NODE (Dòng điện SCT phụ và Pin con)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        'CHI TIẾT THÔNG SỐ TỪNG VỊ TRÍ',
                        style: textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                          fontSize: 9.5,
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                        ),
                      ),
                    ),
                    SizedBox(
                      height: 135,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: gateway.monitors.length,
                        itemBuilder: (context, index) {
                          final monitor = gateway.monitors[index];
                          final hasPhaseLoss = monitor.isPowerLostPhare != 0;
                          final isNodeNormal =
                              monitor.doValue >= 5.0 &&
                              monitor.ph >= 7.5 &&
                              monitor.ph <= 8.5 &&
                              !hasPhaseLoss;
                          return Container(
                            width: 195,
                            margin: const EdgeInsets.only(right: 10),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: hasPhaseLoss
                                  ? (isDark
                                        ? const Color(0xFF331619)
                                        : const Color(0xFFFFEBEC))
                                  : (isDark
                                        ? AppColors.darkCardBg
                                        : AppColors.lightCardBg),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: hasPhaseLoss
                                    ? AppColors.alertCrimson
                                    : (isNodeNormal
                                          ? (isDark
                                                ? Colors.white12
                                                : Colors.black12)
                                          : AppColors.alertCrimson.withOpacity(
                                              0.5,
                                            )),
                                width: hasPhaseLoss ? 2.2 : 1.5,
                              ),
                              boxShadow: [
                                if (!isDark)
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.02),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Flexible(
                                            child: Text(
                                              'Node #${index + 1}',
                                              style: textTheme.bodySmall
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 15.0,
                                                  ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          if (hasPhaseLoss) ...[
                                            const SizedBox(width: 4),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 4,
                                                    vertical: 1.5,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: AppColors.alertCrimson,
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                              child: const Text(
                                                'LỖI PHA',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 8.0,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.battery_3_bar_rounded,
                                          size: 13,
                                          color: monitor.voltage < 3.8
                                              ? AppColors.amberGold
                                              : AppColors.onlineNeon,
                                        ),
                                        const SizedBox(width: 2),
                                        Text(
                                          '${monitor.voltage}V',
                                          style: textTheme.bodySmall?.copyWith(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    _buildMiniMetric(
                                      'pH',
                                      '${monitor.ph}',
                                      monitor.ph < 7.5 || monitor.ph > 8.5,
                                      isDark,
                                    ),
                                    _buildMiniMetric(
                                      'DO',
                                      '${monitor.doValue}',
                                      monitor.doValue < 5.0,
                                      isDark,
                                    ),
                                    _buildMiniMetric(
                                      'T°',
                                      '${monitor.temperature}',
                                      false,
                                      isDark,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        const Text(
                                          'PHA: ',
                                          style: TextStyle(
                                            fontSize: 8,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.offlineGray,
                                          ),
                                        ),
                                        _buildMiniPhaseLed(
                                          'A',
                                          monitor.phaseALost,
                                          isDark,
                                        ),
                                        const SizedBox(width: 2),
                                        _buildMiniPhaseLed(
                                          'B',
                                          monitor.phaseBLost,
                                          isDark,
                                        ),
                                        const SizedBox(width: 2),
                                        _buildMiniPhaseLed(
                                          'C',
                                          monitor.phaseCLost,
                                          isDark,
                                        ),
                                      ],
                                    ),
                                    Row(
                                      children: [
                                        const Text(
                                          'TẢI: ',
                                          style: TextStyle(
                                            fontSize: 8,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.offlineGray,
                                          ),
                                        ),
                                        Text(
                                          '${monitor.sctCurrent}A',
                                          style: const TextStyle(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.cyberCyan,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 🟡 Tầng 2: Khối Vận Hành Tự Động (Automation)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Kịch bản vận hành nhanh
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _isScenesExpanded = !_isScenesExpanded);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkCardBg
                              : AppColors.lightCardBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _isScenesExpanded
                                ? AppColors.cyberCyan.withOpacity(0.4)
                                : (isDark
                                      ? AppColors.offlineGray.withOpacity(0.12)
                                      : AppColors.offlineGray.withOpacity(0.2)),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.bolt_rounded,
                                  color: _isScenesExpanded
                                      ? AppColors.cyberCyan
                                      : (isDark
                                            ? AppColors.darkTextSecondary
                                            : AppColors.lightTextSecondary),
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'KỊCH BẢN VẬN HÀNH NHANH',
                                  style: textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 10,
                                    letterSpacing: 0.5,
                                    color: _isScenesExpanded
                                        ? (isDark
                                              ? Colors.white
                                              : AppColors.lightTextPrimary)
                                        : (isDark
                                              ? AppColors.darkTextSecondary
                                              : AppColors.lightTextSecondary),
                                  ),
                                ),
                              ],
                            ),
                            Icon(
                              _isScenesExpanded
                                  ? Icons.keyboard_arrow_up_rounded
                                  : Icons.keyboard_arrow_down_rounded,
                              size: 18,
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.lightTextSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Nội dung kịch bản
                    AnimatedSize(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeInOut,
                      child: _isScenesExpanded
                          ? Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Column(
                                children: [
                                  SceneButton(
                                    label: 'Cho tôm ăn',
                                    icon: Icons.restaurant_rounded,
                                    triggerType: SceneTriggerType.slide,
                                    isLocked: _isSceneActive || isLostElectric,
                                    isActive:
                                        _isSceneActive &&
                                        _activeSceneLabel == 'Cho tôm ăn',
                                    onTriggered: () =>
                                        _triggerScene('Cho tôm ăn'),
                                  ),
                                  SceneButton(
                                    label: 'Thay nước ao nuôi',
                                    icon: Icons.water_drop_rounded,
                                    triggerType: SceneTriggerType.slide,
                                    isLocked: _isSceneActive || isLostElectric,
                                    isActive:
                                        _isSceneActive &&
                                        _activeSceneLabel ==
                                            'Thay nước ao nuôi',
                                    onTriggered: () =>
                                        _triggerScene('Thay nước ao nuôi'),
                                  ),
                                  SceneButton(
                                    label: 'Ứng phó sự cố khẩn',
                                    icon: Icons.emergency_rounded,
                                    triggerType: SceneTriggerType.slide,
                                    isLocked: _isSceneActive || isLostElectric,
                                    isActive:
                                        _isSceneActive &&
                                        _activeSceneLabel ==
                                            'Ứng phó sự cố khẩn',
                                    onTriggered: () =>
                                        _triggerScene('Ứng phó sự cố khẩn'),
                                  ),
                                ],
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                    const SizedBox(height: 8),

                    // Lịch trình kế tiếp
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkCardBg
                            : AppColors.lightCardBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isDark
                              ? AppColors.offlineGray.withOpacity(0.12)
                              : AppColors.offlineGray.withOpacity(0.2),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.alarm_on_rounded,
                            color: AppColors.cyberCyan,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'LỊCH TRÌNH KẾ TIẾP',
                                  style: textTheme.bodySmall?.copyWith(
                                    fontSize: 9.0,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5,
                                    color: isDark
                                        ? AppColors.darkTextSecondary
                                        : AppColors.lightTextSecondary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Chưa có lịch trình',
                                  style: textTheme.bodyMedium?.copyWith(
                                    fontSize: 12.0,
                                    fontWeight: FontWeight.w600,
                                    color: isDark
                                        ? AppColors.darkTextSecondary
                                        : AppColors.lightTextSecondary,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => SettingsScreen(
                                    initialIsAdmin: _isAdmin,
                                    initialTabIndex: 1,
                                    onRoleChanged: (newRole) {
                                      setState(() => _isAdmin = newRole);
                                    },
                                    onTriggerOTA: () {
                                      setState(() => _isOTAUpdating = true);
                                    },
                                  ),
                                ),
                              );
                            },
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Lịch trình',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.cyberCyan,
                                  ),
                                ),
                                SizedBox(width: 2),
                                Icon(
                                  Icons.arrow_forward_ios_rounded,
                                  size: 9,
                                  color: AppColors.cyberCyan,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // 🔵 Tầng 3: Khối Điện Năng & Điều Khiển Thiết Bị (Power & Control)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'HỆ THỐNG ĐIỀU KHIỂN & PHỤ TẢI',
                      style: textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8,
                      ),
                    ),
                    if (_isSceneActive)
                      Text(
                        '🔒 KHÓA LIÊN ĐỘNG',
                        style: textTheme.bodySmall?.copyWith(
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.cyberCyan,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),

                Container(
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color:
                        (gateway.phaseALost ||
                            gateway.phaseBLost ||
                            gateway.phaseCLost)
                        ? (isDark
                              ? const Color(0xFF331619)
                              : const Color(0xFFFFEBEC))
                        : (isDark
                              ? AppColors.darkCardBg
                              : AppColors.lightCardBg),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isLostElectric
                          ? AppColors.amberGold.withOpacity(0.3)
                          : (gateway.phaseALost ||
                                    gateway.phaseBLost ||
                                    gateway.phaseCLost
                                ? AppColors.alertCrimson.withOpacity(0.4)
                                : AppColors.cyberCyan.withOpacity(0.3)),
                      width: 1.5,
                    ),
                    boxShadow: [
                      if (!isDark)
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Hàng đỉnh: Tiêu đề nhỏ + Trạng thái pha
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.analytics_rounded,
                                size: 14,
                                color: AppColors.cyberCyan,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'ĐIỆN NĂNG & TRẠNG THÁI PHA',
                                style: textTheme.bodySmall?.copyWith(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5,
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.lightTextSecondary,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  (gateway.isLostElectric
                                          ? AppColors.amberGold
                                          : (gateway.phaseALost ||
                                                    gateway.phaseBLost ||
                                                    gateway.phaseCLost
                                                ? AppColors.alertCrimson
                                                : (gateway.sctCurrent > 4.65
                                                      ? AppColors.amberGold
                                                      : AppColors.onlineNeon)))
                                      .withOpacity(0.15),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              gateway.isLostElectric
                                  ? 'PIN DỰ PHÒNG'
                                  : gateway.phaseStatus,
                              style: TextStyle(
                                fontSize: 9.0,
                                fontWeight: FontWeight.bold,
                                color: gateway.isLostElectric
                                    ? AppColors.amberGold
                                    : (gateway.phaseALost ||
                                              gateway.phaseBLost ||
                                              gateway.phaseCLost
                                          ? AppColors.alertCrimson
                                          : (gateway.sctCurrent > 4.65
                                                ? AppColors.amberGold
                                                : AppColors.onlineNeon)),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Hàng giữa: Trạng thái 3 Pha LED bóng bẩy
                      if (!isDeviceOffline)
                        Row(
                          children: [
                            Text(
                              'Nguồn cấp 3 pha:',
                              style: textTheme.bodySmall?.copyWith(
                                fontSize: 10,
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.lightTextSecondary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            _buildPhaseLed('A', gateway.phaseALost, isDark),
                            const SizedBox(width: 6),
                            _buildPhaseLed('B', gateway.phaseBLost, isDark),
                            const SizedBox(width: 6),
                            _buildPhaseLed('C', gateway.phaseCLost, isDark),
                          ],
                        ),
                      const SizedBox(height: 14),

                      // Hàng đo dòng điện (SCT1 & SCT2) với thanh tải Progress Bar
                      Row(
                        children: [
                          // Kênh 1: Trạm Bơm
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'TRẠM BƠM CHÍNH (SCT1)',
                                  style: textTheme.bodySmall?.copyWith(
                                    fontSize: 9.0,
                                    fontWeight: FontWeight.bold,
                                    color: isDark
                                        ? AppColors.darkTextSecondary
                                        : AppColors.lightTextSecondary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.baseline,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: [
                                    Text(
                                      isDeviceOffline
                                          ? '--'
                                          : '${gateway.sctCurrent}',
                                      style: textTheme.titleMedium?.copyWith(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    Text(
                                      'A',
                                      style: textTheme.bodySmall?.copyWith(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.cyberCyan,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                // Thanh đo mức tải
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(3),
                                  child: LinearProgressIndicator(
                                    value: isDeviceOffline
                                        ? 0.0
                                        : (gateway.sctCurrent / 10.0).clamp(
                                            0.0,
                                            1.0,
                                          ),
                                    minHeight: 4,
                                    backgroundColor: isDark
                                        ? Colors.white10
                                        : Colors.black.withOpacity(0.05),
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      gateway.phaseALost ||
                                              gateway.phaseBLost ||
                                              gateway.phaseCLost
                                          ? AppColors.alertCrimson
                                          : (gateway.sctCurrent > 4.65
                                                ? AppColors.amberGold
                                                : AppColors.cyberCyan),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 24),
                          // Kênh 2: Phụ Tải Phụ (SCT2)
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'SỤC KHÍ & PHỤ TẢI (SCT2)',
                                  style: textTheme.bodySmall?.copyWith(
                                    fontSize: 9.0,
                                    fontWeight: FontWeight.bold,
                                    color: isDark
                                        ? AppColors.darkTextSecondary
                                        : AppColors.lightTextSecondary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.baseline,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: [
                                    Text(
                                      isDeviceOffline
                                          ? '--'
                                          : '${gateway.sct2Current}',
                                      style: textTheme.titleMedium?.copyWith(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    Text(
                                      'A',
                                      style: textTheme.bodySmall?.copyWith(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.royalBlue,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                // Thanh đo mức tải
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(3),
                                  child: LinearProgressIndicator(
                                    value: isDeviceOffline
                                        ? 0.0
                                        : (gateway.sct2Current / 5.0).clamp(
                                            0.0,
                                            1.0,
                                          ),
                                    minHeight: 4,
                                    backgroundColor: isDark
                                        ? Colors.white10
                                        : Colors.black.withOpacity(0.05),
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      gateway.phaseALost ||
                                              gateway.phaseBLost ||
                                              gateway.phaseCLost
                                          ? AppColors.alertCrimson
                                          : AppColors.royalBlue,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Lưới 6 Rơ-le hiển thị trọn vẹn tại trang chính
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.25,
                  children: List.generate(6, (index) {
                    String label;
                    IconData icon;
                    switch (index) {
                      case 0:
                        label = 'Sục khí đầm A';
                        icon = Icons.air_rounded;
                        break;
                      case 1:
                        label = 'Sục khí đầm B';
                        icon = Icons.air_rounded;
                        break;
                      case 2:
                        label = 'Bơm cấp nước ao';
                        icon = Icons.opacity_rounded;
                        break;
                      case 3:
                        label = 'Bơm hút xả đáy';
                        icon = Icons.water_damage_rounded;
                        break;
                      case 4:
                        label = 'Hệ thống chiếu sáng';
                        icon = Icons.lightbulb_rounded;
                        break;
                      default:
                        label = 'Rải thức ăn tự động';
                        icon = Icons.restaurant_rounded;
                    }

                    final isPowerRestrictingRelay =
                        index != 2 && index != 4 && index != 5;

                    return RelayButton(
                      label: label,
                      icon: icon,
                      index: index + 1,
                      initialValue: _relayStates[index],
                      isLocked: _isSceneActive,
                      isDisabled:
                          _isPowerRestoring ||
                          (gateway.isLostElectric && isPowerRestrictingRelay),
                      onToggled: (newValue) {
                        if (gateway.isLostElectric && isPowerRestrictingRelay) {
                          _showRelayBlockedBottomSheet();
                        } else {
                          setState(() {
                            _relayStates[index] = newValue;
                            _lastToggled[index] = DateTime.now();
                          });
                          // Gửi lệnh điều khiển relay qua MQTT đến phần cứng
                          ref.read(telemetryProvider.notifier).publishRelayControl(
                            gateway.gatewayId,
                            index, // channel 0-5
                            newValue,
                          );
                        }
                      },
                    );
                  }),
                ),
              ],
            ),
          ),        ],
      ),
    );

    // BỌC NGUYÊN VĂN BỘ LỌC XÁM KHI LWT OFFLINE
    if (isDeviceOffline && !_isOfflineOverlayDismissed) {
      mainContent = ColorFiltered(
        colorFilter: LwtOverlay.grayscaleFilter,
        child: mainContent,
      );
    }

    debugPrint('[DIAG] Dashboard.build() TOTAL: ${buildSw.elapsedMilliseconds}ms');
    return Stack(
      children: [
        // App chính
        mainContent,

        // Lớp phủ LWT sập nguồn chặn chạm
        LwtOverlay(
          isOffline: isDeviceOffline && !_isOfflineOverlayDismissed,
          onClose: () {
            setState(() => _isOfflineOverlayDismissed = true);
          },
          onRetry: () {
            // Kích hoạt kết nối lại MQTT
            ref.read(telemetryProvider.notifier).connectMqtt();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('↻ ĐANG THỬ KẾT NỐI LẠI BROKER...'),
                backgroundColor: AppColors.cyberCyan,
              ),
            );
          },
        ),

        // Lớp phủ OTA nạp firmware chặn chạm
        OtaOverlay(
          isUpdating: _isOTAUpdating,
          onComplete: () {
            setState(() => _isOTAUpdating = false);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  '🎉 NÂNG CẤP FIRMWARE (OTA) THÀNH CÔNG! ESP32 KHỞI ĐỘNG LẠI...',
                ),
                backgroundColor: AppColors.onlineNeon,
              ),
            );
          },
        ),
      ],
    );
  }
}
