from typing import Optional
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from sqlalchemy import select
from datetime import datetime
import json
import uuid

from app.core.database import get_db
from app.models.device import Device
from app.models.event import MonitorConfig
from app.schemas.config import (
    GetConfigResponse,
    UpdateConfigRequest,
    UpdateConfigResponse,
    ConfigDiffRequest,
    ConfigDiffResponse,
)

router = APIRouter(prefix="/devices/{device_id}/config", tags=["configs"])


def get_quiet_hours(config: dict, scenario_id: str) -> Optional[dict]:
    for scenario in config.get("scenarios", []):
        if scenario.get("id") == scenario_id:
            return scenario.get("quiet_hours")
    return None


def is_in_quiet_hours(quiet_hours: Optional[dict]) -> bool:
    if not quiet_hours or not quiet_hours.get("enabled"):
        return False

    now = datetime.now()
    current_time = f"{now.hour:02d}:{now.minute:02d}"

    start = quiet_hours.get("start", "22:00")
    end = quiet_hours.get("end", "07:00")

    if start <= end:
        return start <= current_time <= end
    else:
        return current_time >= start or current_time <= end


@router.get("", response_model=GetConfigResponse)
def get_config(
    device_id: str,
    db: Session = Depends(get_db),
    user_id: int = 1,
):
    config = db.execute(
        select(MonitorConfig)
        .where(MonitorConfig.device_id == device_id)
        .order_by(MonitorConfig.config_version.desc())
    )
    config = config.scalar_one_or_none()

    if not config:
        default_config = {
            "version": "1.0",
            "scenarios": [
                {
                    "id": "crying_detection",
                    "name": "哭声检测",
                    "enabled": True,
                    "sensitivity": "medium",
                    "alert_methods": ["push"],
                    "quiet_hours": {"enabled": False, "start": "22:00", "end": "07:00"},
                },
                {
                    "id": "pose_detection",
                    "name": "危险体位检测",
                    "enabled": True,
                    "alert_methods": ["push"],
                    "quiet_hours": None,
                },
            ],
            "notification_settings": {
                "push_enabled": True,
                "sms_enabled": False,
                "call_enabled": False,
            },
        }
        return GetConfigResponse(
            device_id=device_id,
            config_version=0,
            config=default_config,
            updated_at=datetime.utcnow(),
        )

    return GetConfigResponse(
        device_id=config.device_id,
        config_version=config.config_version,
        config=json.loads(config.config_data) if config.config_data else {},
        updated_at=config.updated_at or datetime.utcnow(),
    )


@router.put("", response_model=UpdateConfigResponse)
def update_config(
    device_id: str,
    request: UpdateConfigRequest,
    db: Session = Depends(get_db),
    user_id: int = 1,
):
    device = db.execute(
        select(Device).where(Device.id == device_id, Device.user_id == user_id)
    )
    device = device.scalar_one_or_none()

    if not device:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="设备不存在")

    latest_config = db.execute(
        select(MonitorConfig)
        .where(MonitorConfig.device_id == device_id)
        .order_by(MonitorConfig.config_version.desc())
    )
    latest_config = latest_config.scalar_one_or_none()

    if latest_config and latest_config.config_version >= request.config_version:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="配置版本过旧，请先获取最新配置",
        )

    new_version = (latest_config.config_version if latest_config else 0) + 1

    config = MonitorConfig(
        id=str(uuid.uuid4()),
        device_id=device_id,
        config_version=new_version,
        config_data=json.dumps(request.config),
        enable_monitoring=request.config.get("enable_monitoring", True),
        audio_enabled=request.config.get("audio_enabled", True),
        video_enabled=request.config.get("video_enabled", True),
        created_at=datetime.utcnow(),
        updated_at=datetime.utcnow(),
    )
    db.add(config)
    db.commit()

    device.config_version = str(new_version)
    db.commit()

    return UpdateConfigResponse(
        success=True, config_version=new_version, updated_at=datetime.utcnow()
    )


@router.get("/diff", response_model=ConfigDiffResponse)
def check_config_diff(
    device_id: str,
    current_version: int,
    db: Session = Depends(get_db),
    user_id: int = 1,
):
    latest_config = db.execute(
        select(MonitorConfig)
        .where(MonitorConfig.device_id == device_id)
        .order_by(MonitorConfig.config_version.desc())
    )
    latest_config = latest_config.scalar_one_or_none()

    if not latest_config or latest_config.config_version <= current_version:
        return ConfigDiffResponse(has_update=False)

    return ConfigDiffResponse(
        has_update=True,
        latest_version=latest_config.config_version,
        diff=json.loads(latest_config.config_data),
    )
