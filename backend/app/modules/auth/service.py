import secrets
import jwt
from datetime import datetime, timedelta, timezone
import redis.asyncio as aioredis

from app.core.config import settings


def generate_otp() -> str:
    """Generate a secure random 6-digit OTP code."""
    return f"{secrets.randbelow(900000) + 100000}"


async def store_otp(redis: aioredis.Redis, phone: str, code: str) -> bool:
    """Issue one code per 30 seconds and reset the attempt count."""
    return bool(await redis.eval(
        """
        if not redis.call('SET', KEYS[1], '1', 'EX', 30, 'NX') then
            return 0
        end
        redis.call('SET', KEYS[2], ARGV[1], 'EX', 300)
        redis.call('SET', KEYS[3], '0', 'EX', 300)
        return 1
        """,
        3, f"otp_cooldown:{phone}", f"otp:{phone}", f"otp_attempts:{phone}", code,
    ))


async def verify_otp(redis: aioredis.Redis, phone: str, code: str) -> bool:
    """Consume a correct code, or invalidate it after five failed attempts."""
    return bool(await redis.eval(
        """
        local code = redis.call('GET', KEYS[1])
        if not code then return 0 end
        if code == ARGV[1] then
            redis.call('DEL', KEYS[1], KEYS[2])
            return 1
        end
        if redis.call('INCR', KEYS[2]) >= 5 then
            redis.call('DEL', KEYS[1], KEYS[2])
        else
            redis.call('EXPIRE', KEYS[2], 300)
        end
        return 0
        """,
        2, f"otp:{phone}", f"otp_attempts:{phone}", code,
    ))


async def create_signup_token(redis: aioredis.Redis, phone: str) -> str:
    token = secrets.token_urlsafe(32)
    await redis.setex(f"signup:{token}", 900, phone)
    return token


async def verify_signup_token(redis: aioredis.Redis, phone: str, token: str) -> bool:
    return await redis.get(f"signup:{token}") == phone


def create_access_token(doctor_id: str) -> str:
    """Create a signed JWT access token containing doctor_id in the 'sub' claim."""
    now = datetime.now(timezone.utc)
    expires = now + timedelta(minutes=settings.JWT_EXPIRE_MINUTES)
    payload = {
        "sub": str(doctor_id),
        "iat": now,
        "exp": expires,
    }
    return jwt.encode(payload, settings.JWT_SECRET, algorithm="HS256")


def decode_token(token: str):
    """Decode and verify a signed JWT token."""
    try:
        return jwt.decode(token, settings.JWT_SECRET, algorithms=["HS256"])
    except Exception:
        return None
