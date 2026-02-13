from typing import Optional
from fastapi import APIRouter, Depends, HTTPException, status, UploadFile, File, Form
from sqlalchemy.orm import Session
from sqlalchemy import select
from datetime import datetime
import json
import uuid

from app.core.database import get_db
from app.api.v1.auth import get_current_user
from app.models.user import User
from app.models.device import Device, DeviceBinding
from app.schemas.device import (
    DeviceCreate,
    DeviceResponse,
    DeviceBindRequest,
    DeviceListResponse,
    DeviceTokenUpdate,
)
from app.services.storage import StorageService

router = APIRouter(prefix="/devices", tags=["devices"])
storage_service = StorageService()


@router.post("/register", response_model=DeviceResponse)
def register_device(
    device_data: DeviceCreate,
    db: Session = Depends(get_db),
    user_id: int = 1,  # TODO: get from token
):
    device = Device(
        id=str(uuid.uuid4()),
        user_id=user_id,
        device_type=device_data.device_type,
        device_name=device_data.device_name,
        platform=device_data.platform,
        device_token=device_data.device_token,
        status="online",
        created_at=datetime.utcnow(),
    )
    db.add(device)
    db.commit()
    db.refresh(device)
    return DeviceResponse.model_validate(device)


@router.post("/bind", response_model=dict)
def bind_device(
    bind_request: DeviceBindRequest,
    db: Session = Depends(get_db),
    user_id: int = 1,
):
    monitor = db.execute(
        select(Device).where(
            Device.id == bind_request.monitor_device_id, Device.device_type == "monitor"
        )
    )
    monitor = monitor.scalar_one_or_none()

    if not monitor:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="监控设备不存在"
        )

    controller = db.execute(
        select(Device).where(
            Device.user_id == user_id, Device.device_type == "controller"
        )
    )
    controller = controller.scalar_one_or_none()

    if not controller:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST, detail="请先注册控制端设备"
        )

    existing = db.execute(
        select(DeviceBinding).where(
            DeviceBinding.monitor_device_id == bind_request.monitor_device_id,
            DeviceBinding.controller_device_id == controller.id,
        )
    )
    if existing.scalar_one_or_none():
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST, detail="设备已绑定"
        )

    binding = DeviceBinding(
        id=str(uuid.uuid4()),
        monitor_device_id=bind_request.monitor_device_id,
        controller_device_id=controller.id,
        created_at=datetime.utcnow(),
    )
    db.add(binding)
    db.commit()

    return {"success": True, "message": "设备绑定成功"}


@router.get("", response_model=DeviceListResponse)
def list_devices(
    db: Session = Depends(get_db),
    user_id: int = 1,
):
    devices = db.execute(select(Device).where(Device.user_id == user_id))
    devices = devices.scalars().all()

    monitors = [d for d in devices if d.device_type == "monitor"]
    controllers = [d for d in devices if d.device_type == "controller"]

    return DeviceListResponse(
        monitors=[DeviceResponse.model_validate(m) for m in monitors],
        controllers=[DeviceResponse.model_validate(c) for c in controllers],
    )


@router.put("/{device_id}/token")
def update_device_token(
    device_id: str,
    token_data: DeviceTokenUpdate,
    db: Session = Depends(get_db),
    user_id: int = 1,
):
    device = db.execute(
        select(Device).where(Device.id == device_id, Device.user_id == user_id)
    )
    device = device.scalar_one_or_none()

    if not device:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="设备不存在")

    device.device_token = token_data.device_token
    db.commit()

    return {"success": True}
