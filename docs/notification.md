# 通知服务设计文档

## 概述

本系统支持多种通知渠道：APP推送、短信、电话（预留），根据用户配置和场景紧急程度选择合适的通知方式。

## 通知架构

```
                    ┌─────────────────────┐
                    │    通知服务          │
                    │  NotificationService│
                    └──────────┬──────────┘
                               │
              ┌────────────────┼────────────────┐
              │                │                │
              ▼                ▼                ▼
    ┌─────────────┐  ┌─────────────┐  ┌─────────────┐
    │  Push服务    │  │  SMS服务    │  │  Call服务   │
    │ (APNs/FCM)  │  │  (预留)     │  │  (预留)     │
    └─────────────┘  └─────────────┘  └─────────────┘
```

## 通知流程

```
监控端检测异常
      │
      ▼
POST /events/report
      │
      ▼
┌────────────────────────────────────────┐
│           通知服务处理                   │
│  1. 获取用户配置                        │
│  2. 获取设备推送token                   │
│  3. 选择通知方式                        │
└────────────────────────────────────────┘
      │
      ▼
┌────────────────────────┐
│  并行发送通知           │
│  - APNs/FCM推送        │
│  - 短信发送            │
└────────────────────────┘
      │
      ▼
┌────────────────────────────────────────┐
│           记录日志                      │
│  - notification_logs表                 │
└────────────────────────────────────────┘
```

## 通知等级

| 等级 | 说明 | 默认通知方式 |
|------|------|-------------|
| normal | 普通事件 | 仅推送 |
| warning | 警告事件 | 推送 + 短信 |
| urgent | 紧急事件 | 推送 + 短信 + 电话 |

## 免打扰时段

用户可为每个场景配置免打扰时段：

```json
{
  "quiet_hours": {
    "enabled": true,
    "start": "22:00",
    "end": "07:00",
    "alert_methods": ["push"]
  }
}
```

免打扰时段内仅发送推送通知。

## 通知配置示例

```json
{
  "scenarios": [
    {
      "id": "crying_detection",
      "name": "哭声检测",
      "alert_methods": ["push", "sms"],
      "quiet_hours": {
        "enabled": true,
        "start": "22:00",
        "end": "07:00",
        "alert_methods": ["push"]
      }
    },
    {
      "id": "danger_pose",
      "name": "危险体位检测",
      "alert_methods": ["push", "sms", "call"],
      "urgent_level": true
    }
  ],
  "notification_settings": {
    "push_enabled": true,
    "sms_enabled": true,
    "call_enabled": false,
    "emergency_phone": "+8613888888888"
  }
}
```

## APP推送格式

### iOS (APNs)

```json
{
  "aps": {
    "alert": {
      "title": "⚠️ 宝宝哭了",
      "body": "检测到宝宝哭声，已持续30秒"
    },
    "sound": "default",
    "category": "BABY_ALERT"
  },
  "event_id": "uuid",
  "event_type": "crying_detection"
}
```

### Android (FCM)

```json
{
  "notification": {
    "title": "⚠️ 宝宝哭了",
    "body": "检测到宝宝哭声，已持续30秒",
    "icon": "alert_crying",
    "color": "#FF5722"
  },
  "data": {
    "event_id": "uuid",
    "event_type": "crying_detection"
  }
}
```

## 短信模板

| 场景 | 模板内容 |
|------|---------|
| 哭声检测 | [婴儿监护] 检测到宝宝哭声，请查看。 |
| 危险体位 | [婴儿监护] ⚠️ 检测到宝宝趴睡，请立即查看！ |
| 睡眠异常 | [婴儿监护] 检测到宝宝睡眠异常，请查看。 |

## 服务实现

### backend/app/services/notification/notification_service.py

```python
class NotificationService:
    async def send_notification(
        self,
        user_id: str,
        device_token: str,
        platform: str,
        phone: Optional[str],
        event: dict
    ) -> dict:
        result = {
            "push_sent": False,
            "sms_sent": False,
            "call_sent": False
        }

        # 发送APP推送
        result["push_sent"] = await self.push_service.send_push(...)

        # 发送短信（警告及以上级别）
        if event.get("alert_level") in ["warning", "urgent"] and phone:
            result["sms_sent"] = await self.sms_service.send_sms(...)

        return result
```

## 开发模式

未配置API密钥时，开发模式下仅记录日志：

```
[DEV] iOS推送到 xxx...: 宝宝哭了 - 检测到哭声
[DEV] 发送短信到 +86138****8888: [婴儿监护] 检测到宝宝哭声
```

## 后续扩展

1. **电话通知**: 对接Twilio/阿里云语音服务
2. **微信通知**: 公众号模板消息
3. **邮件通知**: SMTP服务
4. **通知聚合**: 短时间内合并重复通知