import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_theme.dart';

class RelayButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final int index;
  final bool initialValue;
  final bool isLocked;
  final bool isDisabled;
  final Function(bool)? onToggled;

  const RelayButton({
    super.key,
    required this.label,
    required this.icon,
    required this.index,
    this.initialValue = false,
    this.isLocked = false,
    this.isDisabled = false,
    this.onToggled,
  });

  @override
  State<RelayButton> createState() => _RelayButtonState();
}

class _RelayButtonState extends State<RelayButton> with SingleTickerProviderStateMixin {
  late bool _isOn;
  bool _isPending = false;
  late AnimationController _sweepController;

  @override
  void initState() {
    super.initState();
    _isOn = widget.initialValue;
    _sweepController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
  }

  @override
  void didUpdateWidget(covariant RelayButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialValue != widget.initialValue) {
      setState(() {
        _isOn = widget.initialValue;
      });
    }
  }

  @override
  void dispose() {
    _sweepController.dispose();
    super.dispose();
  }

  void _handleTap() async {
    if (widget.isLocked || widget.isDisabled || _isPending) return;

    await HapticFeedback.selectionClick();

    setState(() {
      _isPending = true;
    });

    await Future.delayed(const Duration(milliseconds: 300));

    if (mounted) {
      setState(() {
        _isOn = !_isOn;
        _isPending = false;
      });
      
      if (_isOn) {
        _sweepController.forward(from: 0.0);
      }
      
      if (widget.onToggled != null) {
        widget.onToggled!(_isOn);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bool isActuallyDisabled = widget.isDisabled || widget.isLocked;

    // Use 1 unified color when active (Cyber Cyan) for a clean, professional industrial look
    const Color activeColor = AppColors.cyberCyan;

    final cardBg = isDark ? AppColors.darkCardBg : AppColors.lightCardBg;

    Color cardBgColor;
    Color borderColor;
    Color iconColor;
    Color glowColor;

    if (isActuallyDisabled) {
      cardBgColor = cardBg.withOpacity(0.4);
      borderColor = AppColors.offlineGray.withOpacity(0.15);
      iconColor = AppColors.offlineGray.withOpacity(0.4);
      glowColor = Colors.transparent;
    } else if (_isOn) {
      cardBgColor = isDark ? activeColor.withOpacity(0.08) : activeColor.withOpacity(0.04);
      borderColor = activeColor.withOpacity(0.7);
      iconColor = activeColor;
      glowColor = activeColor.withOpacity(0.15);
    } else {
      cardBgColor = cardBg;
      borderColor = isDark ? AppColors.offlineGray.withOpacity(0.12) : AppColors.offlineGray.withOpacity(0.25);
      iconColor = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
      glowColor = Colors.transparent;
    }

    return GestureDetector(
      onTap: _handleTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: widget.isLocked ? 0.6 : 1.0,
        child: Container(
          decoration: BoxDecoration(
            color: cardBgColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor, width: 1.5),
            boxShadow: [
              if (_isOn && !isActuallyDisabled)
                BoxShadow(
                  color: glowColor,
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                )
              else if (!isDark)
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
            ],
          ),
          child: Stack(
            children: [
              // Neon Sweep Effect when active
              if (_isOn && !isActuallyDisabled)
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _sweepController,
                    builder: (context, child) {
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: FractionalTranslation(
                          translation: Offset(_sweepController.value * 2 - 1, 0),
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.transparent,
                                  activeColor.withOpacity(0.15),
                                  Colors.transparent,
                                ],
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Top Row: Icon and LED
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: _isOn && !isActuallyDisabled 
                                ? activeColor.withOpacity(0.15) 
                                : (isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.03)),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            widget.icon,
                            size: 18,
                            color: iconColor,
                          ),
                        ),
                        if (widget.isLocked)
                          const Icon(Icons.lock_rounded, size: 14, color: AppColors.offlineGray)
                        else
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isActuallyDisabled
                                  ? AppColors.offlineGray.withOpacity(0.5)
                                  : (_isOn ? activeColor : AppColors.offlineGray.withOpacity(0.4)),
                              boxShadow: [
                                if (_isOn && !isActuallyDisabled)
                                  BoxShadow(
                                    color: activeColor,
                                    blurRadius: 6,
                                    spreadRadius: 1,
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    
                    // Device Name & Status
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium?.copyWith(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: isActuallyDisabled 
                                ? AppColors.offlineGray 
                                : (isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'CỔNG ${widget.index}',
                              style: textTheme.bodySmall?.copyWith(
                                fontSize: 9,
                                fontWeight: FontWeight.w600,
                                color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                                letterSpacing: 0.5,
                              ),
                            ),
                            if (_isPending)
                              const SizedBox(
                                width: 8,
                                height: 8,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.2,
                                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.cyberCyan),
                                ),
                              )
                            else
                              Text(
                                isActuallyDisabled
                                    ? 'KHÓA'
                                    : (_isOn ? 'ON' : 'OFF'),
                                style: textTheme.bodySmall?.copyWith(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  color: isActuallyDisabled
                                      ? AppColors.offlineGray
                                      : (_isOn ? activeColor : (isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary)),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
