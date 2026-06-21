import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

class SensorCard extends StatelessWidget {
  final String title;
  final String value;
  final String unit;
  final String subtitle;
  final IconData icon;
  final Color statusColor;
  final bool isOffline;
  final bool isLoading;

  final double? progressValue;
  final bool isCompact;

  const SensorCard({
    super.key,
    required this.title,
    required this.value,
    required this.unit,
    required this.subtitle,
    required this.icon,
    required this.statusColor,
    this.isOffline = false,
    this.isLoading = false,
    this.progressValue,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Opacity(
      opacity: isOffline ? 0.4 : 1.0,
      child: Container(
        padding: EdgeInsets.all(isCompact ? 10 : 16),
        decoration: BoxDecoration(
          color: isDark 
              ? AppColors.darkCardBg.withOpacity(0.85) 
              : AppColors.lightCardBg,
          borderRadius: BorderRadius.circular(isCompact ? 12 : 16),
          border: Border.all(
            color: isOffline
                ? AppColors.offlineGray.withOpacity(0.2)
                : statusColor.withOpacity(0.3),
            width: 1.5,
          ),
          boxShadow: [
            if (!isOffline)
              BoxShadow(
                color: isDark 
                    ? statusColor.withOpacity(0.08)
                    : Colors.black.withOpacity(0.05),
                blurRadius: isCompact ? 8 : 15,
                offset: Offset(0, isCompact ? 2 : 4),
              ),
          ],
        ),
        child: isCompact
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          title.toUpperCase(),
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: 9.0,
                            letterSpacing: 0.5,
                            color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                          ),
                        ),
                      ),
                      Icon(
                        icon,
                        size: 13,
                        color: isOffline ? AppColors.offlineGray : statusColor,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          isOffline ? '--' : value,
                          style: textTheme.displayLarge?.copyWith(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            height: 1.0,
                          ),
                        ),
                        const SizedBox(width: 1.5),
                        Text(
                          isOffline ? '' : unit,
                          style: textTheme.titleMedium?.copyWith(
                            fontSize: 10,
                            color: AppColors.cyberCyan,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isOffline ? AppColors.offlineGray : statusColor,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          isOffline ? 'Mất kết nối' : subtitle,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            fontSize: 9.0,
                            fontWeight: FontWeight.w600,
                            color: isOffline
                                ? AppColors.offlineGray
                                : (isDark ? Colors.white70 : AppColors.lightTextPrimary),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Tiêu đề & Icon cảm biến
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        title.toUpperCase(),
                        style: textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                          color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                        ),
                      ),
                      Icon(
                        icon,
                        size: 20,
                        color: isOffline ? AppColors.offlineGray : statusColor,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  
                  // Khu vực vòng đo Radial Gauge viền sáng & Giá trị chính
                  Row(
                    children: [
                      // Radial Indicator thu nhỏ
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            width: 54,
                            height: 54,
                            child: CircularProgressIndicator(
                              value: isOffline ? 0.0 : (progressValue ?? 0.75),
                              strokeWidth: 4,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                isOffline ? AppColors.offlineGray : statusColor,
                              ),
                              backgroundColor: isDark ? AppColors.darkBg : AppColors.lightBg,
                            ),
                          ),
                          if (isLoading)
                            SizedBox(
                              width: 44,
                              height: 44,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  isDark ? Colors.white : AppColors.lightTextPrimary,
                                ),
                              ),
                            )
                          else
                            Icon(
                              icon,
                              size: 22,
                              color: isOffline 
                                  ? AppColors.offlineGray 
                                  : (isDark ? Colors.white : AppColors.lightTextPrimary),
                            ),
                        ],
                      ),
                      const SizedBox(width: 16),
                      
                      // Con số giá trị đo chính
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    isOffline ? '--' : value,
                                    style: textTheme.displayLarge?.copyWith(
                                      fontSize: 30, // Điều chỉnh nhẹ cho thanh thoát
                                      height: 1.0,
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  Text(
                                    isOffline ? '' : unit,
                                    style: textTheme.titleMedium?.copyWith(
                                      color: AppColors.cyberCyan,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  
                  // Nhãn phụ / Subtitle mô tả chi tiết trạng thái
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkBg.withOpacity(0.6) : AppColors.lightBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isOffline ? AppColors.offlineGray : statusColor,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            isOffline ? 'Mất kết nối dữ liệu' : subtitle,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              color: isOffline
                                  ? AppColors.offlineGray
                                  : (isDark ? Colors.white : AppColors.lightTextPrimary),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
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
