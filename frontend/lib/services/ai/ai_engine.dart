import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'performance_manager.dart';

enum DetectionType { crying, pose, sleep }

class DetectionResult {
  final DetectionType type;
  final bool detected;
  final double confidence;
  final Map<String, dynamic> data;
  final DateTime timestamp;

  DetectionResult({
    required this.type,
    required this.detected,
    required this.confidence,
    required this.data,
    required this.timestamp,
  });
}

abstract class BaseDetector {
  String get modelPath;
  DetectionType get detectionType;
  double get minConfidence;
  
  Interpreter? _interpreter;
  List<String>? _labels;
  
  Future<void> init() async {
    try {
      _interpreter = await Interpreter.fromAsset(modelPath);
      debugPrint('$detectionType model loaded successfully');
    } catch (e) {
      debugPrint('Failed to load $detectionType model: $e');
    }
  }
  
  Future<DetectionResult> detect(dynamic input);
  
  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}

class AIEngine {
  static final AIEngine _instance = AIEngine._internal();
  
  factory AIEngine() => _instance;
  
  AIEngine._internal();
  
  CryingDetector? _cryingDetector;
  PoseDetector? _poseDetector;
  SleepDetector? _sleepDetector;
  
  final _detectionController = StreamController<DetectionResult>.broadcast();
  Stream<DetectionResult> get detectionStream => _detectionController.stream;
  
  bool _isRunning = false;
  
  Future<void> init() async {
    _cryingDetector = CryingDetector();
    _poseDetector = PoseDetector();
    _sleepDetector = SleepDetector();
    
    await Future.wait([
      _cryingDetector!.init(),
      _poseDetector!.init(),
      _sleepDetector!.init(),
    ]);
  }
  
  void startAnalysis(
    Stream<List<int>> audioStream,
    Stream<Uint8List> videoStream,
  ) {
    if (_isRunning) return;
    _isRunning = true;
    
    audioStream.listen((audioData) {
      _processAudio(audioData);
    });
    
    videoStream.listen((frameData) {
      _processVideo(frameData);
    });
  }
  
  Future<void> _processAudio(List<int> audioData) async {
    if (_cryingDetector == null) return;
    
    final result = await _cryingDetector!.detect(audioData);
    if (result.detected) {
      _detectionController.add(result);
    }
  }
  
  Future<void> _processVideo(Uint8List frameData) async {
    if (_poseDetector == null || !_isRunning) return;
    
    final result = await _poseDetector!.detect(frameData);
    if (result.detected) {
      _detectionController.add(result);
    }
  }
  
  void stop() {
    _isRunning = false;
    _cryingDetector?.dispose();
    _poseDetector?.dispose();
    _sleepDetector?.dispose();
  }
  
  void dispose() {
    stop();
    _detectionController.close();
  }
}

class CryingDetector extends BaseDetector {
  @override
  final String modelPath = 'assets/models/crying/crying_model.tflite';
  
  @override
  final DetectionType detectionType = DetectionType.crying;
  
  @override
  final double minConfidence = 0.7;
  
  Interpreter? _interpreter;
  List<String>? _labels;
  
  @override
  Future<void> init() async {
    try {
      _interpreter = await Interpreter.fromAsset(modelPath);
      debugPrint('Crying detector initialized');
    } catch (e) {
      debugPrint('Crying model not found, using placeholder');
    }
  }
  
  @override
  Future<DetectionResult> detect(dynamic input) async {
    final startTime = DateTime.now().millisecondsSinceEpoch;
    
    bool detected = false;
    double confidence = 0.0;
    
    if (_interpreter != null) {
      try {
        final inputShape = _interpreter!.getInputTensor(0).shape;
        final outputShape = _interpreter!.getOutputTensor(0).shape;
        
        var inputBuffer = Float32List(inputShape[1]);
        for (int i = 0; i < inputBuffer.length && i < input.length; i++) {
          inputBuffer[i] = input[i] / 32768.0;
        }
        
        var outputBuffer = Float32List(outputShape[1]);
        _interpreter!.run(inputBuffer, outputBuffer);
        
        confidence = outputBuffer[1];
        detected = confidence > minConfidence;
      } catch (e) {
        debugPrint('Inference error: $e');
      }
    } else {
      confidence = 0.0;
      detected = false;
    }
    
    performanceManager.recordInferenceTime(
      DateTime.now().millisecondsSinceEpoch - startTime,
    );
    
    return DetectionResult(
      type: detectionType,
      detected: detected,
      confidence: confidence,
      data: {'confidence': confidence},
      timestamp: DateTime.now(),
    );
  }
  
  @override
  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}

class PoseDetector extends BaseDetector {
  @override
  final String modelPath = 'assets/models/pose/pose_model.tflite';
  
  @override
  final DetectionType detectionType = DetectionType.pose;
  
  @override
  final double minConfidence = 0.5;
  
  Interpreter? _interpreter;
  
  @override
  Future<void> init() async {
    try {
      _interpreter = await Interpreter.fromAsset(modelPath);
      debugPrint('Pose detector initialized');
    } catch (e) {
      debugPrint('Pose model not found, using placeholder');
    }
  }
  
  @override
  Future<DetectionResult> detect(Uint8List frameData) async {
    final startTime = DateTime.now().millisecondsSinceEpoch;
    
    bool detected = false;
    double confidence = 0.0;
    Map<String, dynamic> poseData = {};
    
    if (_interpreter != null && frameData.isNotEmpty) {
      try {
        final inputSize = performanceManager.getInputSize();
        final inputShape = [1, inputSize, inputSize, 3];
        
        var inputBuffer = Float32List(inputShape[0] * inputShape[1] * inputShape[2] * inputShape[3]);
        int idx = 0;
        for (int i = 0; i < frameData.length && idx < inputBuffer.length; i += 4) {
          if (i + 2 < frameData.length) {
            inputBuffer[idx++] = frameData[i + 2] / 255.0;
            inputBuffer[idx++] = frameData[i + 1] / 255.0;
            inputBuffer[idx++] = frameData[i] / 255.0;
          }
        }
        
        var outputBuffer = Float32List(100);
        _interpreter!.run(inputBuffer, outputBuffer);
        
        confidence = outputBuffer[1];
        detected = confidence > minConfidence;
        
        if (detected) {
          poseData = {
            'confidence': confidence,
            'poses': outputBuffer.sublist(0, 10).map((e) => e.toString()).toList(),
          };
        }
      } catch (e) {
        debugPrint('Pose inference error: $e');
      }
    }
    
    performanceManager.recordInferenceTime(
      DateTime.now().millisecondsSinceEpoch - startTime,
    );
    
    return DetectionResult(
      type: detectionType,
      detected: detected,
      confidence: confidence,
      data: poseData,
      timestamp: DateTime.now(),
    );
  }
  
  @override
  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}

class SleepDetector extends BaseDetector {
  @override
  final String modelPath = 'assets/models/sleep/sleep_model.tflite';
  
  @override
  final DetectionType detectionType = DetectionType.sleep;
  
  @override
  final double minConfidence = 0.6;
  
  Interpreter? _interpreter;
  
  @override
  Future<void> init() async {
    try {
      _interpreter = await Interpreter.fromAsset(modelPath);
      debugPrint('Sleep detector initialized');
    } catch (e) {
      debugPrint('Sleep model not found, using placeholder');
    }
  }
  
  @override
  Future<DetectionResult> detect(dynamic input) async {
    return DetectionResult(
      type: detectionType,
      detected: false,
      confidence: 0.0,
      data: {},
      timestamp: DateTime.now(),
    );
  }
  
  @override
  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}

final aiEngine = AIEngine();