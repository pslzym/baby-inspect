from pydantic_settings import BaseSettings
from functools import lru_cache
from typing import Dict, Any


class Settings(BaseSettings):
    app_name: str = "BabyInspect API"
    app_version: str = "1.0.0"
    debug: bool = True

    server_host: str = "0.0.0.0"
    server_port: int = 8000

    database_url: str

    secret_key: str
    algorithm: str = "HS256"
    access_token_expire_minutes: int = 1440

    minio_endpoint: str
    minio_access_key: str
    minio_secret_key: str
    minio_bucket: str
    minio_secure: bool = False

    apns_key_id: str = ""
    apns_team_id: str = ""
    apns_bundle_id: str = ""
    apns_key_path: str = ""

    fcm_credential_path: str = ""

    sms_api_key: str = ""

    class Config:
        env_file = ".env"
        case_sensitive = True


@lru_cache()
def get_settings():
    return Settings()


AI_CONFIGS: Dict[str, Dict[str, Any]] = {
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
    },
}
