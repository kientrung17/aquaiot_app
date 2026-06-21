import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/udp_provisioning_service.dart';

/// Màn hình Setup Stepper + Bridge Screen theo đặc tả AquaIOT_App_UI_Strategy.md
/// Luồng: Bước 1 (Quét QR + Thông tin thiết bị) → Bước 2 (WiFi SSID/Pass) → Bridge Screen (Radar 30s)
///
/// Khi setup thành công, màn hình sẽ Navigator.pop() với kết quả Map:
///   {'id': int, 'name': String, 'monitorCount': int, 'mqttDeviceId': String}
/// Dashboard nhận kết quả này SAU KHI pop animation hoàn tất để tránh ANR.
class DeviceSetupScreen extends StatefulWidget {

  const DeviceSetupScreen({super.key});

  @override
  State<DeviceSetupScreen> createState() => _DeviceSetupScreenState();
}

class _DeviceSetupScreenState extends State<DeviceSetupScreen>
    with TickerProviderStateMixin {
  // ─── STEPPER STATE ───
  int _currentStep = 0; // 0 = Info, 1 = WiFi, 2 = Bridge

  // ─── STEP 0: Device Info ───
  final _idController = TextEditingController();
  final _nameController = TextEditingController(text: '');
  int _monitorCount = 3;

  // ─── STEP 1: WiFi ───
  final _ssidController = TextEditingController();
  final _passController = TextEditingController();
  bool _obscurePass = true;

  // ─── STEP 2: Bridge ───
  late AnimationController _radarController;
  late AnimationController _pulseController;
  int _countdown = 30;
  Timer? _countdownTimer;
  String _bridgeMessage = 'Đang chờ điện thoại kết nối lại Internet...';
  bool _bridgeFailed = false;
  bool _provisionSuccess = false;

  // Track active UDP operation to prevent race conditions on retry
  int _udpOperationId = 0;

  @override
  void initState() {
    super.initState();
    _radarController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
  }

  @override
  void dispose() {
    _idController.dispose();
    _nameController.dispose();
    _ssidController.dispose();
    _passController.dispose();
    _radarController.dispose();
    _pulseController.dispose();
    _countdownTimer?.cancel();
    super.dispose();
  }

  // ═══════════════════════════════════════════════
  //  ACTIONS
  // ═══════════════════════════════════════════════

  void _simulateQrScan() {
    HapticFeedback.mediumImpact();
    // Phase 3: Tích hợp thật với camera QR scanner
    // Tạm thời hiện dialog thông báo
    showDialog(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? AppColors.darkCardBg : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(Icons.qr_code_scanner_rounded,
                  color: isDark ? AppColors.cyberCyan : AppColors.royalBlue),
              const SizedBox(width: 8),
              Text(
                'QUÉT MÃ QR',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : AppColors.lightTextPrimary,
                ),
              ),
            ],
          ),
          content: Text(
            'Tính năng quét mã QR trên mạch Control Hub sẽ được tích hợp ở Phase 3 (Camera + QR Decoder).\n\nHiện tại hãy nhập ID thiết bị thủ công.',
            style: TextStyle(
              fontSize: 13,
              height: 1.5,
              color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                'ĐÃ HIỂU',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.cyberCyan : AppColors.royalBlue,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _goToStep1() {
    final idText = _idController.text.trim();
    final name = _nameController.text.trim();
    final parsedId = int.tryParse(idText);

    if (parsedId == null || name.isEmpty) {
      HapticFeedback.vibrate();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng nhập đầy đủ ID thiết bị và tên ao nuôi!'),
          backgroundColor: AppColors.alertCrimson,
        ),
      );
      return;
    }

    HapticFeedback.selectionClick();
    setState(() => _currentStep = 1);
  }

  void _goToStep2() {
    final ssid = _ssidController.text.trim();
    final pass = _passController.text.trim();

    if (ssid.isEmpty || pass.isEmpty) {
      HapticFeedback.vibrate();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng nhập SSID và mật khẩu WiFi trang trại!'),
          backgroundColor: AppColors.alertCrimson,
        ),
      );
      return;
    }

    HapticFeedback.heavyImpact();
    setState(() {
      _currentStep = 2;
      _countdown = 15;
      _bridgeFailed = false;
      _provisionSuccess = false;
      _bridgeMessage = 'Đang gửi cấu hình WiFi xuống mạch Control Hub...';
    });

    _radarController.repeat();
    _pulseController.repeat(reverse: true);
    _sendUdpConfig(ssid, pass);
  }

  /// Gửi cấu hình WiFi + MQTT xuống mạch Control Hub qua UDP port 8080.
  /// Đây là giao thức thật, khớp với firmware configsystemtask.cpp.
  Future<void> _sendUdpConfig(String ssid, String password) async {
    final udpService = UdpProvisioningService();

    // Tăng operation ID để vô hiệu hóa kết quả từ lần gửi trước (tránh race condition khi retry)
    _udpOperationId++;
    final currentOpId = _udpOperationId;

    // Bắt đầu đếm ngược song song (hiển thị tiến trình cho người dùng)
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || currentOpId != _udpOperationId) {
        timer.cancel();
        return;
      }
      setState(() {
        _countdown--;
        if (_countdown <= 10 && _countdown > 5) {
          _bridgeMessage = 'Đang chờ phản hồi từ mạch Control Hub...';
        } else if (_countdown <= 5 && _countdown > 0) {
          _bridgeMessage = 'Thử lại lần nữa...';
        }
        if (_countdown <= 0) {
          timer.cancel();
        }
      });
    });

    // Gửi cấu hình qua UDP (có retry 3 lần bên trong service)
    final startUdpTime = DateTime.now().toIso8601String();
    debugPrint('[DIAG][$startUdpTime][DeviceSetupScreen] Calling udpService.sendConfig...');
    
    final result = await udpService.sendConfig(
      ssid: ssid,
      password: password,
      timeout: const Duration(seconds: 12),
    );

    final endUdpTime = DateTime.now().toIso8601String();
    debugPrint('[DIAG][$endUdpTime][DeviceSetupScreen] udpService.sendConfig returned: success=${result.success}');

    _countdownTimer?.cancel();

    // Bỏ qua kết quả nếu đã có lần gửi mới (user bấm retry)
    if (!mounted || currentOpId != _udpOperationId) {
      debugPrint('[DIAG][${DateTime.now().toIso8601String()}][DeviceSetupScreen] Operation discarded or widget not mounted.');
      return;
    }

    if (result.success) {
      // Mạch đã nhận cấu hình và sẽ tự khởi động lại
      setState(() {
        _provisionSuccess = true;
        _bridgeMessage = '✓ Mạch đã nhận cấu hình thành công!\n'
            'Mạch đang tự khởi động lại để kết nối WiFi trang trại.\n\n'
            'Hãy chuyển điện thoại về WiFi trang trại hoặc 4G.';
      });
      _radarController.stop();
      _pulseController.stop();
      
      try {
        debugPrint('[DIAG][${DateTime.now().toIso8601String()}][DeviceSetupScreen] Triggering heavy impact haptic feedback...');
        HapticFeedback.heavyImpact();
        debugPrint('[DIAG][${DateTime.now().toIso8601String()}][DeviceSetupScreen] Heavy impact haptic feedback completed.');
      } catch (e) {
        debugPrint('[DIAG][${DateTime.now().toIso8601String()}][DeviceSetupScreen] HapticFeedback error ignored: $e');
      }

      // Tự động hoàn thành sau 3 giây
      final opIdAtSuccess = currentOpId;
      final successScheduleTime = DateTime.now().toIso8601String();
      debugPrint('[DIAG][$successScheduleTime][DeviceSetupScreen] Scheduling completion in 3 seconds...');
      
      Future.delayed(const Duration(seconds: 3), () {
        final delayedTriggerTime = DateTime.now().toIso8601String();
        debugPrint('[DIAG][$delayedTriggerTime][DeviceSetupScreen] 3 seconds delay elapsed.');
        if (mounted && opIdAtSuccess == _udpOperationId) {
          debugPrint('[DIAG][$delayedTriggerTime][DeviceSetupScreen] Calling _completeBridgeSuccess() with deviceId=${result.deviceId}...');
          _completeBridgeSuccess(actualDeviceId: result.deviceId);
        }
      });
    } else {
      // Không nhận được phản hồi
      if (mounted) {
        setState(() {
          _bridgeFailed = true;
          _bridgeMessage = result.message;
        });
        _radarController.stop();
        _pulseController.stop();
        try {
          HapticFeedback.vibrate();
        } catch (_) {}
      }
    }
  }

  void _retryFromWiFi() {
    HapticFeedback.selectionClick();
    _countdownTimer?.cancel();
    _radarController.stop();
    _pulseController.stop();
    setState(() {
      _currentStep = 1;
      _bridgeFailed = false;
    });
  }

  void _completeBridgeSuccess({int? actualDeviceId}) {
    // Dừng và hủy hoạt ảnh/hẹn giờ trước để giải phóng tài nguyên CPU
    _countdownTimer?.cancel();
    _radarController.stop();
    _pulseController.stop();

    // Phase 3: Truyền raw ID text làm mqttDeviceId cho MQTT topic subscription
    // Sử dụng actualDeviceId từ UDP ACK nếu có, nếu không thì fallback về ID nhập tay
    final rawId = _idController.text.trim();
    final parsedId = actualDeviceId ?? (int.tryParse(rawId) ?? 0);
    final finalMqttDeviceId = actualDeviceId != null ? actualDeviceId.toString() : rawId;
    final name = _nameController.text.trim();

    // QUAN TRỌNG: KHÔNG gọi addGateway/callback ở đây!
    // Pop với kết quả Map — Dashboard sẽ nhận và xử lý SAU KHI pop animation hoàn tất.
    // Điều này tách biệt hoàn toàn pop animation khỏi Riverpod state rebuild,
    // tránh ANR trên thiết bị yếu.
    Navigator.pop(context, {
      'id': parsedId,
      'name': name,
      'monitorCount': _monitorCount,
      'mqttDeviceId': finalMqttDeviceId,
    });
  }

  // ═══════════════════════════════════════════════
  //  BUILD
  // ═══════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textTheme = theme.textTheme;

    return Scaffold(
      backgroundColor: _currentStep == 2
          ? const Color(0xFF0A1628) // Bridge: Xanh dương trầm huyền bí
          : theme.scaffoldBackgroundColor,
      appBar: _currentStep == 2
          ? null
          : AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              leading: IconButton(
                icon: Icon(Icons.arrow_back_ios_new_rounded,
                    color: isDark ? Colors.white : AppColors.lightTextPrimary),
                onPressed: () {
                  if (_currentStep > 0) {
                    HapticFeedback.selectionClick();
                    setState(() => _currentStep--);
                  } else {
                    Navigator.pop(context);
                  }
                },
              ),
              title: Text(
                'THÊM THIẾT BỊ MỚI',
                style: textTheme.titleLarge?.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : AppColors.lightTextPrimary,
                ),
              ),
              centerTitle: true,
            ),
      body: Column(
        children: [
          // ─── STEPPER PROGRESS BAR ───
          if (_currentStep < 2)
            _buildStepperIndicator(isDark, textTheme),
          // ─── STEP CONTENT ───
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: _currentStep == 0
                  ? _buildStep0(isDark, textTheme)
                  : _currentStep == 1
                      ? _buildStep1(isDark, textTheme)
                      : _buildBridgeScreen(isDark, textTheme),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════
  //  STEPPER INDICATOR
  // ═══════════════════════════════════════════════

  Widget _buildStepperIndicator(bool isDark, TextTheme textTheme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
      child: Row(
        children: [
          _buildStepDot(0, 'Thiết bị', isDark, textTheme),
          _buildStepLine(0, isDark),
          _buildStepDot(1, 'WiFi', isDark, textTheme),
          _buildStepLine(1, isDark),
          _buildStepDot(2, 'Kết nối', isDark, textTheme),
        ],
      ),
    );
  }

  Widget _buildStepDot(int step, String label, bool isDark, TextTheme textTheme) {
    final isActive = _currentStep >= step;
    final isCurrent = _currentStep == step;
    return Expanded(
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: isCurrent ? 32 : 24,
            height: isCurrent ? 32 : 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isActive
                  ? (isDark ? AppColors.cyberCyan : AppColors.royalBlue)
                  : (isDark ? Colors.white12 : Colors.black12),
              boxShadow: isCurrent
                  ? [
                      BoxShadow(
                        color: (isDark ? AppColors.cyberCyan : AppColors.royalBlue)
                            .withOpacity(0.4),
                        blurRadius: 8,
                        spreadRadius: 1,
                      ),
                    ]
                  : [],
            ),
            child: Center(
              child: isActive
                  ? Icon(
                      step < _currentStep ? Icons.check_rounded : Icons.circle,
                      size: step < _currentStep ? 16 : 8,
                      color: isDark ? Colors.black : Colors.white,
                    )
                  : Text(
                      '${step + 1}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white38 : Colors.black38,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: textTheme.bodySmall?.copyWith(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: isActive
                  ? (isDark ? Colors.white : AppColors.lightTextPrimary)
                  : (isDark ? Colors.white38 : Colors.black38),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepLine(int afterStep, bool isDark) {
    final isActive = _currentStep > afterStep;
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.only(bottom: 16),
        color: isActive
            ? (isDark ? AppColors.cyberCyan : AppColors.royalBlue)
            : (isDark ? Colors.white12 : Colors.black12),
      ),
    );
  }

  // ═══════════════════════════════════════════════
  //  STEP 0 — THÔNG TIN THIẾT BỊ
  // ═══════════════════════════════════════════════

  Widget _buildStep0(bool isDark, TextTheme textTheme) {
    return SingleChildScrollView(
      key: const ValueKey('step0'),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icon header
          Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: (isDark ? AppColors.cyberCyan : AppColors.royalBlue)
                    .withOpacity(0.12),
              ),
              child: Icon(
                Icons.router_rounded,
                size: 36,
                color: isDark ? AppColors.cyberCyan : AppColors.royalBlue,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: Text(
              'CẤU HÌNH CONTROL HUB',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
                color: isDark ? Colors.white : AppColors.lightTextPrimary,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(
              'Nhập thông tin thiết bị mạch cha (Gateway)',
              style: textTheme.bodySmall?.copyWith(
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary,
              ),
            ),
          ),
          const SizedBox(height: 28),

          // ID Thiết bị + QR button
          Text(
            'ID Thiết bị (Gateway ID)',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.lightTextSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _idController,
                  keyboardType: TextInputType.number,
                  style: TextStyle(
                    color: isDark ? Colors.white : AppColors.lightTextPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Nhập hoặc quét QR...',
                    hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
                    filled: true,
                    fillColor: isDark ? AppColors.darkBg : AppColors.lightBg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                decoration: BoxDecoration(
                  color: (isDark ? AppColors.cyberCyan : AppColors.royalBlue)
                      .withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark ? AppColors.cyberCyan : AppColors.royalBlue,
                    width: 1.5,
                  ),
                ),
                child: IconButton(
                  onPressed: _simulateQrScan,
                  icon: Icon(
                    Icons.qr_code_scanner_rounded,
                    color: isDark ? AppColors.cyberCyan : AppColors.royalBlue,
                    size: 24,
                  ),
                  tooltip: 'Quét mã QR trên mạch',
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Tên ao nuôi
          Text(
            'Tên Ao Nuôi',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.lightTextSecondary,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _nameController,
            style: TextStyle(
              color: isDark ? Colors.white : AppColors.lightTextPrimary,
              fontWeight: FontWeight.bold,
            ),
            decoration: InputDecoration(
              hintText: 'VD: Ao nuôi công nghệ cao 1',
              hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
              filled: true,
              fillColor: isDark ? AppColors.darkBg : AppColors.lightBg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            ),
          ),
          const SizedBox(height: 20),

          // Số lượng Node — dùng Wrap thay Row để fix overflow
          Text(
            'Số lượng Node cảm biến con (Monitor Nodes):',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white70 : AppColors.lightTextSecondary,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [1, 2, 3, 4, 5].map((count) {
              final isSelected = _monitorCount == count;
              return ChoiceChip(
                label: Text('$count'),
                selected: isSelected,
                selectedColor:
                    isDark ? AppColors.cyberCyan : AppColors.royalBlue,
                labelStyle: TextStyle(
                  color: isSelected
                      ? Colors.black
                      : (isDark ? Colors.white : Colors.black),
                  fontWeight: FontWeight.bold,
                ),
                onSelected: (selected) {
                  if (selected) {
                    HapticFeedback.selectionClick();
                    setState(() => _monitorCount = count);
                  }
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 32),

          // Nút TIẾP TỤC
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    isDark ? AppColors.cyberCyan : AppColors.royalBlue,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _goToStep1,
              icon: Icon(Icons.arrow_forward_rounded,
                  color: isDark ? Colors.black : Colors.white),
              label: Text(
                'TIẾP TỤC — CẤU HÌNH WIFI',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.black : Colors.white,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════
  //  STEP 1 — CẤU HÌNH WIFI TRANG TRẠI
  // ═══════════════════════════════════════════════

  Widget _buildStep1(bool isDark, TextTheme textTheme) {
    return SingleChildScrollView(
      key: const ValueKey('step1'),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.royalBlue.withOpacity(0.12),
              ),
              child: const Icon(
                Icons.wifi_rounded,
                size: 36,
                color: AppColors.royalBlue,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: Text(
              'CẤU HÌNH WIFI TRANG TRẠI',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
                color: isDark ? Colors.white : AppColors.lightTextPrimary,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(
              'Nhập thông tin mạng WiFi để mạch kết nối Internet',
              style: textTheme.bodySmall?.copyWith(
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary,
              ),
            ),
          ),
          const SizedBox(height: 28),

          // SSID
          Text(
            'Tên mạng WiFi (SSID)',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.lightTextSecondary,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _ssidController,
            style: TextStyle(
              color: isDark ? Colors.white : AppColors.lightTextPrimary,
              fontWeight: FontWeight.bold,
            ),
            decoration: InputDecoration(
              hintText: 'VD: AoNuoi_WiFi_2.4G',
              hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
              filled: true,
              fillColor: isDark ? AppColors.darkBg : AppColors.lightBg,
              prefixIcon: Icon(Icons.wifi_rounded,
                  color: isDark ? AppColors.cyberCyan : AppColors.royalBlue,
                  size: 20),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            ),
          ),
          const SizedBox(height: 20),

          // Password
          Text(
            'Mật khẩu WiFi',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.lightTextSecondary,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _passController,
            obscureText: _obscurePass,
            style: TextStyle(
              color: isDark ? Colors.white : AppColors.lightTextPrimary,
              fontWeight: FontWeight.bold,
            ),
            decoration: InputDecoration(
              hintText: 'Nhập mật khẩu WiFi...',
              hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
              filled: true,
              fillColor: isDark ? AppColors.darkBg : AppColors.lightBg,
              prefixIcon: Icon(Icons.lock_rounded,
                  color: isDark ? AppColors.cyberCyan : AppColors.royalBlue,
                  size: 20),
              suffixIcon: IconButton(
                onPressed: () => setState(() => _obscurePass = !_obscurePass),
                icon: Icon(
                  _obscurePass
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  color: isDark ? Colors.white38 : Colors.black38,
                  size: 20,
                ),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            ),
          ),
          const SizedBox(height: 12),

          // Info box
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.amberGold.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: AppColors.amberGold.withOpacity(0.3), width: 1),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline_rounded,
                    color: AppColors.amberGold, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Mạch Control Hub chỉ hỗ trợ WiFi băng tần 2.4GHz. Đảm bảo router trang trại phát sóng 2.4GHz.',
                    style: textTheme.bodySmall?.copyWith(
                      fontSize: 11,
                      height: 1.4,
                      color: isDark ? Colors.white70 : AppColors.lightTextPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),

          // Nút GỬI CẤU HÌNH
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    isDark ? AppColors.cyberCyan : AppColors.royalBlue,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _goToStep2,
              icon: Icon(Icons.send_rounded,
                  color: isDark ? Colors.black : Colors.white, size: 20),
              label: Text(
                'GỬI CẤU HÌNH & KẾT NỐI',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.black : Colors.white,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════
  //  STEP 2 — BRIDGE SCREEN (Radar + Countdown 30s)
  // ═══════════════════════════════════════════════

  Widget _buildBridgeScreen(bool isDark, TextTheme textTheme) {
    return Stack(
      key: const ValueKey('step2'),
      children: [
        // Main content
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // ─── RADAR ANIMATION ───
              SizedBox(
                width: 220,
                height: 220,
                child: AnimatedBuilder(
                  animation: _radarController,
                  builder: (context, child) {
                    return CustomPaint(
                      painter: _RadarPainter(
                        progress: _radarController.value,
                        pulseProgress: _pulseController.value,
                        failed: _bridgeFailed,
                      ),
                      child: Center(
                        child: AnimatedBuilder(
                          animation: _pulseController,
                          builder: (context, _) {
                            return Icon(
                              _bridgeFailed
                                  ? Icons.error_outline_rounded
                                  : Icons.router_rounded,
                              size: 44,
                              color: _bridgeFailed
                                  ? AppColors.alertCrimson
                                  : AppColors.cyberCyan
                                      .withOpacity(0.6 + _pulseController.value * 0.4),
                            );
                          },
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 32),

              // Countdown text
              if (!_bridgeFailed) ...[
                Text(
                  '$_countdown',
                  style: const TextStyle(
                    fontSize: 48,
                    fontWeight: FontWeight.w800,
                    color: AppColors.cyberCyan,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'GIÂY',
                  style: textTheme.bodySmall?.copyWith(
                    color: Colors.white38,
                    fontSize: 11,
                    letterSpacing: 2,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Text(
                    _bridgeMessage,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: Colors.white70,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                // Progress bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 48),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: (30 - _countdown) / 30.0,
                      minHeight: 4,
                      backgroundColor: Colors.white10,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.cyberCyan),
                    ),
                  ),
                ),
              ],

              // ─── FAILED STATE ───
              if (_bridgeFailed) ...[
                const SizedBox(height: 8),
                const Text(
                  'KẾT NỐI THẤT BẠI',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.alertCrimson,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Text(
                    'Thiết bị không thể kết nối mạng.\nVui lòng kiểm tra lại tên mạng/mật khẩu WiFi.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: Colors.white60,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                // Retry buttons
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.alertCrimson,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: _retryFromWiFi,
                          icon: const Icon(Icons.wifi_rounded,
                              color: Colors.white, size: 20),
                          label: const Text(
                            'QUAY LẠI CẤU HÌNH MẠNG',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(
                                color: Colors.white30, width: 1.5),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close_rounded,
                              color: Colors.white54, size: 20),
                          label: const Text(
                            'HỦY BỎ SETUP',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.white54,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),

        // Top-right close button on Bridge
        Positioned(
          top: MediaQuery.of(context).padding.top + 8,
          right: 8,
          child: IconButton(
            onPressed: () {
              _countdownTimer?.cancel();
              Navigator.pop(context);
            },
            icon: const Icon(Icons.close_rounded, color: Colors.white38, size: 24),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════
//  RADAR PAINTER — Vòng tròn sóng radar đồng tâm
// ═══════════════════════════════════════════════

class _RadarPainter extends CustomPainter {
  final double progress;
  final double pulseProgress;
  final bool failed;

  _RadarPainter({
    required this.progress,
    required this.pulseProgress,
    required this.failed,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width / 2;

    final baseColor = failed ? AppColors.alertCrimson : AppColors.cyberCyan;

    // Vẽ 3 vòng tròn đồng tâm phát xung
    for (int i = 0; i < 3; i++) {
      final waveProgress = (progress + i * 0.33) % 1.0;
      final radius = maxRadius * (0.3 + waveProgress * 0.7);
      final opacity = (1.0 - waveProgress) * 0.4;

      final paint = Paint()
        ..color = baseColor.withOpacity(opacity.clamp(0.0, 1.0))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;

      canvas.drawCircle(center, radius, paint);
    }

    // Vòng tròn trung tâm cố định (device hub)
    final innerPaint = Paint()
      ..color = baseColor.withOpacity(0.08 + pulseProgress * 0.08)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, maxRadius * 0.28, innerPaint);

    final innerBorderPaint = Paint()
      ..color = baseColor.withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(center, maxRadius * 0.28, innerBorderPaint);

    // Vòng ngoài cùng (Internet orbit)
    final outerPaint = Paint()
      ..color = baseColor.withOpacity(0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawCircle(center, maxRadius * 0.95, outerPaint);

    // Chấm "thiết bị" xoay quanh quỹ đạo
    if (!failed) {
      final angle = progress * 2 * math.pi;
      final dotX = center.dx + math.cos(angle) * maxRadius * 0.7;
      final dotY = center.dy + math.sin(angle) * maxRadius * 0.7;
      final dotPaint = Paint()
        ..color = AppColors.cyberCyan
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(dotX, dotY), 5, dotPaint);

      // Glow effect
      final glowPaint = Paint()
        ..color = AppColors.cyberCyan.withOpacity(0.3)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(dotX, dotY), 10, glowPaint);

      // Chấm "điện thoại" quay ngược chiều
      final angle2 = -progress * 2 * math.pi + math.pi;
      final dot2X = center.dx + math.cos(angle2) * maxRadius * 0.9;
      final dot2Y = center.dy + math.sin(angle2) * maxRadius * 0.9;
      final dot2Paint = Paint()
        ..color = AppColors.royalBlue
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(dot2X, dot2Y), 4, dot2Paint);

      final glow2Paint = Paint()
        ..color = AppColors.royalBlue.withOpacity(0.3)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(dot2X, dot2Y), 8, glow2Paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RadarPainter oldDelegate) =>
      progress != oldDelegate.progress ||
      pulseProgress != oldDelegate.pulseProgress ||
      failed != oldDelegate.failed;
}
