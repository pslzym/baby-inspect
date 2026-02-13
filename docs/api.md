# API接口文档

## 基础信息

- **Base URL**: `http://localhost:8000/api/v1`
- **认证方式**: JWT (Bearer Token)
- **Content-Type**: `application/json`

## 认证模块

### 用户注册

```http
POST /auth/register
Content-Type: application/json

{
  "phone": "+8613888888888",
  "password": "password123",
  "nickname": "爸爸"
}
```

**响应 201:**
```json
{
  "access_token": "eyJ...",
  "refresh_token": "eyJ...",
  "expires_in": 86400,
  "user": {
    "id": "uuid",
    "phone": "+8613888888888",
    "nickname": "爸爸",
    "created_at": "2026-02-13T10:00:00Z"
  }
}
```

### 用户登录

```http
POST /auth/login
Content-Type: application/json

{
  "phone": "+8613888888888",
  "password": "password123"
}
```

## 设备管理

### 注册设备

```http
POST /devices/register
Authorization: Bearer <token>
Content-Type: application/json

{
  "device_type": "monitor",  // monitor | controller
  "device_name": "婴儿房监控",
  "platform": "ios",
  "device_token": "apns_device_token_here"
}
```

### 绑定监控设备

```http
POST /devices/bind
Authorization: Bearer <token>
Content-Type: application/json

{
  "monitor_device_id": "uuid_of_monitor_device"
}
```

### 获取设备列表

```http
GET /devices
Authorization: Bearer <token>
```

**响应 200:**
```json
{
  "monitors": [
    {
      "id": "uuid",
      "device_name": "婴儿房监控",
      "status": "online",
      "platform": "ios",
      "config_version": "5"
    }
  ],
  "controllers": [
    {
      "id": "uuid",
      "device_name": "我的手机",
      "platform": "ios"
    }
  ]
}
```

## 配置管理

### 获取监控配置

```http
GET /devices/:deviceId/config
Authorization: Bearer <token>
```

**响应 200:**
```json
{
  "device_id": "uuid",
  "config_version": 5,
  "config": {
    "version": "1.0",
    "scenarios": [
      {
        "id": "crying_detection",
        "name": "哭声检测",
        "enabled": true,
        "sensitivity": "medium",
        "alert_methods": ["push", "sms"],
        "quiet_hours": {
          "enabled": true,
          "start": "22:00",
          "end": "07:00"
        }
      }
    ],
    "notification_settings": {
      "push_enabled": true,
      "sms_enabled": false,
      "call_enabled": false
    }
  },
  "updated_at": "2026-02-13T10:00:00Z"
}
```

### 更新监控配置

```http
PUT /devices/:deviceId/config
Authorization: Bearer <token>
Content-Type: application/json

{
  "config_version": 5,
  "config": {
    // 完整配置
  }
}
```

### 检查配置更新

```http
GET /devices/:deviceId/config/diff?version=5
Authorization: Bearer <token>
```

## 事件管理

### 上报检测事件

```http
POST /events/report
Authorization: Bearer <token>
Content-Type: application/json

{
  "device_id": "uuid",
  "scenario_id": "crying_detection",
  "scenario_name": "哭声检测",
  "alert_level": "normal",
  "event_data": {
    "confidence": 0.95,
    "duration_seconds": 30
  }
}
```

**响应 201:**
```json
{
  "event_id": "uuid",
  "notified": true
}
```

### 获取事件列表

```http
GET /events?device_id=uuid&limit=20&offset=0
Authorization: Bearer <token>
```

**响应 200:**
```json
{
  "events": [
    {
      "id": "uuid",
      "scenario_name": "哭声检测",
      "alert_level": "normal",
      "created_at": "2026-02-13T10:00:00Z",
      "acknowledged": false
    }
  ],
  "total": 100,
  "has_more": true
}
```

### 确认事件

```http
POST /events/:eventId/acknowledge
Authorization: Bearer <token>
```

### 上传事件视频

```http
POST /events/:eventId/video
Authorization: Bearer <token>
Content-Type: multipart/form-data

file: [视频文件]
```

## 健康检查

```http
GET /health
```

**响应 200:**
```json
{
  "status": "healthy",
  "version": "1.0.0"
}
```