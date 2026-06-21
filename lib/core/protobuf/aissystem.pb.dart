// This is a generated file - do not edit.
//
// Generated from aissystem.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

class ConfigSystemData extends $pb.GeneratedMessage {
  factory ConfigSystemData({
    $core.String? userSystemID,
    $core.String? ssidWifiSta,
    $core.String? passWifiSta,
    $core.String? uriMqtt,
    $core.int? portMqtt,
    $core.String? mqttUser,
    $core.String? mqttPass,
  }) {
    final result = create();
    if (userSystemID != null) result.userSystemID = userSystemID;
    if (ssidWifiSta != null) result.ssidWifiSta = ssidWifiSta;
    if (passWifiSta != null) result.passWifiSta = passWifiSta;
    if (uriMqtt != null) result.uriMqtt = uriMqtt;
    if (portMqtt != null) result.portMqtt = portMqtt;
    if (mqttUser != null) result.mqttUser = mqttUser;
    if (mqttPass != null) result.mqttPass = mqttPass;
    return result;
  }

  ConfigSystemData._();

  factory ConfigSystemData.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory ConfigSystemData.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ConfigSystemData',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'System'),
      createEmptyInstance: create)
    ..aQS(1, _omitFieldNames ? '' : 'userSystemID', protoName: 'userSystemID')
    ..aQS(2, _omitFieldNames ? '' : 'ssidWifiSta', protoName: 'ssidWifiSta')
    ..aQS(3, _omitFieldNames ? '' : 'passWifiSta', protoName: 'passWifiSta')
    ..aQS(4, _omitFieldNames ? '' : 'uriMqtt', protoName: 'uriMqtt')
    ..aI(5, _omitFieldNames ? '' : 'portMqtt',
        protoName: 'portMqtt', fieldType: $pb.PbFieldType.QU3)
    ..aQS(6, _omitFieldNames ? '' : 'mqttUser', protoName: 'mqttUser')
    ..aQS(7, _omitFieldNames ? '' : 'mqttPass', protoName: 'mqttPass');

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConfigSystemData clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConfigSystemData copyWith(void Function(ConfigSystemData) updates) =>
      super.copyWith((message) => updates(message as ConfigSystemData))
          as ConfigSystemData;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ConfigSystemData create() => ConfigSystemData._();
  @$core.override
  ConfigSystemData createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static ConfigSystemData getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ConfigSystemData>(create);
  static ConfigSystemData? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get userSystemID => $_getSZ(0);
  @$pb.TagNumber(1)
  set userSystemID($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUserSystemID() => $_has(0);
  @$pb.TagNumber(1)
  void clearUserSystemID() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get ssidWifiSta => $_getSZ(1);
  @$pb.TagNumber(2)
  set ssidWifiSta($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSsidWifiSta() => $_has(1);
  @$pb.TagNumber(2)
  void clearSsidWifiSta() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get passWifiSta => $_getSZ(2);
  @$pb.TagNumber(3)
  set passWifiSta($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasPassWifiSta() => $_has(2);
  @$pb.TagNumber(3)
  void clearPassWifiSta() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get uriMqtt => $_getSZ(3);
  @$pb.TagNumber(4)
  set uriMqtt($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasUriMqtt() => $_has(3);
  @$pb.TagNumber(4)
  void clearUriMqtt() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.int get portMqtt => $_getIZ(4);
  @$pb.TagNumber(5)
  set portMqtt($core.int value) => $_setUnsignedInt32(4, value);
  @$pb.TagNumber(5)
  $core.bool hasPortMqtt() => $_has(4);
  @$pb.TagNumber(5)
  void clearPortMqtt() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get mqttUser => $_getSZ(5);
  @$pb.TagNumber(6)
  set mqttUser($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasMqttUser() => $_has(5);
  @$pb.TagNumber(6)
  void clearMqttUser() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get mqttPass => $_getSZ(6);
  @$pb.TagNumber(7)
  set mqttPass($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasMqttPass() => $_has(6);
  @$pb.TagNumber(7)
  void clearMqttPass() => $_clearField(7);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
