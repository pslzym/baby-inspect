from pydantic import BaseModel, Field
from typing import Optional, Dict, Any, List
from datetime import datetime


class EventCreate(BaseModel):
    device_id: str
    scenario_id: str
    scenario_name: str
    alert_level: str = Field(default="normal", pattern="^(normal|warning|urgent)$")
    event_data: Optional[Dict[str, Any]] = None
    timestamp: Optional[datetime] = None


class EventResponse(BaseModel):
    id: str
    device_id: str
    user_id: str
    scenario_id: str
    scenario_name: str
    alert_level: str
    event_data: Optional[Dict[str, Any]]
    has_video: bool
    video_url: Optional[str]
    acknowledged: bool
    acknowledged_at: Optional[datetime]
    created_at: datetime

    class Config:
        from_attributes = True


class EventListQuery(BaseModel):
    device_id: Optional[str] = None
    limit: int = Field(default=20, ge=1, le=100)
    offset: int = Field(default=0, ge=0)


class EventListResponse(BaseModel):
    events: List[EventResponse]
    total: int
    has_more: bool


class EventAcknowledgeRequest(BaseModel):
    pass


class EventAcknowledgeResponse(BaseModel):
    success: bool
    message: str


class VideoUploadResponse(BaseModel):
    success: bool
    video_url: str
