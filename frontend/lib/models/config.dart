import 'dart:convert';

class ScenarioConfig {
  final String id;
  final String name;
  bool enabled;
  String sensitivity;
  List<String> alertMethods;
  Map<String, dynamic>? quietHours;

  ScenarioConfig({
    required this.id,
    required this.name,
    this.enabled = true,
    this.sensitivity = "medium",
    this.alertMethods = const ["push"],
    this.quietHours,
  });

  factory ScenarioConfig.fromJson(Map<String, dynamic> json) {
    return ScenarioConfig(
      id: json['id'],
      name: json['name'],
      enabled: json['enabled'] ?? true,
      sensitivity: json['sensitivity'] ?? "medium",
      alertMethods: List<String>.from(json['alert_methods'] ?? ["push"]),
      quietHours: json['quiet_hours'],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'enabled': enabled,
        'sensitivity': sensitivity,
        'alert_methods': alertMethods,
        'quiet_hours': quietHours,
      };
}

class NotificationSettings {
  bool pushEnabled;
  bool smsEnabled;
  bool callEnabled;
  String? emergencyPhone;

  NotificationSettings({
    this.pushEnabled = true,
    this.smsEnabled = false,
    this.callEnabled = false,
    this.emergencyPhone,
  });

  factory NotificationSettings.fromJson(Map<String, dynamic> json) {
    return NotificationSettings(
      pushEnabled: json['push_enabled'] ?? true,
      smsEnabled: json['sms_enabled'] ?? false,
      callEnabled: json['call_enabled'] ?? false,
      emergencyPhone: json['emergency_phone'],
    );
  }

  Map<String, dynamic> toJson() => {
        'push_enabled': pushEnabled,
        'sms_enabled': smsEnabled,
        'call_enabled': callEnabled,
        'emergency_phone': emergencyPhone,
      };
}

class MonitorConfig {
  final String version;
  final List<ScenarioConfig> scenarios;
  final NotificationSettings notificationSettings;
  final bool enableMonitoring;
  final bool audioEnabled;
  final bool videoEnabled;
  final String videoQuality;

  MonitorConfig({
    this.version = "1.0",
    this.scenarios = const [],
    this.notificationSettings = const NotificationSettings(),
    this.enableMonitoring = true,
    this.audioEnabled = true,
    this.videoEnabled = true,
    this.videoQuality = "medium",
  });

  factory MonitorConfig.fromJson(Map<String, dynamic> json) {
    return MonitorConfig(
      version: json['version'] ?? "1.0",
      scenarios: (json['scenarios'] as List?)
              ?.map((e) => ScenarioConfig.fromJson(e))
              .toList() ??
          [],
      notificationSettings: json['notification_settings'] != null
          ? NotificationSettings.fromJson(json['notification_settings'])
          : const NotificationSettings(),
      enableMonitoring: json['enable_monitoring'] ?? true,
      audioEnabled: json['audio_enabled'] ?? true,
      videoEnabled: json['video_enabled'] ?? true,
      videoQuality: json['video_quality'] ?? "medium",
    );
  }

  Map<String, dynamic> toJson() => {
        'version': version,
        'scenarios': scenarios.map((e) => e.toJson()).toList(),
        'notification_settings': notificationSettings.toJson(),
        'enable_monitoring': enableMonitoring,
        'audio_enabled': audioEnabled,
        'video_enabled': videoEnabled,
        'video_quality': videoQuality,
      };

  bool isScenarioEnabled(String scenarioId) {
    return scenarios.firstWhere(
      (s) => s.id == scenarioId,
      orElse: () => ScenarioConfig(id: scenarioId, name: '', enabled: false),
    ).enabled;
  }
}