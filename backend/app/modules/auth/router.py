import logging
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from sqlalchemy.dialects.postgresql import insert
import redis.asyncio as aioredis

from app.db.session import get_db
from app.core.redis_client import get_redis
from app.core.config import settings
from app.shared.dependencies import get_current_doctor
from app.modules.auth.models import Doctor
from app.modules.auth.schemas import (
    SendOTPRequest,
    VerifyOTPRequest,
    SignupRequest,
    VerifyOTPResponse,
    TokenResponse,
    DoctorOut,
)
from app.modules.auth.service import (
    generate_otp,
    store_otp,
    verify_otp,
    create_signup_token,
    verify_signup_token,
    create_access_token,
)
from app.modules.auth.supabase_phone import send_sms_otp, verify_sms_otp

logger = logging.getLogger(__name__)

router = APIRouter()


@router.post("/send-otp", status_code=status.HTTP_200_OK)
async def send_otp(
    req: SendOTPRequest,
    redis: aioredis.Redis = Depends(get_redis)
):
    if settings.SUPABASE_URL:
        await send_sms_otp(req.phone)
    elif settings.DEV_LOG_OTP:
        code = generate_otp()
        if not await store_otp(redis, req.phone, code):
            raise HTTPException(
                status_code=status.HTTP_429_TOO_MANY_REQUESTS,
                detail="Wait 30 seconds before requesting another code",
            )
        logger.info("[DEV SMS MOCK] OTP for %s: %s", req.phone, code)
    else:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="OTP delivery is unavailable",
        )
    return {"message": "OTP sent successfully", "phone": req.phone}


@router.post("/verify-otp", response_model=VerifyOTPResponse)
async def verify_otp_endpoint(
    req: VerifyOTPRequest,
    db: AsyncSession = Depends(get_db),
    redis: aioredis.Redis = Depends(get_redis)
):
    if settings.SUPABASE_URL:
        is_valid = await verify_sms_otp(req.phone, req.otp_code)
    elif settings.DEV_LOG_OTP:
        is_valid = await verify_otp(redis, req.phone, req.otp_code)
    else:
        is_valid = False
    if not is_valid:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Invalid or expired OTP code"
        )

    # Check if doctor exists in DB
    stmt = select(Doctor).where(Doctor.phone == req.phone)
    result = await db.execute(stmt)
    doctor = result.scalar_one_or_none()

    if doctor is None:
        signup_token = await create_signup_token(redis, req.phone)
        return VerifyOTPResponse(exists=False, signup_token=signup_token)

    token = create_access_token(doctor.id)
    return VerifyOTPResponse(
        exists=True,
        access_token=token,
        token_type="bearer",
        doctor=DoctorOut.model_validate(doctor)
    )


@router.post("/signup", response_model=TokenResponse, status_code=status.HTTP_201_CREATED)
async def signup(
    req: SignupRequest,
    db: AsyncSession = Depends(get_db),
    redis: aioredis.Redis = Depends(get_redis)
):
    if not await verify_signup_token(redis, req.phone, req.signup_token):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Verify the phone number again before signing up",
        )

    stmt = (
        insert(Doctor)
        .values(**req.model_dump(exclude={"signup_token"}))
        .on_conflict_do_nothing(index_elements=[Doctor.phone])
        .returning(Doctor)
    )
    result = await db.execute(stmt)
    doctor = result.scalar_one_or_none()
    if doctor is None:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Doctor with this phone number is already registered"
        )

    await db.commit()

    token = create_access_token(doctor.id)
    return TokenResponse(
        access_token=token,
        token_type="bearer",
        doctor=DoctorOut.model_validate(doctor)
    )


@router.get("/me", response_model=DoctorOut)
async def get_me(current_doctor: Doctor = Depends(get_current_doctor)):
    return DoctorOut.model_validate(current_doctor)
