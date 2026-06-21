import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_theme.dart';

enum SceneTriggerType { longPress, slide }

class SceneButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final SceneTriggerType triggerType;
  final bool isLocked;
  final bool isActive;
  final VoidCallback onTriggered;

  const SceneButton({
    super.key,
    required this.label,
    required this.icon,
    required this.triggerType,
    required this.onTriggered,
    this.isLocked = false,
    this.isActive = false,
  });

  @override
  State<SceneButton> createState() => _SceneButtonState();
}

class _SceneButtonState extends State<SceneButton> with SingleTickerProviderStateMixin {
  late AnimationController _progressController;
  double _slideDragOffset = 0.0;
  final double _slideMaxDrag = 90.0; // Khoảng cách trượt tối đa
  bool _isSuccess = false;

  @override
  void initState() {
    super.initState();
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2), // Nhấn giữ đúng 2 giây theo đặc tả
    );

    _progressController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _triggerSuccess();
      }
    });
  }

  @override
  void dispose() {
    _progressController.dispose();
    super.dispose();
  }

  void _triggerSuccess() async {
    await HapticFeedback.heavyImpact(); // Rung cảnh báo cực mạnh
    setState(() {
      _isSuccess = true;
      _slideDragOffset = _slideMaxDrag;
    });
    
    // Đợi hiệu ứng thành công hiển thị rồi kích hoạt callback
    await Future.delayed(const Duration(milliseconds: 300));
    widget.onTriggered();
    
    // Reset lại trạng thái nút
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) {
      setState(() {
        _isSuccess = false;
        _slideDragOffset = 0.0;
      });
      _progressController.reset();
    }
  }

  // LOGIC NHẤN GIỮ 2 GIÂY
  void _handleLongPressDown(TapDownDetails details) {
    if (widget.isLocked || _isSuccess) return;
    _progressController.forward();
    HapticFeedback.selectionClick();
  }

  void _handleLongPressUp() {
    if (_progressController.status != AnimationStatus.completed) {
      _progressController.reverse(); // Nếu thả ra giữa chừng thì reset lùi lại
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bool isActuallyLocked = widget.isLocked && !widget.isActive;

    Color itemColor;
    if (isActuallyLocked) {
      itemColor = AppColors.offlineGray.withOpacity(0.5);
    } else if (widget.isActive || _isSuccess) {
      itemColor = AppColors.cyberCyan;
    } else {
      itemColor = AppColors.royalBlue;
    }

    final cardBg = isDark ? AppColors.darkCardBg : AppColors.lightCardBg;
    final sliderBg = isDark ? AppColors.darkBg : AppColors.lightBg;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: widget.isActive || _isSuccess
              ? AppColors.cyberCyan.withOpacity(0.5)
              : (isDark ? AppColors.offlineGray.withOpacity(0.15) : AppColors.offlineGray.withOpacity(0.35)),
          width: 1.5,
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
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Thẻ Icon và Tên kịch bản bên trái
          Expanded(
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: itemColor.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(widget.icon, color: itemColor, size: 22),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.label,
                        style: textTheme.titleMedium?.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: isActuallyLocked 
                              ? AppColors.offlineGray 
                              : (isDark ? Colors.white : AppColors.lightTextPrimary),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.triggerType == SceneTriggerType.longPress
                            ? 'Nhấn giữ 2 giây'
                            : 'Trượt để xác nhận',
                        style: textTheme.bodySmall?.copyWith(fontSize: 9),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Bộ điều khiển chống chạm nhầm bên phải
          if (isActuallyLocked)
            const Icon(Icons.lock_rounded, color: AppColors.offlineGray, size: 20)
          else if (widget.triggerType == SceneTriggerType.longPress)
            // WIDGET NHẤN GIỮ 2 GIÂY VẼ THEO RADIAL PROGRESS
            GestureDetector(
              onTapDown: _handleLongPressDown,
              onTapUp: (_) => _handleLongPressUp(),
              onTapCancel: () => _handleLongPressUp(),
              child: AnimatedBuilder(
                animation: _progressController,
                builder: (context, child) {
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 40,
                        height: 40,
                        child: CircularProgressIndicator(
                          value: _progressController.value,
                          strokeWidth: 3,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            _isSuccess ? AppColors.onlineNeon : AppColors.cyberCyan,
                          ),
                          backgroundColor: sliderBg,
                        ),
                      ),
                      CircleAvatar(
                        radius: 15,
                        backgroundColor: _progressController.isAnimating
                            ? AppColors.cyberCyan.withOpacity(0.2)
                            : sliderBg,
                        child: Icon(
                          _isSuccess ? Icons.check : Icons.touch_app_rounded,
                          size: 14,
                          color: _isSuccess ? AppColors.onlineNeon : AppColors.cyberCyan,
                        ),
                      ),
                    ],
                  );
                },
              ),
            )
          else
            // WIDGET TRƯỢT XÁC NHẬN (SLIDE TO ACTION THU GỌN 130PX)
            GestureDetector(
              onHorizontalDragUpdate: (details) {
                if (widget.isLocked || _isSuccess) return;
                setState(() {
                  _slideDragOffset += details.primaryDelta!;
                  if (_slideDragOffset < 0.0) _slideDragOffset = 0.0;
                  if (_slideDragOffset > _slideMaxDrag) _slideDragOffset = _slideMaxDrag;
                });
              },
              onHorizontalDragEnd: (details) {
                if (widget.isLocked || _isSuccess) return;
                if (_slideDragOffset >= _slideMaxDrag) {
                  _triggerSuccess();
                } else {
                  // Vuốt chưa hết hành trình thì tự trượt lùi về
                  setState(() {
                    _slideDragOffset = 0.0;
                  });
                  HapticFeedback.lightImpact();
                }
              },
              child: Container(
                width: 130, // Thu hẹp từ 180 xuống 130 để giải quyết triệt độ tràn viền
                height: 38,
                decoration: BoxDecoration(
                  color: sliderBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isDark ? AppColors.offlineGray.withOpacity(0.15) : AppColors.offlineGray.withOpacity(0.35),
                  ),
                ),
                child: Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    // Text hướng dẫn chạy ngầm
                    Center(
                      child: Text(
                        _isSuccess ? 'THÀNH CÔNG!' : 'TRƯỢT >>',
                        style: textTheme.bodySmall?.copyWith(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: _isSuccess 
                              ? AppColors.onlineNeon 
                              : (isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary),
                        ),
                      ),
                    ),
                    
                    // Cục trượt chuyển động
                    Positioned(
                      left: _slideDragOffset,
                      child: Container(
                        width: 38,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _isSuccess ? AppColors.onlineNeon : AppColors.royalBlue,
                          boxShadow: [
                            BoxShadow(
                              color: (_isSuccess ? AppColors.onlineNeon : AppColors.royalBlue)
                                  .withOpacity(0.3),
                              blurRadius: 5,
                            ),
                          ],
                        ),
                        child: Icon(
                          _isSuccess ? Icons.done : Icons.keyboard_double_arrow_right_rounded,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
