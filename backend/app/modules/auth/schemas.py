from uuid import UUID
from datetime import datetime
from typing import Annotated
from pydantic import BaseModel, Field

PhoneNumber = Annotated[str, Field(pattern=r"^\+[1-9][0-9]{7,14}$")]


class SendOTPRequest(BaseModel):
    phone: PhoneNumber


class VerifyOTPRequest(BaseModel):
    phone: PhoneNumber
    otp_code: str = Field(..., pattern=r"^[0-9]{6}$")


class SignupRequest(BaseModel):
    full_name: str = Field(..., min_length=2, max_length=255)
    phone: PhoneNumber
    signup_token: str = Field(..., pattern=r"^[A-Za-z0-9_-]{43}$")
    medical_specialty: str = Field(..., min_length=2, max_length=255)
    hospital_clinic_address: str = Field(..., min_length=5, max_length=500)
    medical_license_number: str = Field(..., min_length=3, max_length=100)


class DoctorOut(BaseModel):
    id: UUID
    full_name: str
    phone: str
    medical_specialty: str
    hospital_clinic_address: str
    medical_license_number: str
    created_at: datetime

    class Config:
        from_attributes = True


class VerifyOTPResponse(BaseModel):
    exists: bool
    signup_token: str | None = None
    access_token: str | None = None
    token_type: str | None = None
    doctor: DoctorOut | None = None


class TokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"
    doctor: DoctorOut
