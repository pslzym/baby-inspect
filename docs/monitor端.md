# 监控端功能说明

## 概述

监控端运行在婴儿房设备上，负责：
- 采集音视频数据
- 本地AI分析
- 上报检测事件
- 同步云端配置

## 功能模块

### 1. 设备初始化

首次启动时需要：
1. 注册设备（选择设备类型为monitor）
2. 获取设备ID
3. 在控制端绑定此设备

### 2. 配置同步

```
启动时 → 获取最新配置
          ↓
每30秒 → 检查配置更新
          ↓
有更新 → 拉取新配置
```

### 3. AI分析

#### 哭声检测
- 采集音频数据
- 提取MFCC特征
- 调用TensorFlow Lite模型推理
- 检测到哭声时上报事件

#### 危险姿态检测
- 采集摄像头画面
- 调用姿态检测模型
- 检测到危险体位时上报事件

#### 睡眠监测（可选）
- 低帧率采集
- 监测睡眠状态异常

### 4. 事件上报

```dart
Future<void> reportEvent(DetectionResult result) async {
  await apiClient.post('/events/report', {
    'device_id': deviceId,
    'scenario_id': result.type.toString(),
    'scenario_name': getScenarioName(result.type),
    'alert_level': _calculateAlertLevel(result),
    'event_data': result.data,
  });
}
```

## 界面说明

### 主界面

```
┌─────────────────────────┐
│      婴儿监护            │
│                         │
│    ┌───────────┐        │
│    │   📷      │        │
│    │   预览    │        │
│    └───────────┘        │
│                         │
│  状态: 监控运行中        │
│                         │
│  哭声检测: ✓ 开启        │
│  姿态检测: ✓ 开启        │
│  睡眠监测: ○ 关闭        │
│                         │
│  ┌───────────────────┐  │
│  │ 性能统计          │  │
│  │ 帧率: 15fps       │  │
│  │ 模型: 均衡        │  │
│  └───────────────────┘  │
│                         │
│      [设置]             │
└─────────────────────────┘
```

### 设置界面

可配置：
- 检测帧率（5-30fps）
- 模型质量（低功耗/均衡/高精度）
- 省电模式开关

## 性能优化

### 动态帧率

```dart
void adjustFrameRateBasedOnBattery(int batteryLevel) {
  if (batteryLevel < 20) {
    performanceManager.enablePowerSavingMode();
  }
}
```

### 模型切换

```dart
int getInputSize() {
  switch (settings.modelQuality) {
    case 'high': return 256;
    case 'balanced': return 192;
    case 'low': return 128;
    default: return 192;
  }
}
```

## 权限要求

| 权限 | iOS | Android |
|------|-----|---------|
| 摄像头 | NSCameraUsageDescription | android.permission.CAMERA |
| 麦克风 | NSMicrophoneUsageDescription | android.permission.RECORD_AUDIO |
| 网络 | 无需配置 | android.permission.INTERNET |

## 后台运行

iOS需要配置后台模式：

```xml
UIBackgroundModes:
- audio
- processing
```

Android需要使用WorkManager处理后台任务。

## 常见问题

### Q: AI检测不准确

A: 1. 检查模型文件是否正确
   2. 调整检测灵敏度
   3. 确保环境光线充足

### Q: 耗电过快

A: 1. 开启省电模式
   2. 降低检测帧率
   3. 使用低功耗模型

### Q: 配置不更新

A: 1. 检查网络连接
   2. 确保控制端已更新配置
   3. 重启应用