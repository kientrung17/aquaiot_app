import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../core/services/mqtt_service.dart';
import '../core/protobuf/aquacontrol.pb.dart';
import '../core/database/telemetry_db.dart';
import 'log_provider.dart';

class MonitorState {
  final int deviceId;
  final double ph;
  final double doValue;
  final double temperature;
  final double voltage; // Battery voltage (e.g. 4.15V)
  final double sctCurrent; // Monitor sub-load current
  final int isPowerLostPhare; // Bitmask (0 to 7) for local phase loss
  final bool phaseALost;
  final bool phaseBLost;
  final bool phaseCLost;

  MonitorState({
    required this.deviceId,
    required this.ph,
    required this.doValue,
    required this.temperature,
    required this.voltage,
    required this.sctCurrent,
    required this.isPowerLostPhare,
  })  : phaseALost = (isPowerLostPhare & 1) != 0,
        phaseBLost = (isPowerLostPhare & 2) != 0,
        phaseCLost = (isPowerLostPhare & 4) != 0;
}

class GatewayState {
  final int gatewayId;
  final String name;
  final String mqttDeviceId; // Device ID string for MQTT topics (e.g. "163091810856900")
  final double sctCurrent; // SCT1 main pump
  final double sct2Current; // SCT2 secondary load
  final String phaseStatus;
  final int isPowerLostPhare; // Bitmask (0 to 7) for gateway phase loss
  final bool phaseALost;
  final bool phaseBLost;
  final bool phaseCLost;
  final bool isLostElectric;
  final List<MonitorState> monitors;
  final bool isOnline; // MQTT connection state for this device
  final DateTime? lastSeen; // Thời điểm nhận gói tin cuối cùng từ thiết bị
  final List<bool> relayStates; // Trạng thái bật/tắt của 6 relay

  GatewayState({
    required this.gatewayId,
    required this.name,
    this.mqttDeviceId = '',
    required this.sctCurrent,
    required this.sct2Current,
    required this.phaseStatus,
    required this.isPowerLostPhare,
    required this.phaseALost,
    required this.phaseBLost,
    required this.phaseCLost,
    required this.isLostElectric,
    required this.monitors,
    this.isOnline = false,
    this.lastSeen,
    required this.relayStates,
  });

  // Helper getters — trả về 0.0 khi chưa có monitor nào (chưa kết nối)
  double get minPh => monitors.isEmpty ? 0.0 : monitors.map((m) => m.ph).reduce(math.min);
  double get maxPh => monitors.isEmpty ? 0.0 : monitors.map((m) => m.ph).reduce(math.max);
  
  double get minDo => monitors.isEmpty ? 0.0 : monitors.map((m) => m.doValue).reduce(math.min);
  double get maxDo => monitors.isEmpty ? 0.0 : monitors.map((m) => m.doValue).reduce(math.max);
  
  double get minTemp => monitors.isEmpty ? 0.0 : monitors.map((m) => m.temperature).reduce(math.min);
  double get maxTemp => monitors.isEmpty ? 0.0 : monitors.map((m) => m.temperature).reduce(math.max);

  // Worst pH: furthest from the optimal range of 7.5 - 8.5
  double get worstPh {
    if (monitors.isEmpty) return 0.0;
    double worst = monitors.first.ph;
    double maxDeviation = 0.0;
    for (var m in monitors) {
      double dev = 0.0;
      if (m.ph < 7.5) dev = 7.5 - m.ph;
      if (m.ph > 8.5) dev = m.ph - 8.5;
      if (dev > maxDeviation) {
        maxDeviation = dev;
        worst = m.ph;
      }
    }
    return worst;
  }

  // Worst DO: lowest value (critical oxygen depletion)
  double get worstDo => minDo;

  // Worst Temp: highest deviation from ideal 29.5°C
  double get worstTemp {
    if (monitors.isEmpty) return 0.0;
    double worst = monitors.first.temperature;
    double maxDeviation = 0.0;
    for (var m in monitors) {
      double dev = (m.temperature - 29.5).abs();
      if (dev > maxDeviation) {
        maxDeviation = dev;
        worst = m.temperature;
      }
    }
    return worst;
  }

  GatewayState copyWith({
    int? gatewayId,
    String? name,
    String? mqttDeviceId,
    double? sctCurrent,
    double? sct2Current,
    String? phaseStatus,
    int? isPowerLostPhare,
    bool? phaseALost,
    bool? phaseBLost,
    bool? phaseCLost,
    bool? isLostElectric,
    List<MonitorState>? monitors,
    bool? isOnline,
    DateTime? lastSeen,
    List<bool>? relayStates,
  }) {
    final phaseLoss = isPowerLostPhare ?? this.isPowerLostPhare;
    return GatewayState(
      gatewayId: gatewayId ?? this.gatewayId,
      name: name ?? this.name,
      mqttDeviceId: mqttDeviceId ?? this.mqttDeviceId,
      sctCurrent: sctCurrent ?? this.sctCurrent,
      sct2Current: sct2Current ?? this.sct2Current,
      phaseStatus: phaseStatus ?? this.phaseStatus,
      isPowerLostPhare: phaseLoss,
      phaseALost: phaseALost ?? (phaseLoss & 1) != 0,
      phaseBLost: phaseBLost ?? (phaseLoss & 2) != 0,
      phaseCLost: phaseCLost ?? (phaseLoss & 4) != 0,
      isLostElectric: isLostElectric ?? this.isLostElectric,
      monitors: monitors ?? this.monitors,
      isOnline: isOnline ?? this.isOnline,
      lastSeen: lastSeen ?? this.lastSeen,
      relayStates: relayStates ?? this.relayStates,
    );
  }
}

class TelemetryState {
  final List<GatewayState> gateways;
  final int selectedGatewayId;
  final bool isMqttConnected;

  TelemetryState({
    required this.gateways,
    required this.selectedGatewayId,
    this.isMqttConnected = false,
  });

  /// Trả về gateway đang chọn, hoặc null nếu chưa có gateway nào
  GatewayState? get selectedGatewayOrNull {
    if (gateways.isEmpty) return null;
    try {
      return gateways.firstWhere((g) => g.gatewayId == selectedGatewayId);
    } catch (_) {
      return gateways.first;
    }
  }

  TelemetryState copyWith({
    List<GatewayState>? gateways,
    int? selectedGatewayId,
    bool? isMqttConnected,
  }) {
    return TelemetryState(
      gateways: gateways ?? this.gateways,
      selectedGatewayId: selectedGatewayId ?? this.selectedGatewayId,
      isMqttConnected: isMqttConnected ?? this.isMqttConnected,
    );
  }
}

class TelemetryNotifier extends Notifier<TelemetryState> {
  // Track gateway names dynamically
  final Map<int, String> _gatewayNames = {};
  // Track monitor counts per gateway
  final Map<int, int> _monitorCounts = {};
  // Track gateway -> MQTT device ID mapping
  final Map<int, String> _gatewayMqttIds = {};

  final MqttService _mqttService = MqttService();

  // Heartbeat timeout: nếu không nhận data quá 15 giây → đánh dấu offline
  static const _heartbeatInterval = Duration(seconds: 5);
  static const _heartbeatTimeout = Duration(seconds: 15);
  Timer? _heartbeatTimer;

  // Data logging timer
  Timer? _loggingTimer;
  int _loggingIntervalMinutes = 0; // 0 means disabled

  @override
  TelemetryState build() {
    final sw = Stopwatch()..start();
    debugPrint('[DIAG] TelemetryNotifier.build() START');

    // Khởi tạo MQTT callbacks
    _mqttService.onControlStatusReceived = _handleControlStatus;
    _mqttService.onMonitorDataReceived = _handleMonitorData;
    _mqttService.onConnectionChanged = _handleConnectionChanged;
    debugPrint('[DIAG] build() MQTT callbacks set: ${sw.elapsedMilliseconds}ms');

    // Khởi chạy timer kiểm tra heartbeat định kỳ
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(_heartbeatInterval, (_) => _checkHeartbeat());

    // Khởi chạy timer ghi dữ liệu định kỳ
    _setupLoggingTimer();

    // Hủy timer khi provider bị dispose
    ref.onDispose(() {
      _heartbeatTimer?.cancel();
      _loggingTimer?.cancel();
    });

    // Khôi phục ao nuôi từ Hive box
    final box = Hive.box('gateways_box');
    debugPrint('[DIAG] build() Hive.box() accessed: ${sw.elapsedMilliseconds}ms, keys=${box.keys.length}');

    int initialSelectedId = -1;
    if (box.isNotEmpty) {
      for (var key in box.keys) {
        final int id = int.tryParse(key.toString()) ?? 0;
        if (id == 0) continue;
        final data = Map<String, dynamic>.from(box.get(key));
        _gatewayNames[id] = data['name'] as String;
        _monitorCounts[id] = data['monitorCount'] as int;
        _gatewayMqttIds[id] = data['mqttDeviceId'] as String;

        // Đăng ký subscribe MQTT topic cho thiết bị
        _mqttService.subscribeToDevice(_gatewayMqttIds[id]!);
      }
      if (_gatewayNames.isNotEmpty) {
        initialSelectedId = _gatewayNames.keys.first;
      }
      debugPrint('[DIAG] build() Hive data loaded + subscribed: ${sw.elapsedMilliseconds}ms');
    }

    // Tự động kết nối MQTT khi khởi động nếu đã có ao nuôi
    if (box.isNotEmpty) {
      debugPrint('[DIAG] build() calling connectMqtt()...');
      connectMqtt();
      debugPrint('[DIAG] build() connectMqtt() dispatched: ${sw.elapsedMilliseconds}ms');
    }

    // Khởi tạo state từ dữ liệu lưu trữ — dựng danh sách GatewayState đồng bộ
    if (box.isNotEmpty) {
      final gateways = _gatewayNames.keys.map((id) {
        final monitorCount = _monitorCounts[id] ?? 0;
        final mqttId = _gatewayMqttIds[id] ?? id.toString();
        return GatewayState(
          gatewayId: id,
          name: _gatewayNames[id]!,
          mqttDeviceId: mqttId,
          sctCurrent: 0.0,
          sct2Current: 0.0,
          phaseStatus: 'Chờ kết nối...',
          isPowerLostPhare: 0,
          phaseALost: false,
          phaseBLost: false,
          phaseCLost: false,
          isLostElectric: false,
          relayStates: List.filled(6, false),
          monitors: List.generate(monitorCount, (i) {
            return MonitorState(
              deviceId: i + 1,
              ph: 0.0,
              doValue: 0.0,
              temperature: 0.0,
              voltage: 0.0,
              sctCurrent: 0.0,
              isPowerLostPhare: 0,
            );
          }),
        );
      }).toList();

      return TelemetryState(
        gateways: gateways,
        selectedGatewayId: initialSelectedId,
      );
    }

    // Khởi tạo sạch — không có gateway nào cho đến khi người dùng thêm hoặc MQTT kết nối
    return TelemetryState(
      gateways: [],
      selectedGatewayId: -1,
    );
  }

  /// Kết nối MQTT đến HiveMQ Cloud
  Future<void> connectMqtt() async {
    await _mqttService.connect();
  }

  /// Ngắt kết nối MQTT
  void disconnectMqtt() {
    _mqttService.disconnect();
  }

  /// Cập nhật chu kỳ lưu dữ liệu
  void setLoggingInterval(int minutes) {
    _loggingIntervalMinutes = minutes;
    final box = Hive.box('settings_box');
    box.put('logging_interval', minutes);
    _setupLoggingTimer();
  }

  void _setupLoggingTimer() {
    _loggingTimer?.cancel();
    final box = Hive.box('settings_box');
    _loggingIntervalMinutes = box.get('logging_interval', defaultValue: 0);

    if (_loggingIntervalMinutes > 0) {
      _loggingTimer = Timer.periodic(Duration(minutes: _loggingIntervalMinutes), (_) => _logDataToDb());
    }
  }

  Future<void> _logDataToDb() async {
    final now = DateTime.now();
    for (var gateway in state.gateways) {
      if (!gateway.isOnline) continue;

      // Lưu log cho gateway (tổng quát)
      final gwLog = TelemetryLog(
        gatewayId: gateway.gatewayId,
        deviceId: 0,
        timestamp: now,
        ph: 0.0, // Gateway level doesn't have these, or could be average
        doValue: 0.0,
        temperature: 0.0,
        sctCurrent: gateway.sctCurrent,
        sct2Current: gateway.sct2Current,
      );
      await TelemetryDatabase.instance.insertLog(gwLog);

      // Lưu log cho các monitors (node con)
      for (var monitor in gateway.monitors) {
        final monLog = TelemetryLog(
          gatewayId: gateway.gatewayId,
          deviceId: monitor.deviceId,
          timestamp: now,
          ph: monitor.ph,
          doValue: monitor.doValue,
          temperature: monitor.temperature,
          sctCurrent: monitor.sctCurrent,
          sct2Current: monitor.voltage, // Store voltage in sct2Current for monitor
        );
        await TelemetryDatabase.instance.insertLog(monLog);
      }
    }
  }

  void renameGateway(int id, String newName) {
    if (_gatewayNames.containsKey(id) && newName.trim().isNotEmpty) {
      _gatewayNames[id] = newName.trim();

      // Cập nhật Hive
      final box = Hive.box('gateways_box');
      final currentData = Map<String, dynamic>.from(box.get(id.toString()) ?? {});
      box.put(id.toString(), {
        ...currentData,
        'name': newName.trim(),
      });

      _rebuildState();
    }
  }

  /// Thêm gateway mới và đăng ký subscribe MQTT topic cho nó.
  /// [mqttDeviceId] — Device ID string phát từ mạch Control Hub (e.g. "163091810856900")
  void addGateway(int id, String name, int monitorCount, {String mqttDeviceId = ''}) {
    final sw = Stopwatch()..start();
    debugPrint('[DIAG] addGateway START: id=$id, name=$name');
    if (!_gatewayNames.containsKey(id) && name.trim().isNotEmpty) {
      _gatewayNames[id] = name.trim();
      _monitorCounts[id] = monitorCount;
      
      final deviceIdStr = mqttDeviceId.isNotEmpty ? mqttDeviceId : id.toString();
      _gatewayMqttIds[id] = deviceIdStr;
      debugPrint('[DIAG] addGateway maps updated: ${sw.elapsedMilliseconds}ms');

      _mqttService.subscribeToDevice(deviceIdStr);
      debugPrint('[DIAG] addGateway subscribeToDevice done: ${sw.elapsedMilliseconds}ms');

      _rebuildState(newSelectedId: id);
      debugPrint('[DIAG] addGateway _rebuildState done: ${sw.elapsedMilliseconds}ms');

      // Fire-and-forget Hive write
      final hiveSw = Stopwatch()..start();
      Hive.box('gateways_box').put(id.toString(), {
        'name': name.trim(),
        'monitorCount': monitorCount,
        'mqttDeviceId': deviceIdStr,
      }).then((_) {
        debugPrint('[DIAG] Hive put completed: ${hiveSw.elapsedMilliseconds}ms');
      }).catchError((e) {
        debugPrint('[DIAG] Hive put error after ${hiveSw.elapsedMilliseconds}ms: $e');
      });
      debugPrint('[DIAG] addGateway Hive.put() dispatched: ${sw.elapsedMilliseconds}ms');
    }
    debugPrint('[DIAG] addGateway TOTAL: ${sw.elapsedMilliseconds}ms');
  }

  void deleteGateway(int id) {
    _gatewayNames.remove(id);
    _monitorCounts.remove(id);
    final mqttId = _gatewayMqttIds.remove(id);
    if (mqttId != null) {
      _mqttService.unsubscribeFromDevice(mqttId);
    }

    // Xóa khỏi Hive
    Hive.box('gateways_box').delete(id.toString());

    int newSelectedId = state.selectedGatewayId;
    if (state.selectedGatewayId == id) {
      if (_gatewayNames.isNotEmpty) {
        newSelectedId = _gatewayNames.keys.first;
      } else {
        newSelectedId = -1;
      }
    }

    _rebuildState(newSelectedId: newSelectedId);
  }

  void selectGateway(int id) {
    state = state.copyWith(selectedGatewayId: id);
  }

  /// Gửi lệnh điều khiển relay qua MQTT
  void publishRelayControl(int gatewayId, int channel, bool status) {
    final deviceIdStr = _gatewayMqttIds[gatewayId];
    if (deviceIdStr == null) {
      debugPrint('[TelemetryNotifier] No MQTT device ID for gateway $gatewayId');
      return;
    }
    _mqttService.publishRelayControl(deviceIdStr, channel, status);
  }

  // ── MQTT Data Handlers ─────────────────────────────────────

  void _addLog(String message, String category) {
    ref.read(logProvider.notifier).addLog(message, category);
  }

  List<String> _getLostPhases(int mask) {
    final phases = <String>[];
    if ((mask & 1) != 0) phases.add('A');
    if ((mask & 2) != 0) phases.add('B');
    if ((mask & 4) != 0) phases.add('C');
    return phases;
  }

  String _getRelayLabel(int index) {
    switch (index) {
      case 0: return 'Sục khí đầm A';
      case 1: return 'Sục khí đầm B';
      case 2: return 'Bơm cấp nước ao';
      case 3: return 'Bơm hút xả đáy';
      case 4: return 'Hệ thống chiếu sáng';
      default: return 'Rải thức ăn tự động';
    }
  }

  /// Xử lý ControlStatusData (từ mạch Control Hub)
  void _handleControlStatus(String deviceIdStr, ControlStatusData data) {
    // Tìm gateway có mqttDeviceId khớp
    final gatewayEntry = _gatewayMqttIds.entries
        .where((e) => e.value == deviceIdStr)
        .firstOrNull;
    if (gatewayEntry == null) {
      debugPrint('[TelemetryNotifier] Received status for unknown device: $deviceIdStr');
      return;
    }
    final gatewayId = gatewayEntry.key;

    final gateways = List<GatewayState>.from(state.gateways);
    final idx = gateways.indexWhere((g) => g.gatewayId == gatewayId);
    if (idx == -1) return;

    // Decode protobuf values (firmware encodes as x100 integers)
    final sctCurrent = data.ampeChannel1x100 / 100.0;
    final sct2Current = data.ampeChannel2x100 / 100.0;
    final phaseLoss = data.isPowerLostPhare;
    final lostElectric = data.isLostElectric != 0;

    final existingGateway = gateways[idx];

    // 1. Phát hiện sự kiện mất điện lưới
    final oldLostElectric = existingGateway.isLostElectric;
    if (lostElectric != oldLostElectric) {
      if (lostElectric) {
        _addLog("Ao \"${existingGateway.name.toUpperCase()}\": ⚠️ MẤT ĐIỆN LƯỚI! Hệ thống đã chuyển sang Pin dự phòng.", "critical");
      } else {
        _addLog("Ao \"${existingGateway.name.toUpperCase()}\": ✓ Có điện lưới trở lại. Đang ổn định hệ thống...", "info");
      }
    }

    // 2. Phát hiện sự cố mất pha
    final oldPhaseLoss = existingGateway.isPowerLostPhare;
    if (phaseLoss != oldPhaseLoss && !lostElectric) {
      final oldPhases = _getLostPhases(oldPhaseLoss);
      final newPhases = _getLostPhases(phaseLoss);
      if (newPhases.length > oldPhases.length) {
        final added = newPhases.where((p) => !oldPhases.contains(p)).toList();
        _addLog("Ao \"${existingGateway.name.toUpperCase()}\": ⚠️ MẤT PHA ${added.join(', ')} ở tủ điện tổng!", "critical");
      } else if (newPhases.length < oldPhases.length) {
        final recovered = oldPhases.where((p) => !newPhases.contains(p)).toList();
        _addLog("Ao \"${existingGateway.name.toUpperCase()}\": ✓ Khôi phục thành công PHA ${recovered.join(', ')}.", "info");
      }
    }

    // Decode relayStatus bitmask
    List<bool> relayStates = existingGateway.relayStates;
    if (data.hasRelayStatus()) {
      final mask = data.relayStatus.toInt();
      final decodedRelayStates = List.generate(6, (i) => (mask & (1 << i)) != 0);

      // 3. Phát hiện thay đổi trạng thái relay từ mạch phản hồi
      for (int i = 0; i < 6; i++) {
        if (decodedRelayStates[i] != relayStates[i]) {
          final label = _getRelayLabel(i);
          _addLog("Ao \"${existingGateway.name.toUpperCase()}\": Mạch phản hồi Relay ${i + 1} ($label) -> ${decodedRelayStates[i] ? 'BẬT' : 'TẮT'}.", "info");
        }
      }
      relayStates = decodedRelayStates;
    }

    // Xác định trạng thái pha
    String phaseStatus;
    if (lostElectric) {
      phaseStatus = 'MẤT ĐIỆN LƯỚI';
    } else if (phaseLoss != 0) {
      final phases = <String>[];
      if ((phaseLoss & 1) != 0) phases.add('A');
      if ((phaseLoss & 2) != 0) phases.add('B');
      if ((phaseLoss & 4) != 0) phases.add('C');
      phaseStatus = 'MẤT PHA ${phases.join(", ")}';
    } else if (sctCurrent > 4.65) {
      phaseStatus = 'QUÁ TẢI';
    } else {
      phaseStatus = 'BÌNH THƯỜNG';
    }
    gateways[idx] = gateways[idx].copyWith(
      sctCurrent: sctCurrent,
      sct2Current: sct2Current,
      isPowerLostPhare: phaseLoss,
      isLostElectric: lostElectric,
      phaseStatus: phaseStatus,
      isOnline: true,
      lastSeen: DateTime.now(),
      relayStates: relayStates,
    );

    state = state.copyWith(gateways: gateways);
  }

  /// Xử lý MonitorData (từ các Node cảm biến con qua mạch Control Hub)
  void _handleMonitorData(String deviceIdStr, MonitorData data) {
    // Tìm gateway có mqttDeviceId khớp
    final gatewayEntry = _gatewayMqttIds.entries
        .where((e) => e.value == deviceIdStr)
        .firstOrNull;
    if (gatewayEntry == null) return;
    final gatewayId = gatewayEntry.key;

    final gateways = List<GatewayState>.from(state.gateways);
    final gwIdx = gateways.indexWhere((g) => g.gatewayId == gatewayId);
    if (gwIdx == -1) return;

    final monitors = List<MonitorState>.from(gateways[gwIdx].monitors);

    // Firmware gửi deviceId là index trong mảng remote_monitors (0-9)
    // Tìm monitor phù hợp hoặc thêm mới nếu chưa tồn tại
    final monitorDeviceId = data.deviceId;
    int monIdx = monitors.indexWhere((m) => m.deviceId == monitorDeviceId);

    final newMonitor = MonitorState(
      deviceId: monitorDeviceId,
      ph: data.pHx100 / 100.0,
      doValue: data.oxyx100 / 100.0,
      temperature: data.temperaturex100 / 100.0,
      voltage: data.voltagex100 / 100.0,
      sctCurrent: data.ampeChannel1x100 / 100.0,
      isPowerLostPhare: data.isPowerLostPhare,
    );

    if (monIdx != -1) {
      monitors[monIdx] = newMonitor;
    } else {
      monitors.add(newMonitor);
    }

    gateways[gwIdx] = gateways[gwIdx].copyWith(
      monitors: monitors,
      isOnline: true,
      lastSeen: DateTime.now(),
    );

    state = state.copyWith(gateways: gateways);
  }

  /// Xử lý sự kiện thay đổi kết nối MQTT
  void _handleConnectionChanged(bool connected) {
    state = state.copyWith(isMqttConnected: connected);
    if (!connected) {
      // Đánh dấu tất cả gateway offline
      final gateways = state.gateways.map((g) => g.copyWith(isOnline: false)).toList();
      state = state.copyWith(gateways: gateways);
    }
  }

  /// Kiểm tra heartbeat: nếu gateway nào không gửi data quá 15 giây → đánh dấu offline
  void _checkHeartbeat() {
    final now = DateTime.now();
    bool changed = false;
    final gateways = state.gateways.map((g) {
      if (g.isOnline && g.lastSeen != null) {
        if (now.difference(g.lastSeen!) > _heartbeatTimeout) {
          debugPrint('[TelemetryNotifier] Gateway ${g.gatewayId} heartbeat timeout — marking offline');
          changed = true;
          return g.copyWith(isOnline: false);
        }
      }
      return g;
    }).toList();
    if (changed) {
      state = state.copyWith(gateways: gateways);
    }
  }

  /// Rebuild state từ _gatewayNames — tạo các gateway/monitor rỗng (chờ MQTT data)
  void _rebuildState({int? newSelectedId}) {
    final sw = Stopwatch()..start();
    debugPrint('[DIAG] _rebuildState START (${_gatewayNames.length} gateways)');

    final gateways = _gatewayNames.keys.map((id) {
      final monitorCount = _monitorCounts[id] ?? 0;
      final mqttId = _gatewayMqttIds[id] ?? id.toString();

      // Giữ lại dữ liệu cũ nếu gateway đã tồn tại
      final existingGw = state.gateways
          .where((g) => g.gatewayId == id)
          .firstOrNull;

      if (existingGw != null) {
        return existingGw.copyWith(
          name: _gatewayNames[id],
          mqttDeviceId: mqttId,
        );
      }

      return GatewayState(
        gatewayId: id,
        name: _gatewayNames[id]!,
        mqttDeviceId: mqttId,
        sctCurrent: 0.0,
        sct2Current: 0.0,
        phaseStatus: 'Chờ kết nối...',
        isPowerLostPhare: 0,
        phaseALost: false,
        phaseBLost: false,
        phaseCLost: false,
        isLostElectric: false,
        relayStates: List.filled(6, false),
        monitors: List.generate(monitorCount, (i) {
          return MonitorState(
            deviceId: i + 1,
            ph: 0.0,
            doValue: 0.0,
            temperature: 0.0,
            voltage: 0.0,
            sctCurrent: 0.0,
            isPowerLostPhare: 0,
          );
        }),
      );
    }).toList();
    debugPrint('[DIAG] _rebuildState gateway objects built: ${sw.elapsedMilliseconds}ms');

    state = TelemetryState(
      gateways: gateways,
      selectedGatewayId: newSelectedId ?? state.selectedGatewayId,
      isMqttConnected: state.isMqttConnected,
    );
    debugPrint('[DIAG] _rebuildState state assigned (notified consumers): ${sw.elapsedMilliseconds}ms');
  }
}

final telemetryProvider = NotifierProvider<TelemetryNotifier, TelemetryState>(() {
  return TelemetryNotifier();
});
