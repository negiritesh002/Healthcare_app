import logging

import httpx
from fastapi import HTTPException, status

from app.core.config import settings

logger = logging.getLogger(__name__)


async def send_sms_otp(phone: str) -> None:
    await _auth_request("otp", {"phone": phone, "channel": "sms", "create_user": True})


async def verify_sms_otp(phone: str, code: str) -> bool:
    response = await _auth_request("verify", {"phone": phone, "token": code, "type": "sms"})
    if response is None:
        return False

    session = _response_data(response)
    user = session.get("user")
    verified_phone = user.get("phone") if isinstance(user, dict) else None
    token = session.get("access_token")
    if (
        not isinstance(token, str) or not token
        or not isinstance(verified_phone, str)
        or verified_phone.removeprefix("+") != phone.removeprefix("+")
    ):
        logger.error("Supabase phone verification returned an unexpected session")
        raise _service_unavailable()
    return True


async def _auth_request(endpoint: str, payload: dict) -> httpx.Response | None:
    url = settings.SUPABASE_URL
    key = settings.SUPABASE_PUBLISHABLE_KEY
    if url is None or key is None:
        raise _service_unavailable()

    try:
        async with httpx.AsyncClient(timeout=8.0) as client:
            response = await client.post(
                f"{str(url).rstrip('/')}/auth/v1/{endpoint}",
                headers={"apikey": key.get_secret_value()},
                json=payload,
            )
    except httpx.RequestError:
        logger.warning("Could not reach Supabase Auth")
        raise _service_unavailable() from None

    if response.is_success:
        return response
    if response.status_code == status.HTTP_429_TOO_MANY_REQUESTS:
        raise HTTPException(
            status_code=status.HTTP_429_TOO_MANY_REQUESTS,
            detail="Too many code requests or attempts. Wait before trying again.",
        )
    if endpoint == "verify" and _response_data(response).get("error_code") == "otp_expired":
        return None

    logger.warning("Supabase Auth %s returned HTTP %s", endpoint, response.status_code)
    raise _service_unavailable()


def _response_data(response: httpx.Response) -> dict:
    try:
        data = response.json()
    except ValueError:
        return {}
    return data if isinstance(data, dict) else {}


def _service_unavailable() -> HTTPException:
    return HTTPException(
        status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
        detail="SMS verification is temporarily unavailable",
    )
