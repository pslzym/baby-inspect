# 数据库设计文档

## 数据库选型

- **PostgreSQL 15**: 成熟稳定，支持JSON类型，适合复杂查询

## 连接配置

```python
# backend/app/core/database.py
DATABASE_URL = "postgresql://baby_inspect:password@localhost:5432/baby_inspect"
```

## 表结构

### 1. users (用户表)

| 字段 | 类型 | 约束 | 说明 |
|------|------|------|------|
| id | VARCHAR(36) | PK | UUID |
| phone | VARCHAR(20) | UNIQUE, NOT NULL | 手机号 |
| password_hash | VARCHAR(255) | NOT NULL | 密码哈希 |
| nickname | VARCHAR(100) | | 昵称 |
| avatar_url | VARCHAR(500) | | 头像URL |
| emergency_phone | VARCHAR(20) | | 紧急电话 |
| created_at | DATETIME | DEFAULT | 创建时间 |
| updated_at | DATETIME | DEFAULT | 更新时间 |

### 2. devices (设备表)

| 字段 | 类型 | 约束 | 说明 |
|------|------|------|------|
| id | VARCHAR(36) | PK | UUID |
| user_id | VARCHAR(36) | FK(users) | 所属用户 |
| device_type | VARCHAR(20) | NOT NULL | monitor/controller |
| device_name | VARCHAR(100) | | 设备名称 |
| device_token | VARCHAR(500) | | 推送token |
| platform | VARCHAR(20) | | ios/android |
| status | VARCHAR(20) | DEFAULT 'offline' | 在线状态 |
| last_active_at | DATETIME | | 最后活跃时间 |
| config_version | VARCHAR(10) | DEFAULT '0' | 配置版本 |

### 3. device_bindings (设备绑定表)

| 字段 | 类型 | 约束 | 说明 |
|------|------|------|------|
| id | VARCHAR(36) | PK | UUID |
| monitor_device_id | VARCHAR(36) | FK(devices) | 监控设备 |
| controller_device_id | VARCHAR(36) | FK(devices) | 控制设备 |
| binding_type | VARCHAR(20) | DEFAULT 'family' | 绑定类型 |
| created_at | DATETIME | DEFAULT | 创建时间 |

### 4. monitor_configs (监控配置表)

| 字段 | 类型 | 约束 | 说明 |
|------|------|------|------|
| id | VARCHAR(36) | PK | UUID |
| device_id | VARCHAR(36) | FK(devices) | 设备ID |
| config_version | INTEGER | NOT NULL | 版本号 |
| config_data | TEXT | NOT NULL | JSON配置 |
| enable_monitoring | BOOLEAN | DEFAULT TRUE | 是否启用 |
| audio_enabled | BOOLEAN | DEFAULT TRUE | 音频开启 |
| video_enabled | BOOLEAN | DEFAULT TRUE | 视频开启 |
| created_at | DATETIME | DEFAULT | 创建时间 |
| updated_at | DATETIME | DEFAULT | 更新时间 |

### 5. alert_events (警报事件表)

| 字段 | 类型 | 约束 | 说明 |
|------|------|------|------|
| id | VARCHAR(36) | PK | UUID |
| device_id | VARCHAR(36) | FK(devices) | 设备ID |
| user_id | VARCHAR(36) | FK(users) | 用户ID |
| scenario_id | VARCHAR(50) | NOT NULL | 场景ID |
| scenario_name | VARCHAR(100) | | 场景名称 |
| alert_level | VARCHAR(20) | DEFAULT 'normal' | 警报级别 |
| event_data | TEXT | | 事件数据JSON |
| has_video | BOOLEAN | DEFAULT FALSE | 是否有视频 |
| video_url | VARCHAR(500) | | 视频URL |
| processed | BOOLEAN | DEFAULT FALSE | 是否处理 |
| acknowledged | BOOLEAN | DEFAULT FALSE | 是否确认 |
| acknowledged_at | DATETIME | | 确认时间 |
| created_at | DATETIME | DEFAULT | 创建时间 |

### 6. notification_logs (通知日志表)

| 字段 | 类型 | 约束 | 说明 |
|------|------|------|------|
| id | VARCHAR(36) | PK | UUID |
| event_id | VARCHAR(36) | FK(alert_events) | 事件ID |
| user_id | VARCHAR(36) | FK(users) | 用户ID |
| channel | VARCHAR(20) | NOT NULL | 通知渠道 |
| status | VARCHAR(20) | DEFAULT 'pending' | 发送状态 |
| error_message | TEXT | | 错误信息 |
| sent_at | DATETIME | | 发送时间 |
| delivered_at | DATETIME | | 送达时间 |
| created_at | DATETIME | DEFAULT | 创建时间 |

## ER图

```
┌─────────┐       ┌──────────────┐       ┌───────────┐
│  users  │───────│   devices    │       │  configs  │
│         │       │              │       │           │
└─────────┘       └──────────────┘       └───────────┘
      │                  │                     │
      │    ┌─────────────┴─────────────┐      │
      │    │                           │      │
      ▼    ▼                           ▼      ▼
┌──────────────┐             ┌──────────────────┐
│ device_      │             │   alert_events   │
│ bindings     │             │                  │
│              │             └──────────────────┘
└──────────────┘                    │
                                    ▼
                           ┌──────────────────┐
                           │ notification_    │
                           │ logs             │
                           └──────────────────┘
```

## 索引设计

```sql
-- 用户表索引
CREATE INDEX idx_users_phone ON users(phone);

-- 设备表索引
CREATE INDEX idx_devices_user ON devices(user_id);
CREATE INDEX idx_devices_type ON devices(device_type);

-- 事件表索引
CREATE INDEX idx_events_device ON alert_events(device_id);
CREATE INDEX idx_events_user ON alert_events(user_id);
CREATE INDEX idx_events_created ON alert_events(created_at DESC);
```

## 配置数据示例

```json
{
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
}
```