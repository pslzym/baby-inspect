import logging
from datetime import datetime
from typing import Optional, List
from app.core.config import get_settings

settings = get_settings()
logger = logging.getLogger(__name__)


class PushService:
    async def send_push(
        self, device_token: str, title: str, body: str, data: dict, platform: str
    ) -> bool:
        if not device_token:
            logger.warning("[DEV] 设备token为空，跳过推送")
            return False

        if platform == "ios":
            return await self._send_ios(device_token, title, body, data)
        else:
            return await self._send_android(device_token, title, body, data)

    async def _send_ios(
        self, device_token: str, title: str, body: str, data: dict
    ) -> bool:
        if not settings.apns_key_path:
            logger.info(f"[DEV] iOS推送到 {device_token[:10]}...: {title} - {body}")
            return True

        try:
            from aioapns import APNs, ConnectionError
            from aioapns.notification_request import NotificationRequest

            apns = APNs(
                key_file=settings.apns_key_path,
                key_id=settings.apns_key_id,
                team_id=settings.apns_team_id,
                bundle_id=settings.apns_bundle_id,
                use_sandbox=False,
            )

            request = NotificationRequest(
                device_token=device_token,
                message={
                    "aps": {
                        "alert": {
                            "title": title,
                            "body": body,
                        },
                        "sound": "default",
                    }
                },
                custom=data,
            )

            result = await apns.send_notification(request)
            return result.is_successful

        except Exception as e:
            logger.error(f"iOS推送失败: {e}")
            return False

    async def _send_android(
        self, device_token: str, title: str, body: str, data: dict
    ) -> bool:
        if not settings.fcm_credential_path:
            logger.info(f"[DEV] Android推送到 {device_token[:10]}...: {title} - {body}")
            return True

        try:
            from pyfcm import FCMNotification

            with open(settings.fcm_credential_path) as f:
                credentials = f.read()

            push_service = FCMNotification(
                api_key=None, credential_file_contents=credentials
            )

            result = push_service.notify_single_device(
                registration_id=device_token,
                message_title=title,
                message_body=body,
                data_message=data,
            )

            return result.get("success", 0) > 0

        except Exception as e:
            logger.error(f"Android推送失败: {e}")
            return False


class SmsService:
    async def send_sms(self, phone: str, message: str) -> bool:
        if not settings.sms_api_key:
            logger.info(f"[DEV] 发送短信到 {phone}: {message}")
            return True

        try:
            from alibabacloud_dysmsapi20170525.client import Client
            from alibabacloud_dysmsapi20170525.models import SendSmsRequest

            pass

        except Exception as e:
            logger.error(f"短信发送失败: {e}")
            return False


class NotificationService:
    def __init__(self):
        self.push_service = PushService()
        self.sms_service = SmsService()

    async def send_notification(
        self,
        user_id: str,
        device_token: str,
        platform: str,
        phone: Optional[str],
        event: dict,
    ) -> dict:
        result = {"push_sent": False, "sms_sent": False, "call_sent": False}

        title = event.get("title", "婴儿监护提醒")
        body = event.get("body", "检测到异常")
        data = {
            "event_id": event.get("event_id"),
            "scenario_id": event.get("scenario_id"),
            "alert_level": event.get("alert_level"),
            "timestamp": event.get("timestamp"),
        }

        result["push_sent"] = await self.push_service.send_push(
            device_token, title, body, data, platform
        )

        if event.get("alert_level") in ["warning", "urgent"] and phone:
            result["sms_sent"] = await self.sms_service.send_sms(
                phone, f"[婴儿监护] {body}"
            )

        return result
