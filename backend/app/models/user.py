from sqlalchemy import Column, String, DateTime, Boolean
from app.core.database import Base
import uuid


class User(Base):
    __tablename__ = "users"

    id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    phone = Column(String(20), unique=True, nullable=False, index=True)
    password_hash = Column(String(255), nullable=False)
    nickname = Column(String(100))
    avatar_url = Column(String(500))
    emergency_phone = Column(String(20))
    created_at = Column(DateTime, default=lambda: None)
    updated_at = Column(DateTime, default=lambda: None)

    def __repr__(self):
        return f"<User(id={self.id}, phone={self.phone})>"
