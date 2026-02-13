# 部署架构文档

## 架构概览

```
                           ┌─────────────────┐
                           │   用户设备      │
                           │ (手机/平板)     │
                           └────────┬────────┘
                                    │
                           ┌────────▼────────┐
                           │     Nginx       │
                           │   (负载均衡)     │
                           └────────┬────────┘
                                    │
         ┌──────────────────────────┼──────────────────────────┐
         │                          │                          │
┌────────▼────────┐       ┌────────▼────────┐       ┌────────▼────────┐
│   API Server    │       │   MinIO         │       │  PostgreSQL     │
│   (FastAPI)     │       │   (文件存储)    │       │   (数据库)      │
│   - 认证        │       │   - 事件视频    │       │   - 用户        │
│   - 配置        │       │   - 快照        │       │   - 设备        │
│   - 事件        │       │                 │       │   - 事件        │
└─────────────────┘       └─────────────────┘       └─────────────────┘
```

## 组件说明

| 组件 | 技术 | 说明 |
|------|------|------|
| API Server | FastAPI + Python | RESTful API服务 |
| Nginx | Nginx | 反向代理、负载均衡 |
| PostgreSQL | PostgreSQL 15 | 主数据库 |
| MinIO | MinIO | S3兼容对象存储 |

## 网络拓扑

| 组件 | 端口 | 协议 |
|------|------|------|
| API Server | 8000 | TCP |
| Nginx | 80/443 | TCP |
| PostgreSQL | 5432 | TCP |
| MinIO API | 9000 | TCP |
| MinIO Console | 9001 | TCP |

## Docker部署

### 前置条件

- Docker Engine 20.x+
- Docker Compose 2.x+

### 部署步骤

```bash
# 1. 克隆项目
git clone <repository>
cd baby-inspect

# 2. 配置环境变量
cp backend/.env.example backend/.env
# 编辑 backend/.env 填入配置

# 3. 启动服务
docker-compose up -d

# 4. 查看服务状态
docker-compose ps

# 5. 查看日志
docker-compose logs -f api
```

### 服务端口

| 服务 | 端口 | 说明 |
|------|------|------|
| API | 8000 | 应用API |
| Nginx | 80 | HTTP代理 |
| MinIO API | 9000 | 对象存储API |
| MinIO Console | 9001 | 对象存储管理界面 |

### 访问地址

- API: http://localhost:8000
- API文档: http://localhost:8000/docs
- MinIO Console: http://localhost:9001 (admin/password)

## 数据库设计

### 表结构

```
users ──┬── user_devices ──┬── monitor_configs
       │                   │
       └── alert_events ───┴── notification_logs
```

### 主要表

| 表名 | 说明 |
|------|------|
| users | 用户信息 |
| devices | 设备信息 |
| device_bindings | 设备绑定关系 |
| monitor_configs | 监控配置 |
| alert_events | 警报事件 |
| notification_logs | 通知日志 |

## 存储规划

| 类型 | 存储位置 | 容量建议 |
|------|---------|---------|
| 数据库 | PostgreSQL | 10GB+ |
| 文件存储 | MinIO | 100GB+ |

## 监控与日志

### 日志位置

```bash
# API日志
docker-compose logs api

# PostgreSQL日志
docker-compose logs db

# MinIO日志
docker-compose logs minio
```

### 健康检查

```bash
# API健康检查
curl http://localhost:8000/health

# 数据库连接检查
docker-compose exec api python -c "from app.core.database import engine; print('OK')"
```

## 扩容策略

### 水平扩展

```yaml
# docker-compose.override.yml
services:
  api:
    deploy:
      replicas: 3
```

### 负载均衡

Nginx配置：
```nginx
upstream api {
    server api:8000;
    server api:8000;  # 多个实例
}
```

## 安全配置

### HTTPS配置

```nginx
server {
    listen 443 ssl;
    ssl_certificate /etc/nginx/ssl/cert.pem;
    ssl_certificate_key /etc/nginx/ssl/key.pem;
}
```

### 防火墙

```bash
# 开放必要端口
ufw allow 80/tcp
ufw allow 443/tcp
ufw allow 22/tcp
```

## 备份恢复

### 数据库备份

```bash
# 备份
docker-compose exec db pg_dump -U baby_inspect baby_inspect > backup.sql

# 恢复
docker-compose exec -T db psql -U baby_inspect baby_inspect < backup.sql
```

### MinIO数据备份

```bash
# 使用mc镜像备份
docker-compose run --rm mc mirror minio/bucket /backup
```