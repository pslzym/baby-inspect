from pydantic import BaseModel, Field
from typing import Optional, Dict, Any, List
from datetime import datetime


class DeviceCreate(BaseModel):
    device_type: str = Field(..., pattern="^(monitor|controller)$")
    device_name: Optional[str] = None
    platform: Optional[str] = Field(None, pattern="^(ios|android)$")
    device_token: Optional[str] = None


class DeviceResponse(BaseModel):
    id: str
    user_id: str
    device_type: str
    device_name: Optional[str]
    platform: Optional[str]
    status: str
    last_active_at: Optional[datetime]
    config_version: Optional[str]
    created_at: datetime

    class Config:
        from_attributes = True


class DeviceBindRequest(BaseModel):
    monitor_device_id: str


class DeviceBindResponse(BaseModel):
    success: bool
    message: str


class DeviceListResponse(BaseModel):
    monitors: List[DeviceResponse]
    controllers: List[DeviceResponse]


class DeviceTokenUpdate(BaseModel):
    device_token: str
