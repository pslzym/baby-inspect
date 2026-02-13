import 'dart:convert';

class AlertEvent {
  final String id;
  final String deviceId;
  final String scenarioId;
  final String scenarioName;
  final String alertLevel;
  final Map<String, dynamic>? eventData;
  final bool hasVideo;
  final String? videoUrl;
  final bool acknowledged;
  final DateTime? acknowledgedAt;
  final DateTime createdAt;

  AlertEvent({
    required this.id,
    required this.deviceId,
    required this.scenarioId,
    required this.scenarioName,
    required this.alertLevel,
    this.eventData,
    required this.hasVideo,
    this.videoUrl,
    required this.acknowledged,
    this.acknowledgedAt,
    required this.createdAt,
  });

  factory AlertEvent.fromJson(Map<String, dynamic> json) {
    return AlertEvent(
      id: json['id'],
      deviceId: json['device_id'],
      scenarioId: json['scenario_id'],
      scenarioName: json['scenario_name'],
      alertLevel: json['alert_level'],
      eventData: json['event_data'] != null
          ? jsonDecode(json['event_data'])
          : null,
      hasVideo: json['has_video'] ?? false,
      videoUrl: json['video_url'],
      acknowledged: json['acknowledged'] ?? false,
      acknowledgedAt: json['acknowledged_at'] != null
          ? DateTime.parse(json['acknowledged_at'])
          : null,
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}

class EventListResponse {
  final List<AlertEvent> events;
  final int total;
  final bool hasMore;

  EventListResponse({
    required this.events,
    required this.total,
    required this.hasMore,
  });

  factory EventListResponse.fromJson(Map<String, dynamic> json) {
    return EventListResponse(
      events: (json['events'] as List)
          .map((e) => AlertEvent.fromJson(e))
          .toList(),
      total: json['total'],
      hasMore: json['has_more'],
    );
  }
}