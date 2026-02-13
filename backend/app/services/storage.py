import aiofiles
import os
from datetime import datetime
from minio import Minio
from minio.error import S3Error
from app.core.config import get_settings
import uuid


settings = get_settings()


class StorageService:
    def __init__(self):
        self.client = Minio(
            settings.minio_endpoint,
            access_key=settings.minio_access_key,
            secret_key=settings.minio_secret_key,
            secure=settings.minio_secure,
        )
        self.bucket = settings.minio_bucket

    async def ensure_bucket(self):
        try:
            if not self.client.bucket_exists(self.bucket):
                self.client.make_bucket(self.bucket)
        except S3Error as e:
            print(f"Error ensuring bucket: {e}")

    async def upload_video(self, file_path: str, device_id: str, event_id: str) -> str:
        await self.ensure_bucket()

        file_ext = os.path.splitext(file_path)[1] or ".mp4"
        object_name = f"events/{device_id}/{event_id}/{uuid.uuid4()}{file_ext}"

        self.client.fput_object(
            self.bucket,
            object_name,
            file_path,
        )

        return f"https://{settings.minio_endpoint}/{self.bucket}/{object_name}"

    async def upload_snapshot(
        self, file_path: str, device_id: str, event_id: str
    ) -> str:
        await self.ensure_bucket()

        object_name = f"snapshots/{device_id}/{event_id}/{uuid.uuid4()}.jpg"

        self.client.fput_object(
            self.bucket,
            object_name,
            file_path,
        )

        return f"https://{settings.minio_endpoint}/{self.bucket}/{object_name}"
