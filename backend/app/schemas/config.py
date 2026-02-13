from pydantic import BaseModel, Field
from typing import Optional, Dict, Any, List
from datetime import datetime


class ScenarioConfig(BaseModel):
    id: str
    name: str
    enabled: bool = True
    sensitivity: Optional[str] = "medium"
    alert_methods: List[str] = Field(default_factory=lambda: ["push"])
    quiet_hours: Optional[Dict[str, Any]] = None


class NotificationSettings(BaseModel):
    push_enabled: bool = True
    sms_enabled: bool = False
    call_enabled: bool = False
    emergency_phone: Optional[str] = None


class MonitorConfigData(BaseModel):
    version: str = "1.0"
    scenarios: List[ScenarioConfig] = Field(default_factory=list)
    notification_settings: NotificationSettings = Field(
        default_factory=NotificationSettings
    )
    enable_monitoring: bool = True
    audio_enabled: bool = True
    video_enabled: bool = True
    video_quality: str = "medium"


class GetConfigResponse(BaseModel):
    device_id: str
    config_version: int
    config: Dict[str, Any]
    updated_at: datetime


class UpdateConfigRequest(BaseModel):
    config_version: int
    config: Dict[str, Any]


class UpdateConfigResponse(BaseModel):
    success: bool
    config_version: int
    updated_at: datetime


class ConfigDiffRequest(BaseModel):
    current_version: int


class ConfigDiffResponse(BaseModel):
    has_update: bool
    latest_version: Optional[int] = None
    diff: Optional[Dict[str, Any]] = None
