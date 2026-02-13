from fastapi import APIRouter
from app.api.v1 import auth, devices, configs, events

router = APIRouter()

router.include_router(auth.router, prefix="/v1")
router.include_router(devices.router, prefix="/v1")
router.include_router(configs.router, prefix="/v1")
router.include_router(events.router, prefix="/v1")
