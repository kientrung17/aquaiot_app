// This is a generated file - do not edit.
//
// Generated from aquacontrol.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports
// ignore_for_file: unused_import

import 'dart:convert' as $convert;
import 'dart:core' as $core;
import 'dart:typed_data' as $typed_data;

@$core.Deprecated('Use controlRelayDataDescriptor instead')
const ControlRelayData$json = {
  '1': 'ControlRelayData',
  '2': [
    {'1': 'channel', '3': 1, '4': 2, '5': 13, '10': 'channel'},
    {'1': 'status_control', '3': 2, '4': 2, '5': 13, '10': 'statusControl'},
  ],
};

/// Descriptor for `ControlRelayData`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List controlRelayDataDescriptor = $convert.base64Decode(
    'ChBDb250cm9sUmVsYXlEYXRhEhgKB2NoYW5uZWwYASACKA1SB2NoYW5uZWwSJQoOc3RhdHVzX2'
    'NvbnRyb2wYAiACKA1SDXN0YXR1c0NvbnRyb2w=');

@$core.Deprecated('Use monitorDataDescriptor instead')
const MonitorData$json = {
  '1': 'MonitorData',
  '2': [
    {'1': 'deviceId', '3': 1, '4': 2, '5': 13, '10': 'deviceId'},
    {
      '1': 'AmpeChannel1x100',
      '3': 2,
      '4': 2,
      '5': 13,
      '10': 'AmpeChannel1x100'
    },
    {'1': 'Oxyx100', '3': 3, '4': 2, '5': 13, '10': 'Oxyx100'},
    {'1': 'pHx100', '3': 4, '4': 2, '5': 13, '10': 'pHx100'},
    {'1': 'Voltagex100', '3': 5, '4': 2, '5': 13, '10': 'Voltagex100'},
    {'1': 'Temperaturex100', '3': 6, '4': 2, '5': 13, '10': 'Temperaturex100'},
    {
      '1': 'IsPowerLostPhare',
      '3': 7,
      '4': 2,
      '5': 13,
      '10': 'IsPowerLostPhare'
    },
  ],
};

/// Descriptor for `MonitorData`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List monitorDataDescriptor = $convert.base64Decode(
    'CgtNb25pdG9yRGF0YRIaCghkZXZpY2VJZBgBIAIoDVIIZGV2aWNlSWQSKgoQQW1wZUNoYW5uZW'
    'wxeDEwMBgCIAIoDVIQQW1wZUNoYW5uZWwxeDEwMBIYCgdPeHl4MTAwGAMgAigNUgdPeHl4MTAw'
    'EhYKBnBIeDEwMBgEIAIoDVIGcEh4MTAwEiAKC1ZvbHRhZ2V4MTAwGAUgAigNUgtWb2x0YWdleD'
    'EwMBIoCg9UZW1wZXJhdHVyZXgxMDAYBiACKA1SD1RlbXBlcmF0dXJleDEwMBIqChBJc1Bvd2Vy'
    'TG9zdFBoYXJlGAcgAigNUhBJc1Bvd2VyTG9zdFBoYXJl');

@$core.Deprecated('Use controlStatusDataDescriptor instead')
const ControlStatusData$json = {
  '1': 'ControlStatusData',
  '2': [
    {'1': 'gatewayId', '3': 1, '4': 2, '5': 13, '10': 'gatewayId'},
    {
      '1': 'AmpeChannel1x100',
      '3': 2,
      '4': 2,
      '5': 13,
      '10': 'AmpeChannel1x100'
    },
    {
      '1': 'AmpeChannel2x100',
      '3': 3,
      '4': 2,
      '5': 13,
      '10': 'AmpeChannel2x100'
    },
    {
      '1': 'IsPowerLostPhare',
      '3': 4,
      '4': 2,
      '5': 13,
      '10': 'IsPowerLostPhare'
    },
    {'1': 'IsLostElectric', '3': 5, '4': 2, '5': 13, '10': 'IsLostElectric'},
    {'1': 'Temperaturex100', '3': 6, '4': 2, '5': 13, '10': 'Temperaturex100'},
    {'1': 'Voltagex100', '3': 7, '4': 2, '5': 13, '10': 'Voltagex100'},
    {'1': 'relayStatus', '3': 8, '4': 1, '5': 13, '10': 'relayStatus'},
  ],
};

/// Descriptor for `ControlStatusData`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List controlStatusDataDescriptor = $convert.base64Decode(
    'ChFDb250cm9sU3RhdHVzRGF0YRIcCglnYXRld2F5SWQYASACKA1SCWdhdGV3YXlJZBIqChBBbX'
    'BlQ2hhbm5lbDF4MTAwGAIgAigNUhBBbXBlQ2hhbm5lbDF4MTAwEioKEEFtcGVDaGFubmVsMngx'
    'MDAYAyACKA1SEEFtcGVDaGFubmVsMngxMDASKgoQSXNQb3dlckxvc3RQaGFyZRgEIAIoDVIQSX'
    'NQb3dlckxvc3RQaGFyZRImCg5Jc0xvc3RFbGVjdHJpYxgFIAIoDVIOSXNMb3N0RWxlY3RyaWMS'
    'KAoPVGVtcGVyYXR1cmV4MTAwGAYgAigNUg9UZW1wZXJhdHVyZXgxMDASIAoLVm9sdGFnZXgxMD'
    'AYByACKA1SC1ZvbHRhZ2V4MTAwEiAKC3JlbGF5U3RhdHVzGAggASgNUgtyZWxheVN0YXR1cw==');
