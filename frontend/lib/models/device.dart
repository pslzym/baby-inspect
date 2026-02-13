import 'dart:convert';

class Device {
  final String id;
  final String userId;
  final String deviceType;
  final String? deviceName;
  final String? platform;
  final String status;
  final DateTime? lastActiveAt;
  final String? configVersion;

  Device({
    required this.id,
    required this.userId,
    required this.deviceType,
    this.deviceName,
    this.platform,
    required this.status,
    this.lastActiveAt,
    this.configVersion,
  });

  factory Device.fromJson(Map<String, dynamic> json) {
    return Device(
      id: json['id'],
      userId: json['user_id'],
      deviceType: json['device_type'],
      deviceName: json['device_name'],
      platform: json['platform'],
      status: json['status'],
      lastActiveAt: json['last_active_at'] != null
          ? DateTime.parse(json['last_active_at'])
          : null,
      configVersion: json['config_version'],
    );
  }
}

class DeviceList {
  final List<Device> monitors;
  final List<Device> controllers;

  DeviceList({required this.monitors, required this.controllers});

  factory DeviceList.fromJson(Map<String, dynamic> json) {
    return DeviceList(
      monitors: (json['monitors'] as List)
          .map((e) => Device.fromJson(e))
          .toList(),
      controllers: (json['controllers'] as List)
          .map((e) => Device.fromJson(e))
          .toList(),
    );
  }
}