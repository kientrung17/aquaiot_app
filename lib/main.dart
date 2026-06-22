import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'core/theme/app_theme.dart';
import 'features/onboarding/splash_screen.dart';

import 'providers/theme_provider.dart';

void main() async {
  // Đảm bảo binding được khởi tạo trước khi gọi Hive
  WidgetsFlutterBinding.ensureInitialized();

  // Khởi tạo Hive
  await Hive.initFlutter();

  // Mở các box lưu trữ
  await Hive.openBox('gateways_box');
  await Hive.openBox('logs_box');
  await Hive.openBox('settings_box');

  // Đảm bảo bọc toàn bộ ứng dụng trong ProviderScope để Riverpod hoạt động ổn định
  runApp(
    const ProviderScope(
      child: MyApp(),
    ),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    
    return MaterialApp(
      title: 'AquaIOT',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode, // Đồng bộ trạng thái động sáng/tối
      home: const SplashScreen(),
    );
  }
}
