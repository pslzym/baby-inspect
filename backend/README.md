# Baby Inspect - 婴儿监护系统后端

## 技术栈
- FastAPI - 高性能异步Web框架
- PostgreSQL - 关系型数据库
- SQLAlchemy - ORM
- JWT - 认证
- MinIO - 文件存储

## 快速启动

### 开发模式
```bash
pip install -r requirements.txt
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

### Docker部署
```bash
docker-compose up -d
```

## 环境变量
复制 `.env.example` 为 `.env` 并填写配置：