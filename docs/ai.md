# AI模块设计文档

## 概述

本系统使用TensorFlow Lite在移动端进行本地AI推理，实现婴儿监护的智能分析功能。

## AI检测场景

| 场景 | 模型类型 | 功能说明 |
|------|---------|---------|
| 哭声检测 | 音频分类 | 检测婴儿哭声并报警 |
| 危险姿态检测 | 图像分类/检测 | 识别翻身、趴睡等危险体位 |
| 睡眠监测 | 图像分类 | 监测睡眠状态异常 |

## 模型配置

### 后端配置 (backend/app/core/config.py)

```python
AI_CONFIGS = {
    "crying_detection": {
        "model_path": "assets/models/crying/crying_model.tflite",
        "sample_rate": 16000,
        "frame_length": 640,
        "frame_step": 320,
        "min_confidence": 0.7,
        "enabled": True,
    },
    "pose_detection": {
        "model_path": "assets/models/pose/pose_model.tflite",
        "input_size": 192,
        "max_detections": 10,
        "min_confidence": 0.5,
        "frame_rate": 15,
        "enabled": True,
    },
    "sleep_detection": {
        "model_path": "assets/models/sleep/sleep_model.tflite",
        "input_size": 224,
        "frame_rate": 5,
        "enabled": False,
    }
}
```

## 模型文件位置

```
frontend/assets/models/
├── crying/
│   ├── crying_model.tflite    # 哭声检测模型
│   └── labels.txt             # 分类标签
├── pose/
│   ├── pose_model.tflite      # 姿态检测模型
│   └── labels.txt
└── sleep/
    ├── sleep_model.tflite     # 睡眠监测模型
    └── labels.txt
```

## 性能管理

### 帧率控制

| 场景 | 默认帧率 | 可调范围 |
|------|---------|---------|
| 哭声检测 | 实时 | 固定 |
| 姿态检测 | 15fps | 5-30fps |
| 睡眠监测 | 5fps | 1-10fps |

### 模型质量选择

| 质量等级 | 输入尺寸 | 适用场景 |
|---------|---------|---------|
| 低功耗 | 128x128 | 低端机、省电模式 |
| 均衡 | 192x192 | 中端机、日常使用 |
| 高精度 | 256x256 | 高端机、精度优先 |

### 电量自适应

```dart
void updateBatteryLevel(int level) {
  if (level < 20) {
    enablePowerSavingMode();
  }
}

void enablePowerSavingMode() {
  settings.frameRate = 10;
  settings.modelQuality = 'low';
}
```

## 模型要求

### 哭声检测模型

- **输入**: 音频特征向量 (1D)
- **输出**: 二分类 (哭/不哭)
- **大小**: < 5MB
- **推理时间**: < 100ms

### 姿态检测模型

- **输入**: RGB图像
- **输出**: 分类结果或检测框
- **大小**: < 20MB
- **推理时间**: < 200ms

### 睡眠监测模型

- **输入**: RGB图像
- **输出**: 睡眠状态分类
- **大小**: < 10MB
- **推理时间**: < 300ms

## 集成方式

### Flutter端集成

```dart
import 'package:tflite_flutter/tflite_flutter.dart';

class AIEngine {
  Future<void> init() async {
    _interpreter = await Interpreter.fromAsset(modelPath);
  }

  Future<DetectionResult> detect(dynamic input) async {
    var output = List.filled(100, 0.0);
    _interpreter!.run(input, output);
    return parseResult(output);
  }
}
```

### 事件上报

```dart
Future<void> reportEvent(DetectionResult result) async {
  await apiClient.post('/events/report', {
    'device_id': deviceId,
    'scenario_id': result.type.toString(),
    'scenario_name': getScenarioName(result.type),
    'alert_level': result.confidence > 0.8 ? 'urgent' : 'normal',
    'event_data': result.data,
  });
}
```

## 模型优化建议

1. **量化**: 使用INT8量化减少75%体积
2. **剪枝**: 移除不重要的权重
3. **蒸馏**: 用大模型指导小模型
4. **硬件加速**: 使用GPU委托

## 测试建议

| 场景 | 测试数据量 | 预期准确率 |
|------|-----------|-----------|
| 哭声检测 | 1000+样本 | > 90% |
| 姿态检测 | 5000+样本 | > 85% |
| 睡眠监测 | 3000+样本 | > 80% |