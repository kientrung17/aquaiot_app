// This is a generated file - do not edit.
//
// Generated from aquacontrol.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

/// =========================================================
/// 1. LỆNH ĐIỀU KHIỂN (App -> Control)
/// Dùng để bật/tắt 6 cái Relay trên mạch Control
/// =========================================================
class ControlRelayData extends $pb.GeneratedMessage {
  factory ControlRelayData({
    $core.int? channel,
    $core.int? statusControl,
  }) {
    final result = create();
    if (channel != null) result.channel = channel;
    if (statusControl != null) result.statusControl = statusControl;
    return result;
  }

  ControlRelayData._();

  factory ControlRelayData.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory ControlRelayData.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ControlRelayData',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'AquaCtrl'),
      createEmptyInstance: create)
    ..aI(1, _omitFieldNames ? '' : 'channel', fieldType: $pb.PbFieldType.QU3)
    ..aI(2, _omitFieldNames ? '' : 'statusControl',
        fieldType: $pb.PbFieldType.QU3);

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ControlRelayData clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ControlRelayData copyWith(void Function(ControlRelayData) updates) =>
      super.copyWith((message) => updates(message as ControlRelayData))
          as ControlRelayData;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ControlRelayData create() => ControlRelayData._();
  @$core.override
  ControlRelayData createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static ControlRelayData getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ControlRelayData>(create);
  static ControlRelayData? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get channel => $_getIZ(0);
  @$pb.TagNumber(1)
  set channel($core.int value) => $_setUnsignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasChannel() => $_has(0);
  @$pb.TagNumber(1)
  void clearChannel() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get statusControl => $_getIZ(1);
  @$pb.TagNumber(2)
  set statusControl($core.int value) => $_setUnsignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasStatusControl() => $_has(1);
  @$pb.TagNumber(2)
  void clearStatusControl() => $_clearField(2);
}

/// =========================================================
/// 2. DỮ LIỆU TỪ MẠCH MONITOR (Monitor -> Control -> App)
/// Chứa đầy đủ các sensor đo đạc chuyên sâu
/// =========================================================
class MonitorData extends $pb.GeneratedMessage {
  factory MonitorData({
    $core.int? deviceId,
    $core.int? ampeChannel1x100,
    $core.int? oxyx100,
    $core.int? pHx100,
    $core.int? voltagex100,
    $core.int? temperaturex100,
    $core.int? isPowerLostPhare,
  }) {
    final result = create();
    if (deviceId != null) result.deviceId = deviceId;
    if (ampeChannel1x100 != null) result.ampeChannel1x100 = ampeChannel1x100;
    if (oxyx100 != null) result.oxyx100 = oxyx100;
    if (pHx100 != null) result.pHx100 = pHx100;
    if (voltagex100 != null) result.voltagex100 = voltagex100;
    if (temperaturex100 != null) result.temperaturex100 = temperaturex100;
    if (isPowerLostPhare != null) result.isPowerLostPhare = isPowerLostPhare;
    return result;
  }

  MonitorData._();

  factory MonitorData.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory MonitorData.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MonitorData',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'AquaCtrl'),
      createEmptyInstance: create)
    ..aI(1, _omitFieldNames ? '' : 'deviceId',
        protoName: 'deviceId', fieldType: $pb.PbFieldType.QU3)
    ..aI(2, _omitFieldNames ? '' : 'AmpeChannel1x100',
        protoName: 'AmpeChannel1x100', fieldType: $pb.PbFieldType.QU3)
    ..aI(3, _omitFieldNames ? '' : 'Oxyx100',
        protoName: 'Oxyx100', fieldType: $pb.PbFieldType.QU3)
    ..aI(4, _omitFieldNames ? '' : 'pHx100',
        protoName: 'pHx100', fieldType: $pb.PbFieldType.QU3)
    ..aI(5, _omitFieldNames ? '' : 'Voltagex100',
        protoName: 'Voltagex100', fieldType: $pb.PbFieldType.QU3)
    ..aI(6, _omitFieldNames ? '' : 'Temperaturex100',
        protoName: 'Temperaturex100', fieldType: $pb.PbFieldType.QU3)
    ..aI(7, _omitFieldNames ? '' : 'IsPowerLostPhare',
        protoName: 'IsPowerLostPhare', fieldType: $pb.PbFieldType.QU3);

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MonitorData clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MonitorData copyWith(void Function(MonitorData) updates) =>
      super.copyWith((message) => updates(message as MonitorData))
          as MonitorData;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static MonitorData create() => MonitorData._();
  @$core.override
  MonitorData createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static MonitorData getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<MonitorData>(create);
  static MonitorData? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get deviceId => $_getIZ(0);
  @$pb.TagNumber(1)
  set deviceId($core.int value) => $_setUnsignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasDeviceId() => $_has(0);
  @$pb.TagNumber(1)
  void clearDeviceId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get ampeChannel1x100 => $_getIZ(1);
  @$pb.TagNumber(2)
  set ampeChannel1x100($core.int value) => $_setUnsignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAmpeChannel1x100() => $_has(1);
  @$pb.TagNumber(2)
  void clearAmpeChannel1x100() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.int get oxyx100 => $_getIZ(2);
  @$pb.TagNumber(3)
  set oxyx100($core.int value) => $_setUnsignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasOxyx100() => $_has(2);
  @$pb.TagNumber(3)
  void clearOxyx100() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.int get pHx100 => $_getIZ(3);
  @$pb.TagNumber(4)
  set pHx100($core.int value) => $_setUnsignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasPHx100() => $_has(3);
  @$pb.TagNumber(4)
  void clearPHx100() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.int get voltagex100 => $_getIZ(4);
  @$pb.TagNumber(5)
  set voltagex100($core.int value) => $_setUnsignedInt32(4, value);
  @$pb.TagNumber(5)
  $core.bool hasVoltagex100() => $_has(4);
  @$pb.TagNumber(5)
  void clearVoltagex100() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.int get temperaturex100 => $_getIZ(5);
  @$pb.TagNumber(6)
  set temperaturex100($core.int value) => $_setUnsignedInt32(5, value);
  @$pb.TagNumber(6)
  $core.bool hasTemperaturex100() => $_has(5);
  @$pb.TagNumber(6)
  void clearTemperaturex100() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.int get isPowerLostPhare => $_getIZ(6);
  @$pb.TagNumber(7)
  set isPowerLostPhare($core.int value) => $_setUnsignedInt32(6, value);
  @$pb.TagNumber(7)
  $core.bool hasIsPowerLostPhare() => $_has(6);
  @$pb.TagNumber(7)
  void clearIsPowerLostPhare() => $_clearField(7);
}

/// =========================================================
/// 3. DỮ LIỆU TỪ MẠCH CONTROL (Control -> App)
/// Báo cáo trạng thái của chính con Gateway (Con Cha)
/// =========================================================
class ControlStatusData extends $pb.GeneratedMessage {
  factory ControlStatusData({
    $core.int? gatewayId,
    $core.int? ampeChannel1x100,
    $core.int? ampeChannel2x100,
    $core.int? isPowerLostPhare,
    $core.int? isLostElectric,
    $core.int? temperaturex100,
    $core.int? voltagex100,
    $core.int? relayStatus,
  }) {
    final result = create();
    if (gatewayId != null) result.gatewayId = gatewayId;
    if (ampeChannel1x100 != null) result.ampeChannel1x100 = ampeChannel1x100;
    if (ampeChannel2x100 != null) result.ampeChannel2x100 = ampeChannel2x100;
    if (isPowerLostPhare != null) result.isPowerLostPhare = isPowerLostPhare;
    if (isLostElectric != null) result.isLostElectric = isLostElectric;
    if (temperaturex100 != null) result.temperaturex100 = temperaturex100;
    if (voltagex100 != null) result.voltagex100 = voltagex100;
    if (relayStatus != null) result.relayStatus = relayStatus;
    return result;
  }

  ControlStatusData._();

  factory ControlStatusData.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory ControlStatusData.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ControlStatusData',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'AquaCtrl'),
      createEmptyInstance: create)
    ..aI(1, _omitFieldNames ? '' : 'gatewayId',
        protoName: 'gatewayId', fieldType: $pb.PbFieldType.QU3)
    ..aI(2, _omitFieldNames ? '' : 'AmpeChannel1x100',
        protoName: 'AmpeChannel1x100', fieldType: $pb.PbFieldType.QU3)
    ..aI(3, _omitFieldNames ? '' : 'AmpeChannel2x100',
        protoName: 'AmpeChannel2x100', fieldType: $pb.PbFieldType.QU3)
    ..aI(4, _omitFieldNames ? '' : 'IsPowerLostPhare',
        protoName: 'IsPowerLostPhare', fieldType: $pb.PbFieldType.QU3)
    ..aI(5, _omitFieldNames ? '' : 'IsLostElectric',
        protoName: 'IsLostElectric', fieldType: $pb.PbFieldType.QU3)
    ..aI(6, _omitFieldNames ? '' : 'Temperaturex100',
        protoName: 'Temperaturex100', fieldType: $pb.PbFieldType.QU3)
    ..aI(7, _omitFieldNames ? '' : 'Voltagex100',
        protoName: 'Voltagex100', fieldType: $pb.PbFieldType.QU3)
    ..aI(8, _omitFieldNames ? '' : 'relayStatus',
        protoName: 'relayStatus', fieldType: $pb.PbFieldType.OU3);

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ControlStatusData clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ControlStatusData copyWith(void Function(ControlStatusData) updates) =>
      super.copyWith((message) => updates(message as ControlStatusData))
          as ControlStatusData;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ControlStatusData create() => ControlStatusData._();
  @$core.override
  ControlStatusData createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static ControlStatusData getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ControlStatusData>(create);
  static ControlStatusData? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get gatewayId => $_getIZ(0);
  @$pb.TagNumber(1)
  set gatewayId($core.int value) => $_setUnsignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasGatewayId() => $_has(0);
  @$pb.TagNumber(1)
  void clearGatewayId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get ampeChannel1x100 => $_getIZ(1);
  @$pb.TagNumber(2)
  set ampeChannel1x100($core.int value) => $_setUnsignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAmpeChannel1x100() => $_has(1);
  @$pb.TagNumber(2)
  void clearAmpeChannel1x100() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.int get ampeChannel2x100 => $_getIZ(2);
  @$pb.TagNumber(3)
  set ampeChannel2x100($core.int value) => $_setUnsignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAmpeChannel2x100() => $_has(2);
  @$pb.TagNumber(3)
  void clearAmpeChannel2x100() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.int get isPowerLostPhare => $_getIZ(3);
  @$pb.TagNumber(4)
  set isPowerLostPhare($core.int value) => $_setUnsignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasIsPowerLostPhare() => $_has(3);
  @$pb.TagNumber(4)
  void clearIsPowerLostPhare() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.int get isLostElectric => $_getIZ(4);
  @$pb.TagNumber(5)
  set isLostElectric($core.int value) => $_setUnsignedInt32(4, value);
  @$pb.TagNumber(5)
  $core.bool hasIsLostElectric() => $_has(4);
  @$pb.TagNumber(5)
  void clearIsLostElectric() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.int get temperaturex100 => $_getIZ(5);
  @$pb.TagNumber(6)
  set temperaturex100($core.int value) => $_setUnsignedInt32(5, value);
  @$pb.TagNumber(6)
  $core.bool hasTemperaturex100() => $_has(5);
  @$pb.TagNumber(6)
  void clearTemperaturex100() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.int get voltagex100 => $_getIZ(6);
  @$pb.TagNumber(7)
  set voltagex100($core.int value) => $_setUnsignedInt32(6, value);
  @$pb.TagNumber(7)
  $core.bool hasVoltagex100() => $_has(6);
  @$pb.TagNumber(7)
  void clearVoltagex100() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.int get relayStatus => $_getIZ(7);
  @$pb.TagNumber(8)
  set relayStatus($core.int value) => $_setUnsignedInt32(7, value);
  @$pb.TagNumber(8)
  $core.bool hasRelayStatus() => $_has(7);
  @$pb.TagNumber(8)
  void clearRelayStatus() => $_clearField(8);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
