# 开发者指南

## 环境要求

| 工具 | 版本要求 |
|------|---------|
| Python | 3.10+ |
| Node.js | 18+ (可选) |
| Flutter | 3.0+ |
| Docker | 20.x+ |
| PostgreSQL | 15+ |

## 后端开发

### 1. 创建虚拟环境

```bash
cd backend
python -m venv venv
source venv/bin/activate  # Linux/Mac
# 或 venv\Scripts\activate  # Windows
```

### 2. 安装依赖

```bash
pip install -r requirements.txt
```

### 3. 配置环境变量

```bash
cp .env.example .env
# 编辑 .env 文件
```

### 4. 启动开发服务器

```bash
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

### 5. 运行测试

```bash
pytest tests/ -v
```

### 6. 代码检查

```bash
flake8 app/ --max-line-length=100
black app/ --check
mypy app/
```

## 前端开发

### 1. 安装Flutter SDK

参考: https://flutter.dev/docs/get-started/install

### 2. 获取依赖

```bash
cd frontend
flutter pub get
```

### 3. 运行应用

```bash
flutter run -d ios      # iOS模拟器
flutter run -d android  # Android模拟器
flutter run -d macos    # macOS桌面
```

### 4. 构建发布

```bash
# iOS
flutter build ipa

# Android
flutter build apk --split-per-abi

# Web
flutter build web
```

### 5. 代码分析

```bash
flutter analyze
dart fix --apply
```

## 数据库开发

### 1. 启动PostgreSQL (Docker)

```bash
docker run --name postgres -e POSTGRES_PASSWORD=password \
  -p 5432:5432 -d postgres:15
```

### 2. 连接数据库

```bash
psql -h localhost -U postgres -d baby_inspect
```

### 3. 创建数据库表

```bash
docker-compose exec api python -c "from app.core.database import init_db; import asyncio; asyncio.run(init_db())"
```

### 4. 数据库迁移

使用Alembic（可选）：

```bash
pip install alembic
alembic init alembic
```

## 集成测试

### 测试通知服务

```python
async def test_notification():
    service = NotificationService()
    result = await service.send_notification(
        user_id="user_id",
        device_token="test_token",
        platform="ios",
        phone="+8613888888888",
        event={
            "event_id": "test_event",
            "scenario_id": "crying_detection",
            "alert_level": "warning",
            "title": "测试标题",
            "body": "测试内容"
        }
    )
    print(result)
```

## 调试技巧

### API调试

```bash
# 使用httpie
http POST localhost:8000/api/v1/auth/login phone=+8613888888888 password=123456

# 使用curl
curl -X POST http://localhost:8000/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{"phone":"+8613888888888","password":"123456"}'
```

### 查看日志

```bash
# 后端日志
uvicorn app.main:app --reload --log-config logging.conf

# Docker日志
docker-compose logs -f api
```

### Flutter调试

```dart
// 开启调试模式
debugPrint = (String message, {int wrapWidth = 9999}) {
  print(message);
};

// 网络调试
import 'package:flutter/foundation.dart';
kDebugMode ? print('Debug: $data') : null;
```

## 代码规范

### 后端规范

- 使用async/await
- 遵循PEP 8
- 类型注解
- 文档字符串

### 前端规范

- 遵循Flutter风格指南
- 使用const构造函数
- 适当拆分widget
- 国际化字符串

## 常见问题

### Q: 后端连接数据库失败

A: 检查Docker是否运行，数据库URL是否正确

### Q: Flutter依赖安装失败

A: 运行 `flutter clean && flutter pub get`

### Q: APNs推送失败

A: 检查设备token、证书配置

### Q: 端口被占用

A: 修改docker-compose.yml中的端口映射

## 资源链接

- [FastAPI文档](https://fastapi.tiangolo.com)
- [Flutter文档](https://flutter.dev/docs)
- [TensorFlow Lite](https://www.tensorflow.org/lite)
- [PostgreSQL文档](https://www.postgresql.org/docs/)