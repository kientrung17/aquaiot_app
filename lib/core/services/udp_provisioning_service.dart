import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import '../protobuf/aissystem.pb.dart';

/// Result of a UDP provisioning attempt.
class ProvisioningResult {
  final bool success;
  final String message;
  final int? deviceId; // Device ID from ping response (if available)

  ProvisioningResult({
    required this.success,
    required this.message,
    this.deviceId,
  });
}

/// Service to send WiFi + MQTT configuration to the ESP32 Control Hub
/// over UDP (port 8080) while the phone is connected to the `aqua_control` AP.
///
/// Protocol (from firmware configsystemtask.cpp):
///   Packet layout: [MsgID:1byte] [DataLen:2bytes big-endian] [Protobuf payload]
///   MsgID 1 = Ping / Discovery  (App → Mạch, response: 8 bytes deviceId + 1 byte deviceType)
///   MsgID 2 = Write Config       (App → Mạch, payload: ConfigSystemData protobuf)
///   MsgID 3 = Read Config        (App → Mạch)
class UdpProvisioningService {
  // ESP32 AP default gateway IP
  static const String _espApIp = '192.168.4.1';
  // Firmware UDP port (from common.h: UDP_LOCAL_PORT_SYSTEM_CONFIG = 8080)
  static const int _udpPort = 8080;

  // MQTT Broker config mặc định (from firmware common.cpp defaultConfig)
  static const String _defaultMqttUri =
      'mqtts://0a4a8b1e715a4ce5a3bd5e78451cdba8.s1.eu.hivemq.cloud';
  static const int _defaultMqttPort = 8883;
  static const String _defaultMqttUser = 'esp32_control';
  static const String _defaultMqttPass = 'Pass123456';

  /// Ping the ESP32 to check if it's reachable on the AP network.
  /// Returns device ID if successful, null if timeout.
  Future<int?> pingDevice({Duration timeout = const Duration(seconds: 3)}) async {
    RawDatagramSocket? socket;
    try {
      socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      socket.broadcastEnabled = true;

      // Build Ping packet: MsgID=1, DataLen=0
      final pingPacket = Uint8List(3);
      pingPacket[0] = 1; // MsgID = Ping
      pingPacket[1] = 0; // DataLen high byte
      pingPacket[2] = 0; // DataLen low byte

      final target = InternetAddress(_espApIp);
      socket.send(pingPacket, target, _udpPort);
      debugPrint('[UdpProvisioning] Sent Ping to $_espApIp:$_udpPort');

      // Wait for response
      final completer = Completer<int?>();
      late StreamSubscription sub;

      sub = socket.listen((event) {
        if (event == RawSocketEvent.read) {
          final datagram = socket!.receive();
          if (datagram != null && datagram.data.length >= 12) {
            // Response: [MsgID:1] [Len:2] [DeviceID:8bytes] [DeviceType:1byte]
            final data = datagram.data;
            if (data[0] == 1) {
              // Extract 8-byte device ID (little-endian uint64)
              int deviceId = 0;
              for (int i = 0; i < 8; i++) {
                deviceId |= (data[3 + i] & 0xFF) << (i * 8);
              }
              debugPrint('[UdpProvisioning] Ping response: deviceId=$deviceId');
              if (!completer.isCompleted) completer.complete(deviceId);
            }
          }
        }
      });

      // Timeout
      Timer(timeout, () {
        if (!completer.isCompleted) {
          debugPrint('[UdpProvisioning] Ping timeout after ${timeout.inSeconds}s');
          completer.complete(null);
        }
      });

      final result = await completer.future;
      sub.cancel();
      return result;
    } catch (e) {
      debugPrint('[UdpProvisioning] Ping error: $e');
      return null;
    } finally {
      socket?.close();
    }
  }

  /// Send WiFi + MQTT configuration to the ESP32 Control Hub.
  ///
  /// [ssid] — WiFi SSID of the farm network (e.g. "FarmWiFi_2.4G")
  /// [password] — WiFi password
  /// [userSystemId] — System ID string (optional, defaults to "sys000001")
  Future<ProvisioningResult> sendConfig({
    required String ssid,
    required String password,
    String userSystemId = 'sys000001',
    String? mqttUri,
    int? mqttPort,
    String? mqttUser,
    String? mqttPass,
    Duration timeout = const Duration(seconds: 10),
  }) async {
    RawDatagramSocket? socket;
    try {
      // Build ConfigSystemData protobuf
      final config = ConfigSystemData(
        userSystemID: userSystemId,
        ssidWifiSta: ssid,
        passWifiSta: password,
        uriMqtt: mqttUri ?? _defaultMqttUri,
        portMqtt: mqttPort ?? _defaultMqttPort,
        mqttUser: mqttUser ?? _defaultMqttUser,
        mqttPass: mqttPass ?? _defaultMqttPass,
      );

      final protobufPayload = config.writeToBuffer();
      debugPrint(
          '[UdpProvisioning] ConfigSystemData payload: ${protobufPayload.length} bytes');
      debugPrint(
          '[UdpProvisioning] Config: ssid=$ssid, mqttUri=${mqttUri ?? _defaultMqttUri}');

      // Build UDP packet: [MsgID:1] [DataLen:2 big-endian] [Protobuf payload]
      final packetLen = 3 + protobufPayload.length;
      final packet = Uint8List(packetLen);
      packet[0] = 2; // MsgID = CONFIG_SYSTEM_MESSAGE (Ghi cấu hình)
      packet[1] = (protobufPayload.length >> 8) & 0xFF; // DataLen high byte
      packet[2] = protobufPayload.length & 0xFF; // DataLen low byte
      packet.setRange(3, packetLen, protobufPayload);

      // Open UDP socket
      socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      socket.broadcastEnabled = true;

      final target = InternetAddress(_espApIp);

      // Send config packet (firmware sends Ping response as ACK)
      socket.send(packet, target, _udpPort);
      debugPrint('[UdpProvisioning] Sent Config packet ($packetLen bytes) to $_espApIp:$_udpPort');

      // Wait for ACK (Ping response from firmware processorConfigSystemMessage → sendPingResponseToAppCenter)
      final completer = Completer<ProvisioningResult>();
      late StreamSubscription sub;

      sub = socket.listen((event) {
        if (event == RawSocketEvent.read) {
          final datagram = socket!.receive();
          if (datagram != null && datagram.data.length >= 3) {
            final data = datagram.data;
            // Firmware sends Ping response (MsgID=1) as ACK after saving config
            if (data[0] == 1) {
              int? deviceId;
              if (data.length >= 12) {
                deviceId = 0;
                for (int i = 0; i < 8; i++) {
                  deviceId = deviceId! | ((data[3 + i] & 0xFF) << (i * 8));
                }
              }
              final timestamp = DateTime.now().toIso8601String();
              debugPrint('[DIAG][$timestamp][UdpProvisioning] ✓ Config ACK received! DeviceId=$deviceId');
              if (!completer.isCompleted) {
                completer.complete(ProvisioningResult(
                  success: true,
                  message: 'Cấu hình đã được gửi thành công! Mạch sẽ tự khởi động lại.',
                  deviceId: deviceId,
                ));
              }
            }
          }
        }
      });

      // Retry mechanism: send config 3 times with 2s interval using clean Timer
      int retryCount = 0;
      Timer? retryTimer;
      retryTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
        if (completer.isCompleted) {
          timer.cancel();
          return;
        }
        retryCount++;
        if (retryCount > 3) {
          timer.cancel();
          return;
        }
        try {
          socket?.send(packet, target, _udpPort);
          final timestamp = DateTime.now().toIso8601String();
          debugPrint('[DIAG][$timestamp][UdpProvisioning] Retry $retryCount: re-sent Config packet');
        } catch (e) {
          final timestamp = DateTime.now().toIso8601String();
          debugPrint('[DIAG][$timestamp][UdpProvisioning] Retry send error: $e');
          timer.cancel();
        }
      });

      // Timeout
      late Timer timeoutTimer;
      timeoutTimer = Timer(timeout, () {
        if (!completer.isCompleted) {
          final timestamp = DateTime.now().toIso8601String();
          debugPrint('[DIAG][$timestamp][UdpProvisioning] ✗ Config timeout after ${timeout.inSeconds}s');
          sub.cancel();
          completer.complete(ProvisioningResult(
            success: false,
            message: 'Không nhận được phản hồi từ mạch Control Hub.\n'
                'Hãy đảm bảo điện thoại đang kết nối WiFi "aqua_control".',
          ));
        }
      });

      final result = await completer.future;
      final endTimestamp = DateTime.now().toIso8601String();
      debugPrint('[DIAG][$endTimestamp][UdpProvisioning] sendConfig completer future resolved.');
      retryTimer.cancel();
      timeoutTimer.cancel();
      sub.cancel();
      return result;
    } catch (e) {
      debugPrint('[UdpProvisioning] Error: $e');
      return ProvisioningResult(
        success: false,
        message: 'Lỗi kết nối UDP: $e',
      );
    } finally {
      socket?.close();
    }
  }
}
