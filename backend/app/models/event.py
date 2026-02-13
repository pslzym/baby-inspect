from sqlalchemy import Column, String, DateTime, ForeignKey, Boolean, Integer
from app.core.database import Base
import uuid


class MonitorConfig(Base):
    __tablename__ = "monitor_configs"

    id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    device_id = Column(
        String(36), ForeignKey("devices.id", ondelete="CASCADE"), nullable=False
    )
    config_version = Column(Integer, default=1)
    config_data = Column(String)
    enable_monitoring = Column(Boolean, default=True)
    audio_enabled = Column(Boolean, default=True)
    video_enabled = Column(Boolean, default=True)
    created_at = Column(DateTime, default=lambda: None)
    updated_at = Column(DateTime, default=lambda: None)

    def __repr__(self):
        return f"<MonitorConfig(device_id={self.device_id}, version={self.config_version})>"


class AlertEvent(Base):
    __tablename__ = "alert_events"

    id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    device_id = Column(
        String(36), ForeignKey("devices.id", ondelete="CASCADE"), nullable=False
    )
    user_id = Column(
        String(36), ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    scenario_id = Column(String(50), nullable=False)
    scenario_name = Column(String(100))
    alert_level = Column(String(20), default="normal")
    event_data = Column(String)
    has_video = Column(Boolean, default=False)
    video_url = Column(String(500))
    processed = Column(Boolean, default=False)
    acknowledged = Column(Boolean, default=False)
    acknowledged_at = Column(DateTime)
    created_at = Column(DateTime, default=lambda: None)

    def __repr__(self):
        return f"<AlertEvent(id={self.id}, scenario={self.scenario_id}, level={self.alert_level})>"


class NotificationLog(Base):
    __tablename__ = "notification_logs"

    id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    event_id = Column(
        String(36), ForeignKey("alert_events.id", ondelete="CASCADE"), nullable=False
    )
    user_id = Column(
        String(36), ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    channel = Column(String(20), nullable=False)
    status = Column(String(20), default="pending")
    error_message = Column(String)
    sent_at = Column(DateTime)
    delivered_at = Column(DateTime)
    created_at = Column(DateTime, default=lambda: None)

    def __repr__(self):
        return f"<NotificationLog(event={self.event_id}, channel={self.channel}, status={self.status})>"
