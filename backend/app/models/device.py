from sqlalchemy import Column, String, DateTime, ForeignKey, Boolean
from app.core.database import Base
import uuid


class Device(Base):
    __tablename__ = "devices"

    id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    user_id = Column(
        String(36), ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    device_type = Column(String(20), nullable=False)
    device_name = Column(String(100))
    device_token = Column(String(500))
    platform = Column(String(20))
    status = Column(String(20), default="offline")
    last_active_at = Column(DateTime)
    config_version = Column(String(10), default="0")
    created_at = Column(DateTime, default=lambda: None)
    updated_at = Column(DateTime, default=lambda: None)

    def __repr__(self):
        return f"<Device(id={self.id}, type={self.device_type}, status={self.status})>"


class DeviceBinding(Base):
    __tablename__ = "device_bindings"

    id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    monitor_device_id = Column(
        String(36), ForeignKey("devices.id", ondelete="CASCADE"), nullable=False
    )
    controller_device_id = Column(
        String(36), ForeignKey("devices.id", ondelete="CASCADE"), nullable=False
    )
    binding_type = Column(String(20), default="family")
    created_at = Column(DateTime, default=lambda: None)

    def __repr__(self):
        return f"<DeviceBinding(monitor={self.monitor_device_id}, controller={self.controller_device_id})>"
