import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_theme.dart';

class OtaOverlay extends StatefulWidget {
  final bool isUpdating;
  final VoidCallback onComplete;

  const OtaOverlay({
    super.key,
    required this.isUpdating,
    required this.onComplete,
  });

  @override
  State<OtaOverlay> createState() => _OtaOverlayState();
}

class _OtaOverlayState extends State<OtaOverlay> with SingleTickerProviderStateMixin {
  double _progress = 0.0;
  Timer? _timer;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);

    if (widget.isUpdating) {
      _startMockProgress();
    }
  }

  @override
  void didUpdateWidget(covariant OtaOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isUpdating && !oldWidget.isUpdating) {
      _startMockProgress();
    } else if (!widget.isUpdating) {
      _resetProgress();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  void _startMockProgress() {
    _progress = 0.0;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 150), (timer) {
      setState(() {
        _progress += 0.02; // Tăng dần tiến trình giả lập
        if (_progress >= 1.0) {
          _progress = 1.0;
          _timer?.cancel();
          _triggerComplete();
        }
      });
    });
  }

  void _resetProgress() {
    _timer?.cancel();
    setState(() {
      _progress = 0.0;
    });
  }

  void _triggerComplete() async {
    await HapticFeedback.heavyImpact();
    widget.onComplete();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isUpdating) return const SizedBox.shrink();

    final textTheme = Theme.of(context).textTheme;

    return Positioned.fill(
      child: IgnorePointer(
        ignoring: false, // Ngăn chặn hoàn toàn tương tác của người dùng bên dưới
        child: Container(
          color: Colors.black.withOpacity(0.92), // Nền tối phong tỏa đúng chuẩn UI spec
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Icon phát sóng OTA nhấp nháy đỏ cực mạnh
              AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  return Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.alertCrimson.withOpacity(0.15 * _pulseController.value),
                      border: Border.all(
                        color: AppColors.alertCrimson.withOpacity(_pulseController.value),
                        width: 2,
                      ),
                    ),
                    child: const Icon(
                      Icons.system_update_alt_rounded,
                      color: AppColors.alertCrimson,
                      size: 48,
                    ),
                  );
                },
              ),
              const SizedBox(height: 36),
              
              // Chữ cảnh báo đỏ rực rỡ
              Text(
                '⚠️ ĐANG CẬP NHẬT FIRMWARE (OTA)',
                textAlign: TextAlign.center,
                style: textTheme.titleMedium?.copyWith(
                  color: AppColors.alertCrimson,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Hệ thống đang tiến hành nâng cấp lõi phần cứng.\nTuyệt đối KHÔNG ngắt nguồn điện thiết bị lúc này!',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: Colors.white,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 48),
              
              // Tiến trình phần trăm (%) hiển thị
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'ĐANG NẠP FIRMWARE...',
                    style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '${(_progress * 100).toStringAsFixed(0)}%',
                    style: textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.cyberCyan,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              
              // Thanh tiến trình đỏ nhấp nháy
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: _progress,
                  minHeight: 10,
                  backgroundColor: AppColors.darkCardBg,
                  valueColor: const AlwaysStoppedAnimation<Color>(AppColors.alertCrimson),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
