import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../api/api_client.dart';
import '../models/config.dart';
import '../models/device.dart';
import '../models/event.dart';
import 'auth_provider.dart';

class ConfigProvider with ChangeNotifier {
  final ApiClient _api = apiClient;
  
  AuthProvider? _auth;
  
  MonitorConfig _config = MonitorConfig();
  int _configVersion = 0;
  String? _monitorDeviceId;
  
  Timer? _pollTimer;
  static const Duration _pollInterval = Duration(seconds: 30);
  
  List<Device> _devices = [];
  List<AlertEvent> _events = [];
  
  bool _isLoading = false;
  bool _isMonitoring = false;

  MonitorConfig get config => _config;
  int get configVersion => _configVersion;
  List<Device> get devices => _devices;
  List<AlertEvent> get events => _events;
  bool get isMonitoring => _isMonitoring;
  bool get isLoading => _isLoading;

  void updateAuth(AuthProvider auth) {
    _auth = auth;
  }

  Future<void> loadDevices() async {
    if (_auth?.isAuthenticated != true) return;

    final response = await _api.get('/devices');
    if (response.statusCode == 200) {
      final data = DeviceList.fromJson(jsonDecode(response.body));
      _devices = [...data.monitors, ...data.controllers];
      _monitorDeviceId = data.monitors.isNotEmpty ? data.monitors.first.id : null;
      notifyListeners();
    }
  }

  Future<MonitorConfig> fetchConfig(String deviceId) async {
    final response = await _api.get('/devices/$deviceId/config');
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      _config = MonitorConfig.fromJson(data['config']);
      _configVersion = data['config_version'];
      notifyListeners();
      return _config;
    }
    return _config;
  }

  Future<bool> updateConfig(String deviceId, MonitorConfig newConfig) async {
    _isLoading = true;
    notifyListeners();

    final response = await _api.put('/devices/$deviceId/config', {
      'config_version': _configVersion,
      'config': newConfig.toJson(),
    });

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      _configVersion = data['config_version'];
      await fetchConfig(deviceId);
      _isLoading = false;
      return true;
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  void startPolling(String deviceId) {
    _pollTimer?.cancel();
    _isMonitoring = true;
    
    _pollConfig(deviceId);
    
    _pollTimer = Timer.periodic(_pollInterval, (_) => _pollConfig(deviceId));
    notifyListeners();
  }

  void stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
    _isMonitoring = false;
    notifyListeners();
  }

  Future<void> _pollConfig(String deviceId) async {
    try {
      final response = await _api.get('/devices/$deviceId/config/diff?version=$_configVersion');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['has_update'] == true) {
          await fetchConfig(deviceId);
        }
      }
    } catch (e) {
      debugPrint('Config polling error: $e');
    }
  }

  Future<List<AlertEvent>> fetchEvents({String? deviceId, int limit = 20, int offset = 0}) async {
    final query = deviceId != null ? '?device_id=$deviceId&limit=$limit&offset=$offset' : '?limit=$limit&offset=$offset';
    final response = await _api.get('/events$query');
    
    if (response.statusCode == 200) {
      final data = EventListResponse.fromJson(jsonDecode(response.body));
      _events = data.events;
      notifyListeners();
      return data.events;
    }
    return [];
  }

  Future<bool> acknowledgeEvent(String eventId) async {
    final response = await _api.post('/events/$eventId/acknowledge', {});
    if (response.statusCode == 200) {
      final event = _events.firstWhere((e) => e.id == eventId);
      final index = _events.indexOf(event);
      _events[index] = AlertEvent(
        id: event.id,
        deviceId: event.deviceId,
        scenarioId: event.scenarioId,
        scenarioName: event.scenarioName,
        alertLevel: event.alertLevel,
        eventData: event.eventData,
        hasVideo: event.hasVideo,
        videoUrl: event.videoUrl,
        acknowledged: true,
        acknowledgedAt: DateTime.now(),
        createdAt: event.createdAt,
      );
      notifyListeners();
      return true;
    }
    return false;
  }

  bool isScenarioEnabled(String scenarioId) {
    return _config.isScenarioEnabled(scenarioId);
  }

  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }
}