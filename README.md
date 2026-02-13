# BabyInspect - 婴儿监护系统

一个父母监控宝宝的软件，支持监控端和控制端，通过云端中转通信。

## 系统架构

```
┌─────────────────────────────────────────────────────────────────┐
│                         云端服务层                               │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────────────────┐  │
│  │  API服务    │  │ 通知服务    │  │ MinIO                   │  │
│  │  (FastAPI)  │  │ 推送+短信   │  │ (事件视频存储)          │  │
│  └─────────────┘  └─────────────┘  └─────────────────────────┘  │
│         │                                     │                  │
│  ┌──────┴─────────────────────────────────────┴──────┐         │
│  │              PostgreSQL 数据库                    │         │
│  └────────────────────────────────────────────────────┘         │
└─────────────────────────────────────────────────────────────────┘
                            │
         ┌──────────────────┴──────────────────┐
         │                  │                  │
         ▼                  ▼                  ▼
   控制端              云端API             监控端
   (Flutter)          (HTTPS)             (Flutter)
         │                │                  │
         │ PUT config     │                  │ 轮询获取配置
         ├───────────────►│                  │
         │                │                  ├► GET config
         │                │                  │
         │  推送通知       │  事件上报        │
         │◄───────────────┼──────────────────┤
         │  APNs/FCM      │ POST /events     │
         │  短信          │                  │
```

## 技术栈

| 层级 | 技术选型 |
|------|---------|
| 后端框架 | FastAPI (Python) |
| 数据库 | PostgreSQL |
| ORM | SQLAlchemy |
| 前端框架 | Flutter |
| 状态管理 | Provider |
| AI推理 | TensorFlow Lite |
| 文件存储 | MinIO |
| 推送 | APNs (iOS) / FCM (Android) |

## 核心功能

- **用户认证**：手机号+密码登录
- **设备管理**：注册、绑定监控设备
- **场景配置**：自定义监控场景和通知策略
- **事件上报**：检测到异常时上报云端
- **多通道通知**：APP推送、短信、电话（预留）
- **AI分析**：哭声检测、危险姿态检测、睡眠监测

## 快速开始

### 后端开发

```bash
cd backend
pip install -r requirements.txt
cp .env.example .env
# 编辑 .env 填入配置
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

### Docker部署

```bash
docker-compose up -d
```

### Flutter运行

```bash
cd frontend
flutter pub get
flutter run
```

## 项目结构

```
baby-inspect/
├── backend/                    # FastAPI后端
├── frontend/                   # Flutter应用
├── ai_models/                  # AI模型文档
├── docs/                       # 文档
├── nginx.conf
└── docker-compose.yml
```

## API文档

见 [docs/api.md](docs/api.md)

## 部署架构

见 [docs/deployment.md](docs/deployment.md)

## 注意事项

1. AI模型文件需放入 `frontend/assets/models/` 目录
2. 推送证书需配置后才能使用
3. 短信服务需对接云平台后使用