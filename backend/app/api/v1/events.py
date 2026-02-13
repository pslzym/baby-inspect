from typing import Optional
from fastapi import APIRouter, Depends, HTTPException, status, UploadFile, File, Form
from sqlalchemy.orm import Session
from sqlalchemy import select
from datetime import datetime
import json
import uuid

from app.core.database import get_db
from app.models.device import Device, DeviceBinding
from app.models.event import AlertEvent, NotificationLog
from app.schemas.event import (
    EventCreate,
    EventResponse,
    EventListResponse,
    EventAcknowledgeRequest,
    VideoUploadResponse,
)
from app.services.notification.notification_service import NotificationService
from app.services.storage import StorageService

router = APIRouter(prefix="/events", tags=["events"])
notification_service = NotificationService()
storage_service = StorageService()


@router.post("/report", response_model=dict)
def report_event(
    event_data: EventCreate,
    db: Session = Depends(get_db),
    user_id: int = 1,
):
    device = db.execute(select(Device).where(Device.id == event_data.device_id))
    device = device.scalar_one_or_none()

    if not device:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="设备不存在")

    binding = db.execute(
        select(DeviceBinding).where(
            DeviceBinding.monitor_device_id == event_data.device_id
        )
    )
    binding = binding.scalar_one_or_none()

    controller_user_id = user_id
    if binding:
        controller = db.execute(
            select(Device).where(Device.id == binding.controller_device_id)
        )
        controller = controller.scalar_one_or_none()
        if controller:
            controller_user_id = controller.user_id

    event = AlertEvent(
        id=str(uuid.uuid4()),
        device_id=event_data.device_id,
        user_id=controller_user_id,
        scenario_id=event_data.scenario_id,
        scenario_name=event_data.scenario_name,
        alert_level=event_data.alert_level,
        event_data=json.dumps(event_data.event_data) if event_data.event_data else None,
        processed=True,
        created_at=datetime.utcnow(),
    )
    db.add(event)
    db.commit()
    db.refresh(event)

    return {"event_id": event.id, "notified": True, "message": "事件已上报"}


@router.get("", response_model=EventListResponse)
def list_events(
    db: Session = Depends(get_db),
    user_id: int = 1,
    device_id: Optional[str] = None,
    limit: int = 20,
    offset: int = 0,
):
    query = select(AlertEvent).where(AlertEvent.user_id == user_id)

    if device_id:
        query = query.where(AlertEvent.device_id == device_id)

    query = query.order_by(AlertEvent.created_at.desc()).offset(offset).limit(limit)

    events = db.execute(query)
    events = events.scalars().all()

    total_query = select(AlertEvent).where(AlertEvent.user_id == user_id)
    if device_id:
        total_query = total_query.where(AlertEvent.device_id == device_id)
    total_result = db.execute(total_query)
    total = len(total_result.scalars().all())

    return EventListResponse(
        events=[EventResponse.model_validate(e) for e in events],
        total=total,
        has_more=offset + len(events) < total,
    )


@router.post("/{event_id}/acknowledge", response_model=dict)
def acknowledge_event(
    event_id: str,
    db: Session = Depends(get_db),
    user_id: int = 1,
):
    event = db.execute(
        select(AlertEvent).where(
            AlertEvent.id == event_id, AlertEvent.user_id == user_id
        )
    )
    event = event.scalar_one_or_none()

    if not event:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="事件不存在")

    event.acknowledged = True
    event.acknowledged_at = datetime.utcnow()
    db.commit()

    return {"success": True, "message": "事件已确认"}


@router.post("/{event_id}/video")
def upload_event_video(
    event_id: str,
    video: UploadFile = File(...),
    db: Session = Depends(get_db),
    user_id: int = 1,
):
    event = db.execute(
        select(AlertEvent).where(
            AlertEvent.id == event_id, AlertEvent.user_id == user_id
        )
    )
    event = event.scalar_one_or_none()

    if not event:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="事件不存在")

    import tempfile
    import os

    with tempfile.NamedTemporaryFile(delete=False) as tmp:
        content = video.read()
        tmp.write(content)
        tmp_path = tmp.name

    try:
        video_url = storage_service.upload_video(
            tmp_path, event.device_id, event_id
        )

        event.has_video = True
        event.video_url = video_url
        db.commit()

        os.unlink(tmp_path)

        return VideoUploadResponse(success=True, video_url=video_url)
    except Exception as e:
        os.unlink(tmp_path)
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"视频上传失败: {str(e)}",
        )
