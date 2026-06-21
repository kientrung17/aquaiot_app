import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

class CriticalAlertBanner extends StatefulWidget {
  final bool isLostElectric;
  final double voltagePin;
  final double batteryPercentage;

  const CriticalAlertBanner({
    super.key,
    required this.isLostElectric,
    required this.voltagePin,
    required this.batteryPercentage,
  });

  @override
  State<CriticalAlertBanner> createState() => _CriticalAlertBannerState();
}

class _CriticalAlertBannerState extends State<CriticalAlertBanner> with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true); // Chạy nhấp nháy tuần hoàn đúng 1.5s theo spec

    _pulseAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isLostElectric) return const SizedBox.shrink();

    final textTheme = Theme.of(context).textTheme;

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: AppColors.alertCrimson.withOpacity(isDark ? 0.12 : 0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.alertCrimson.withOpacity(_pulseAnimation.value),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.alertCrimson.withOpacity(0.08 * _pulseAnimation.value),
                blurRadius: 15,
                spreadRadius: 2,
              ),
            ],
          ),
          child: child,
        );
      },
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Dòng Header Cảnh báo
            Row(
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: AppColors.alertCrimson,
                  size: 24,
                ),
                const SizedBox(width: 10),
                Text(
                  'CẢNH BÁO MẤT ĐIỆN LƯỚI!',
                  style: textTheme.titleMedium?.copyWith(
                    color: AppColors.alertCrimson,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.0,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            
            // Nội dung chi tiết cảnh báo khóa
            Text(
              'Đã tự động KHÓA điều khiển tải công suất lớn (máy bơm, quạt nước) để bảo vệ tủ nguồn.',
              style: textTheme.bodyMedium?.copyWith(
                color: isDark ? Colors.white : AppColors.lightTextPrimary,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
