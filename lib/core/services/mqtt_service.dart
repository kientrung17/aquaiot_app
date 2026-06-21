import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';
import 'package:typed_data/typed_buffers.dart';
import '../protobuf/aquacontrol.pb.dart';

/// Callback type definitions for telemetry data
typedef OnControlStatusReceived = void Function(
    String deviceIdStr, ControlStatusData data);
typedef OnMonitorDataReceived = void Function(
    String deviceIdStr, MonitorData data);
typedef OnConnectionChanged = void Function(bool connected);

/// Singleton service managing the MQTT connection to HiveMQ Cloud.
///
/// Subscribes to telemetry topics and publishes relay control commands.
/// Wire-compatible with Nanopb (proto2) on the ESP32 firmware.
class MqttService {
  // ── Singleton ──────────────────────────────────────────────
  static final MqttService _instance = MqttService._internal();
  factory MqttService() => _instance;
  MqttService._internal();

  // ── Connection config (from firmware common.cpp) ──────────
  // Xem d:\IOT\ais_controlhubfirmware_v1.2\src\common\common.cpp line 14-20
  String _brokerHost =
      '0a4a8b1e715a4ce5a3bd5e78451cdba8.s1.eu.hivemq.cloud';
  int _brokerPort = 8883;
  String _username = 'esp32_control';
  String _password = 'Pass123456';
  bool _useTls = true;

  MqttServerClient? _client;
  bool _isConnected = false;
  bool _isConnecting = false; // Ngăn chặn kết nối đồng thời gây ANR
  Timer? _reconnectTimer;

  // ── Registered device IDs to subscribe to ─────────────────
  final Set<String> _subscribedDeviceIds = {};

  // ── Callbacks ─────────────────────────────────────────────
  OnControlStatusReceived? onControlStatusReceived;
  OnMonitorDataReceived? onMonitorDataReceived;
  OnConnectionChanged? onConnectionChanged;

  // ── Public Getters ────────────────────────────────────────
  bool get isConnected => _isConnected;

  void _cleanAndDisconnectClient() {
    if (_client != null) {
      debugPrint('[MqttService] Cleaning up and disconnecting client instance...');
      _client!.onConnected = null;
      _client!.onDisconnected = null;
      _client!.onAutoReconnect = null;
      _client!.onAutoReconnected = null;
      try {
        _client!.disconnect();
      } catch (_) {}
      _client = null;
    }
  }

  /// Allow updating broker config at runtime (e.g. from Settings UI)
  void configure({
    required String host,
    required int port,
    required String username,
    required String password,
    bool useTls = true,
  }) {
    _brokerHost = host;
    _brokerPort = port;
    _username = username;
    _password = password;
    _useTls = useTls;
  }

  /// Connect to HiveMQ Cloud and subscribe to all registered device topics.
  Future<void> connect() async {
    if (_isConnected || _isConnecting) return;
    _isConnecting = true;

    // Clear old client callbacks to prevent duplicate reconnection loops
    _cleanAndDisconnectClient();

    try {
      final clientId =
          'aquaiot_flutter_${DateTime.now().millisecondsSinceEpoch}';
      _client = MqttServerClient.withPort(
        _brokerHost,
        clientId,
        _brokerPort,
      );

      // Tắt verbose log (chỉ bật khi cần debug kết nối)
      _client!.logging(on: false);
      _client!.keepAlivePeriod = 30;
      _client!.connectTimeoutPeriod = 10000; // 10 giây timeout
      // Sử dụng cơ chế reconnect thủ công để tránh tranh chấp socket gây ANR
      _client!.autoReconnect = false;
      _client!.resubscribeOnAutoReconnect = false;

      // TLS configuration for HiveMQ Cloud
      if (_useTls) {
        _client!.secure = true;
        // Cho phép chấp nhận chứng chỉ không được xác thực (development/testing)
        _client!.onBadCertificate = (dynamic cert) {
          debugPrint('[MqttService] onBadCertificate called — accepting cert');
          return true;
        };
      }

      // Bắt buộc sử dụng MQTT v3.1.1 (HiveMQ Cloud từ chối v3.1 cũ)
      _client!.setProtocolV311();

      // MQTT CONNECT message with authentication
      _client!.connectionMessage = MqttConnectMessage()
          .withClientIdentifier(clientId)
          .authenticateAs(_username, _password)
          .startClean();

      // Connection callbacks
      _client!.onConnected = _onConnected;
      _client!.onDisconnected = _onDisconnected;
      _client!.onAutoReconnect = _onAutoReconnect;
      _client!.onAutoReconnected = _onAutoReconnected;

      try {
        final mqttSw = Stopwatch()..start();
        debugPrint('[DIAG] MqttService.connect() inner try START');
        debugPrint('[MqttService] Connecting to $_brokerHost:$_brokerPort (TLS=$_useTls) ...');
        
        // Tiền kiểm tra phân giải DNS để tránh treo luồng chính
        debugPrint('[DIAG] DNS pre-check starting...');
        await InternetAddress.lookup(_brokerHost).timeout(const Duration(seconds: 2));
        debugPrint('[DIAG] DNS pre-check passed: ${mqttSw.elapsedMilliseconds}ms');

        debugPrint('[DIAG] _client!.connect() starting...');
        await _client!.connect(_username, _password);
        debugPrint('[DIAG] _client!.connect() completed: ${mqttSw.elapsedMilliseconds}ms');
      } on TimeoutException catch (e) {
        debugPrint('[DIAG] DNS pre-check TIMEOUT: $e');
        _cleanAndDisconnectClient();
        _isConnecting = false;
        _scheduleReconnect();
        return;
      } on NoConnectionException catch (e) {
        debugPrint('[MqttService] NoConnectionException: $e');
        _cleanAndDisconnectClient();
        _isConnecting = false;
        _scheduleReconnect();
        return;
      } on SocketException catch (e) {
        debugPrint('[MqttService] SocketException: $e');
        _cleanAndDisconnectClient();
        _isConnecting = false;
        _scheduleReconnect();
        return;
      } catch (e) {
        debugPrint('[MqttService] Connection error (${e.runtimeType}): $e');
        _cleanAndDisconnectClient();
        _isConnecting = false;
        _scheduleReconnect();
        return;
      }

      if (_client!.connectionStatus?.state == MqttConnectionState.connected) {
        debugPrint('[MqttService] ✓ Connected to HiveMQ Cloud');
        _isConnected = true;
        _isConnecting = false;
        onConnectionChanged?.call(true);
        _cancelReconnect();

        // Subscribe to all registered devices
        _subscribeToAllDevices();

        // Listen for incoming messages
        _client!.updates?.listen(_onMessage);
      } else {
        debugPrint(
            '[MqttService] ✗ Connection failed: ${_client!.connectionStatus}');
        _cleanAndDisconnectClient();
        _isConnecting = false;
        _scheduleReconnect();
      }
    } catch (e) {
      debugPrint('[MqttService] Unexpected error in connect(): $e');
      _cleanAndDisconnectClient();
      _isConnecting = false;
      _scheduleReconnect();
    }
  }

  /// Disconnect from broker
  void disconnect() {
    _cancelReconnect();
    if (_client != null) {
      _client!.onConnected = null;
      _client!.onDisconnected = null;
      _client!.onAutoReconnect = null;
      _client!.onAutoReconnected = null;
      try {
        _client!.disconnect();
      } catch (_) {}
    }
    _isConnected = false;
    _isConnecting = false;
    onConnectionChanged?.call(false);
  }

  // ── Device Subscription Management ────────────────────────

  /// Register a device ID to subscribe to its telemetry topics.
  /// If already connected, subscribes immediately.
  void subscribeToDevice(String deviceId) {
    _subscribedDeviceIds.add(deviceId);
    if (_isConnected && _client != null) {
      _subscribeDevice(deviceId);
    }
  }

  /// Unsubscribe from a device's topics.
  void unsubscribeFromDevice(String deviceId) {
    _subscribedDeviceIds.remove(deviceId);
    if (_isConnected && _client != null) {
      _client!.unsubscribe('devices/$deviceId/telemetry');
      _client!.unsubscribe('devices/$deviceId/telemetry/monitor');
    }
  }

  void _subscribeDevice(String deviceId) {
    // Topic cấu trúc từ firmware mqttmanagertask.cpp line 30-31
    final topicTelemetry = 'devices/$deviceId/telemetry';
    final topicMonitor = 'devices/$deviceId/telemetry/monitor';

    debugPrint('[MqttService] Subscribing to: $topicTelemetry');
    debugPrint('[MqttService] Subscribing to: $topicMonitor');

    _client!.subscribe(topicTelemetry, MqttQos.atLeastOnce);
    _client!.subscribe(topicMonitor, MqttQos.atLeastOnce);
  }

  void _subscribeToAllDevices() {
    for (final deviceId in _subscribedDeviceIds) {
      _subscribeDevice(deviceId);
    }
  }

  // ── Publish Relay Control Command ─────────────────────────

  /// Send a relay control command to a specific device.
  /// [deviceId] — the Control Hub device ID string (e.g. "163091810856900")
  /// [channel] — relay channel number (0-5 for 6 relays)
  /// [status] — true = ON, false = OFF
  void publishRelayControl(String deviceId, int channel, bool status) {
    if (!_isConnected || _client == null) {
      debugPrint('[MqttService] Cannot publish: not connected');
      return;
    }

    // Topic cấu trúc từ firmware mqttmanagertask.cpp line 31
    final topic = 'devices/$deviceId/commands';

    // Encode Protobuf
    final relayData = ControlRelayData(
      channel: channel,
      statusControl: status ? 1 : 0,
    );
    final payloadBytes = relayData.writeToBuffer();

    final builder = MqttClientPayloadBuilder();
    final buffer = Uint8Buffer();
    buffer.addAll(payloadBytes);
    builder.addBuffer(buffer);

    _client!.publishMessage(topic, MqttQos.atLeastOnce, builder.payload!);
    debugPrint(
        '[MqttService] Published relay control: ch=$channel, status=$status -> $topic');
  }

  // ── Message Handler ───────────────────────────────────────

  void _onMessage(List<MqttReceivedMessage<MqttMessage>> messages) {
    for (final msg in messages) {
      final topic = msg.topic;
      final payload =
          (msg.payload as MqttPublishMessage).payload.message;

      debugPrint('[MqttService] >>> Received message on topic: $topic, payload len: ${payload.length}');
      debugPrint('[MqttService] >>> RAW PAYLOAD BYTES: $payload');

      try {
        // Xác định topic type và device ID
        // Pattern: devices/<deviceId>/telemetry OR devices/<deviceId>/telemetry/monitor
        final segments = topic.split('/');
        if (segments.length < 3 || segments[0] != 'devices') continue;

        final deviceIdStr = segments[1];

        if (segments.length == 4 && segments[3] == 'monitor') {
          // MonitorData message
          final monitorData = MonitorData.fromBuffer(payload);
          debugPrint(
              '[MqttService]   => MonitorData: '
              'dev=${monitorData.deviceId}, '
              'pH=${monitorData.pHx100 / 100.0}, '
              'DO=${monitorData.oxyx100 / 100.0}, '
              'T=${monitorData.temperaturex100 / 100.0}°C, '
              'isPowerLostPhare=${monitorData.isPowerLostPhare}');
          onMonitorDataReceived?.call(deviceIdStr, monitorData);
        } else if (segments.length == 3 && segments[2] == 'telemetry') {
          // ControlStatusData message
          final statusData = ControlStatusData.fromBuffer(payload);

          // Lọc giá trị rác: nếu ampe > 100000 (1000A) thì reset về 0
          // (Firmware gửi giá trị x100, nên 100000 = 1000A)
          if (statusData.ampeChannel1x100 > 100000) {
            statusData.ampeChannel1x100 = 0;
          }
          if (statusData.ampeChannel2x100 > 100000) {
            statusData.ampeChannel2x100 = 0;
          }

          debugPrint(
              '[MqttService]   => ControlStatus: '
              'SCT1=${statusData.ampeChannel1x100 / 100.0}A, '
              'SCT2=${statusData.ampeChannel2x100 / 100.0}A, '
              'phaseLoss=${statusData.isPowerLostPhare}, '
              'lostElec=${statusData.isLostElectric}, '
              'relayStatus=${statusData.hasRelayStatus() ? statusData.relayStatus : "N/A"}');
          onControlStatusReceived?.call(deviceIdStr, statusData);
        }
      } catch (e) {
        debugPrint('[MqttService] Error parsing message on $topic: $e');
      }
    }
  }

  // ── Connection Lifecycle Callbacks ────────────────────────

  void _onConnected() {
    debugPrint('[MqttService] ✓ onConnected callback');
    _isConnected = true;
    onConnectionChanged?.call(true);
  }

  void _onDisconnected() {
    debugPrint('[MqttService] ✗ onDisconnected callback — scheduling manual reconnect');
    _isConnected = false;
    onConnectionChanged?.call(false);
    _scheduleReconnect();
  }

  void _onAutoReconnect() {
    debugPrint('[MqttService] ↻ Auto-reconnecting...');
    _isConnected = false;
    onConnectionChanged?.call(false);
  }

  void _onAutoReconnected() {
    debugPrint('[MqttService] ✓ Auto-reconnected');
    _isConnected = true;
    onConnectionChanged?.call(true);
  }

  // ── Reconnection Logic ────────────────────────────────────

  void _scheduleReconnect() {
    _cancelReconnect();
    _reconnectTimer = Timer(const Duration(seconds: 5), () {
      debugPrint('[MqttService] Attempting reconnection...');
      connect();
    });
  }

  void _cancelReconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
  }
}
