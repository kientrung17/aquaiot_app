import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_theme.dart';

class AutoTimer {
  final String id;
  final String deviceName;
  final String timeRange;
  final String repeatDays;
  final bool isEnabled;
  final List<int> relayNumbers; // Physical relay numbers on Control Hub (e.g. [1, 3])

  const AutoTimer({
    required this.id,
    required this.deviceName,
    required this.timeRange,
    required this.repeatDays,
    required this.isEnabled,
    required this.relayNumbers,
  });

  AutoTimer copyWith({bool? isEnabled}) {
    return AutoTimer(
      id: id,
      deviceName: deviceName,
      timeRange: timeRange,
      repeatDays: repeatDays,
      isEnabled: isEnabled ?? this.isEnabled,
      relayNumbers: relayNumbers,
    );
  }
}

class TimerTab extends StatefulWidget {
  final bool isAdmin; // true = Admin (đầy đủ quyền), false = Worker (chỉ xem)

  const TimerTab({super.key, required this.isAdmin});

  @override
  State<TimerTab> createState() => _TimerTabState();
}

class _TimerTabState extends State<TimerTab> {
  // Danh sách lịch hẹn giờ (khởi tạo rỗng — chờ người dùng thêm)
  List<AutoTimer> _timers = [];

  void _toggleTimer(int index, bool value) {
    if (!widget.isAdmin) {
      // Worker không được gạt bật/tắt
      HapticFeedback.vibrate();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Quyền Worker: Chỉ có Chủ hồ mới được bật/tắt hẹn giờ!'),
          backgroundColor: AppColors.alertCrimson,
        ),
      );
      return;
    }

    HapticFeedback.selectionClick();
    setState(() {
      _timers[index] = _timers[index].copyWith(isEnabled: value);
    });
  }

  void _showAddTimerDialog() {
    final textTheme = Theme.of(context).textTheme;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    TimeOfDay startTime = const TimeOfDay(hour: 8, minute: 0);
    TimeOfDay endTime = const TimeOfDay(hour: 17, minute: 0);
    
    List<String> selectedDays = [];
    bool repeatEveryday = true;
    List<int> selectedRelays = [4]; // Mặc định chọn Rơ-le 4

    final deviceController = TextEditingController(text: 'Quạt nước mới 4');

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            String formatTimeOfDay(TimeOfDay tod) {
              final hour = tod.hour.toString().padLeft(2, '0');
              final minute = tod.minute.toString().padLeft(2, '0');
              return '$hour:$minute';
            }

            return AlertDialog(
              backgroundColor: isDark ? AppColors.darkCardBg : AppColors.lightCardBg,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Text(
                'Thêm lịch hẹn giờ',
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : AppColors.lightTextPrimary,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Chọn Rơ-le điều khiển (Chọn nhiều)',
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white70 : AppColors.lightTextSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: List.generate(6, (index) {
                        final number = index + 1;
                        final isSelected = selectedRelays.contains(number);
                        return FilterChip(
                          showCheckmark: false,
                          label: Text('Rơ-le $number'),
                          selected: isSelected,
                          selectedColor: AppColors.royalBlue,
                          checkmarkColor: Colors.white,
                          labelStyle: TextStyle(
                            color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                          onSelected: (selected) {
                            setDialogState(() {
                              if (selected) {
                                selectedRelays.add(number);
                              } else {
                                if (selectedRelays.length > 1) {
                                  selectedRelays.remove(number);
                                }
                              }
                              // Tự động cập nhật tên thiết bị gợi nhớ
                              if (selectedRelays.length == 1) {
                                final val = selectedRelays.first;
                                if (val == 1) deviceController.text = 'Máy sục khí đầm 1';
                                else if (val == 2) deviceController.text = 'Máy bơm nước ao nuôi 2';
                                else deviceController.text = 'Quạt nước mới $val';
                              } else {
                                selectedRelays.sort();
                                deviceController.text = 'Tải rơ-le ${selectedRelays.join(", ")}';
                              }
                            });
                          },
                        );
                      }),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Tên thiết bị gợi nhớ',
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white70 : AppColors.lightTextSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: deviceController,
                      style: TextStyle(color: isDark ? Colors.white : AppColors.lightTextPrimary),
                      decoration: InputDecoration(
                        hintText: 'Nhập tên thiết bị (ví dụ: Quạt nước 4)',
                        hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
                        filled: true,
                        fillColor: isDark ? AppColors.darkBg : AppColors.lightBg,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Khoảng thời gian hoạt động',
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white70 : AppColors.lightTextSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: AppColors.royalBlue.withOpacity(0.5)),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            onPressed: () async {
                              final picked = await showTimePicker(
                                context: context,
                                initialTime: startTime,
                              );
                              if (picked != null) {
                                setDialogState(() {
                                  startTime = picked;
                                });
                              }
                            },
                            child: Text(
                              'Từ: ${formatTimeOfDay(startTime)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.royalBlue,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: AppColors.royalBlue.withOpacity(0.5)),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            onPressed: () async {
                              final picked = await showTimePicker(
                                context: context,
                                initialTime: endTime,
                              );
                              if (picked != null) {
                                setDialogState(() {
                                  endTime = picked;
                                });
                              }
                            },
                            child: Text(
                              'Đến: ${formatTimeOfDay(endTime)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.royalBlue,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Lặp lại hàng ngày',
                          style: textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white70 : AppColors.lightTextSecondary,
                          ),
                        ),
                        Switch(
                          value: repeatEveryday,
                          onChanged: (val) {
                            setDialogState(() {
                              repeatEveryday = val;
                              if (repeatEveryday) {
                                selectedDays.clear();
                              }
                            });
                          },
                          activeColor: AppColors.onlineNeon,
                        ),
                      ],
                    ),
                    if (!repeatEveryday) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'].map((day) {
                          final isSelected = selectedDays.contains(day);
                          return ChoiceChip(
                            label: Text(day),
                            selected: isSelected,
                            selectedColor: AppColors.royalBlue,
                            labelStyle: TextStyle(
                              color: isSelected ? Colors.white : (isDark ? Colors.white70 : AppColors.lightTextPrimary),
                              fontSize: 12,
                            ),
                            onSelected: (selected) {
                              setDialogState(() {
                                if (selected) {
                                  selectedDays.add(day);
                                } else {
                                  selectedDays.remove(day);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('HỦY', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.royalBlue,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    final name = deviceController.text.trim();
                    if (name.isEmpty) return;

                    final timeRangeStr = '${formatTimeOfDay(startTime)} - ${formatTimeOfDay(endTime)}';
                    
                    String repeatDaysStr = 'Mỗi ngày';
                    if (!repeatEveryday) {
                      if (selectedDays.isEmpty) {
                        repeatDaysStr = 'Một lần';
                      } else {
                        final dayMap = {
                          'T2': 'Thứ 2',
                          'T3': 'Thứ 3',
                          'T4': 'Thứ 4',
                          'T5': 'Thứ 5',
                          'T6': 'Thứ 6',
                          'T7': 'Thứ 7',
                          'CN': 'Chủ nhật',
                        };
                        selectedDays.sort((a, b) {
                          const order = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
                          return order.indexOf(a).compareTo(order.indexOf(b));
                        });
                        repeatDaysStr = selectedDays.map((d) => dayMap[d]).join(', ');
                      }
                    }

                    setState(() {
                      _timers.add(AutoTimer(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        deviceName: name,
                        timeRange: timeRangeStr,
                        repeatDays: repeatDaysStr,
                        isEnabled: true,
                        relayNumbers: selectedRelays,
                      ));
                    });

                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Đã thêm lịch hẹn giờ cho "$name" vào Rơ-le ${selectedRelays.join(", ")}!'),
                        backgroundColor: AppColors.onlineNeon,
                      ),
                    );
                  },
                  child: const Text('THÊM', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header phân quyền chỉ thị
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'LỊCH HẸN GIỜ TỰ ĐỘNG',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                  color: isDark ? Colors.white : AppColors.lightTextPrimary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: widget.isAdmin 
                      ? AppColors.onlineNeon.withOpacity(0.12)
                      : AppColors.offlineGray.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: widget.isAdmin ? AppColors.onlineNeon : AppColors.offlineGray,
                  ),
                ),
                child: Text(
                  widget.isAdmin ? 'ADMIN' : 'WORKER (CHỈ XEM)',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: widget.isAdmin ? AppColors.onlineNeon : AppColors.offlineGray,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Danh sách Lịch hẹn
          Expanded(
            child: _timers.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.alarm_off_rounded,
                          size: 56,
                          color: isDark
                              ? AppColors.cyberCyan.withOpacity(0.3)
                              : AppColors.royalBlue.withOpacity(0.2),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'CHƯA CÓ LỊCH HẸN GIỜ',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.8,
                            color: isDark ? Colors.white70 : AppColors.lightTextSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Thêm lịch hẹn giờ để tự động\nbật/tắt các rơ-le theo thời gian.',
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium?.copyWith(
                            height: 1.5,
                            color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
              itemCount: _timers.length,
              itemBuilder: (context, index) {
                final timer = _timers[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkCardBg : AppColors.lightCardBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: timer.isEnabled 
                          ? AppColors.royalBlue.withOpacity(0.3) 
                          : (isDark ? AppColors.offlineGray.withOpacity(0.1) : AppColors.offlineGray.withOpacity(0.35)),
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
                      // Chi tiết thông tin
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    timer.deviceName,
                                    style: textTheme.titleMedium?.copyWith(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: timer.isEnabled 
                                          ? (isDark ? Colors.white : AppColors.lightTextPrimary) 
                                          : (isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary),
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: timer.isEnabled 
                                        ? AppColors.royalBlue.withOpacity(0.12)
                                        : (isDark ? AppColors.offlineGray.withOpacity(0.08) : AppColors.offlineGray.withOpacity(0.15)),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: timer.isEnabled 
                                          ? AppColors.royalBlue
                                          : AppColors.offlineGray,
                                      width: 0.8,
                                    ),
                                  ),
                                  child: Text(
                                    'RƠ-LE ${timer.relayNumbers.join(", ")}',
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                      color: timer.isEnabled ? AppColors.royalBlue : AppColors.offlineGray,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(Icons.access_time_filled_rounded, 
                                    size: 14, color: AppColors.cyberCyan),
                                const SizedBox(width: 6),
                                Text(
                                  timer.timeRange,
                                  style: textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? Colors.white : AppColors.lightTextPrimary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              timer.repeatDays,
                              style: textTheme.bodySmall?.copyWith(
                                fontSize: 11,
                                color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Nút Gạt Switch (Chặn thao tác nếu là Worker)
                      Switch(
                        value: timer.isEnabled,
                        onChanged: (val) => _toggleTimer(index, val),
                        activeColor: AppColors.onlineNeon,
                        activeTrackColor: AppColors.onlineNeon.withOpacity(0.2),
                        inactiveThumbColor: AppColors.offlineGray,
                        inactiveTrackColor: isDark ? AppColors.darkBg : AppColors.lightBg,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          // Nút bấm thêm lịch hẹn dành cho Admin
          if (widget.isAdmin)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    _showAddTimerDialog();
                  },
                  icon: const Icon(Icons.add_rounded, color: Colors.white),
                  label: const Text(
                    'THÊM LỊCH HẸN GIỜ',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.0,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.royalBlue,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            )
          else
            // Dành cho Worker: Báo khóa
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: isDark ? AppColors.offlineGray.withOpacity(0.08) : AppColors.offlineGray.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark ? AppColors.offlineGray.withOpacity(0.15) : AppColors.offlineGray.withOpacity(0.35),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.lock_rounded, size: 16, color: AppColors.offlineGray),
                  SizedBox(width: 8),
                  Text(
                    'Chỉ xem lịch hẹn do Chủ hồ thiết lập',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.offlineGray,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
