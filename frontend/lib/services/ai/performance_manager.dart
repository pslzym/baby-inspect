import 'dart:io';
import 'dart:typed_data';
import 'package:tflite_flutter/tflite_flutter.dart';

class PerformanceSettings {
  int frameRate;
  String modelQuality;
  bool powerSavingMode;
  
  PerformanceSettings({
    this.frameRate = 15,
    this.modelQuality = 'balanced',
    this.powerSavingMode = false,
  });

  Map<String, dynamic> toJson() => {
    'frame_rate': frameRate,
    'model_quality': modelQuality,
    'power_saving_mode': powerSavingMode,
  };

  factory PerformanceSettings.fromJson(Map<String, dynamic> json) {
    return PerformanceSettings(
      frameRate: json['frame_rate'] ?? 15,
      modelQuality: json['model_quality'] ?? 'balanced',
      powerSavingMode: json['power_saving_mode'] ?? false,
    );
  }
}

class PerformanceManager {
  static final PerformanceManager _instance = PerformanceManager._internal();
  
  factory PerformanceManager() => _instance;
  
  PerformanceManager._internal();
  
  PerformanceSettings settings = PerformanceSettings();
  
  int _batteryLevel = 100;
  int _frameCount = 0;
  int _lastFrameTime = 0;
  double _avgInferenceTime = 0;
  
  void updateBatteryLevel(int level) {
    _batteryLevel = level;
    if (level < 20 && !settings.powerSavingMode) {
      enablePowerSavingMode();
    }
  }
  
  void enablePowerSavingMode() {
    settings.frameRate = 10;
    settings.modelQuality = 'low';
    settings.powerSavingMode = true;
  }
  
  void recordInferenceTime(int durationMs) {
    _frameCount++;
    if (_avgInferenceTime == 0) {
      _avgInferenceTime = durationMs.toDouble();
    } else {
      _avgInferenceTime = (_avgInferenceTime * 0.7) + (durationMs * 0.3);
    }
    
    if (_avgInferenceTime > 200) {
      adjustFrameRateDown();
    }
  }
  
  void adjustFrameRateDown() {
    if (settings.frameRate > 5) {
      settings.frameRate = (settings.frameRate - 2).clamp(5, 30);
    }
  }
  
  int getTargetFrameInterval() {
    return 1000 ~/ settings.frameRate;
  }
  
  int getInputSize() {
    switch (settings.modelQuality) {
      case 'high':
        return 256;
      case 'balanced':
        return 192;
      case 'low':
        return 128;
      default:
        return 192;
    }
  }
  
  Map<String, dynamic> getPerformanceStats() {
    return {
      'frame_rate': settings.frameRate,
      'model_quality': settings.modelQuality,
      'power_saving': settings.powerSavingMode,
      'avg_inference_ms': _avgInferenceTime.toStringAsFixed(1),
      'battery': _batteryLevel,
    };
  }
}

final performanceManager = PerformanceManager();