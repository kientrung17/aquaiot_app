import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_theme.dart';

class LwtOverlay extends StatelessWidget {
  final bool isOffline;
  final VoidCallback onRetry;
  final VoidCallback? onClose;

  const LwtOverlay({super.key, required this.isOffline, required this.onRetry, this.onClose});

  // Ma trận biến đổi màu Grayscale 100% chuẩn toán học đúng Spec UI
  static const ColorFilter grayscaleFilter = ColorFilter.matrix(<double>[
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0,
    0,
    0,
    1,
    0,
  ]);

  @override
  Widget build(BuildContext context) {
    if (!isOffline) return const SizedBox.shrink();

    final textTheme = Theme.of(context).textTheme;

    return Positioned.fill(
      child: IgnorePointer(
        ignoring: false, // Phong tỏa toàn bộ click
        child: Container(
          color: Colors.black.withOpacity(0.55), // Lớp mờ đen nhẹ trên nền xám
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Center(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.darkCardBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.offlineGray.withOpacity(0.3),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.5),
                          blurRadius: 30,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Icon sập nguồn LWT cảnh báo
                        const Icon(
                          Icons.cloud_off_rounded,
                          color: AppColors.offlineGray,
                          size: 54,
                        ),
                        const SizedBox(height: 16),

                        // Tiêu đề
                        Text(
                          'MẤT KẾT NỐI HOÀN TOÀN',
                          style: textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                          ),
                        ),
                        const SizedBox(height: 8),

                        // Mô tả chi tiết
                        Text(
                          'Thiết bị đã sập nguồn hoặc mất kết nối Internet. Dữ liệu trên màn hình là lịch sử lưu trữ cuối cùng.',
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.darkTextSecondary,
                            fontSize: 12.5,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Nút bấm thử kết nối lại
                        SizedBox(
                          width: double.infinity,
                          height: 44,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              onRetry();
                            },
                            icon: const Icon(Icons.sync_rounded, color: Colors.black),
                            label: const Text(
                              'THỬ KẾT NỐI LẠI',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Nút X tắt overlay — chỉ hiển thị khi onClose được cung cấp
                  if (onClose != null)
                    Positioned(
                      top: -12,
                      right: -12,
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onClose!();
                        },
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: AppColors.offlineGray.withOpacity(0.25),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.offlineGray.withOpacity(0.4),
                              width: 1.5,
                            ),
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
          ),
        ),
      ),
    );
  }
}
