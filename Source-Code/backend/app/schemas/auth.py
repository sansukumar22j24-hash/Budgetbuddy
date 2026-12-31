"""Pydantic v2 request and response schemas for authentication."""

from __future__ import annotations

import re
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field, field_validator

from app.core.security import BCRYPT_MAX_BYTES

_EMAIL_RE = re.compile(
    r"^[a-z0-9.!#$%&'*+/=?^_`{|}~-]+@[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?"
    r"(?:\.[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?)+$"
)


def _normalize_and_validate_email(raw: str) -> str:
    email = raw.strip().lower()
    if not email or len(email) > 255 or ".." in email or not _EMAIL_RE.fullmatch(email):
        raise ValueError("Please enter a valid email address.")
    return email


def _validate_password_strength(password: str) -> str:
    if len(password) < 8:
        raise ValueError("Password must be at least 8 characters long.")
    if len(password.encode("utf-8")) > BCRYPT_MAX_BYTES:
        raise ValueError(f"Password must not exceed {BCRYPT_MAX_BYTES} bytes.")
    if not re.search(r"[A-Za-z]", password):
        raise ValueError("Password must include at least one letter.")
    if not re.search(r"\d", password):
        raise ValueError("Password must include at least one number.")
    return password


class RegisterRequest(BaseModel):
    """Payload to register a new SpendWise account."""

    full_name: str = Field(..., min_length=2, max_length=120)
    email: str = Field(..., min_length=5, max_length=255)
    password: str = Field(..., min_length=8, max_length=72)

    @field_validator("full_name")
    @classmethod
    def validate_full_name(cls, value: str) -> str:
        cleaned = " ".join(value.strip().split())
        if len(cleaned) < 2:
            raise ValueError("Full name must be at least 2 characters long.")
        return cleaned

    @field_validator("email")
    @classmethod
    def validate_email(cls, value: str) -> str:
        return _normalize_and_validate_email(value)

    @field_validator("password")
    @classmethod
    def validate_password(cls, value: str) -> str:
        return _validate_password_strength(value)


class LoginRequest(BaseModel):
    """Payload to authenticate an existing user."""

    email: str = Field(..., min_length=3, max_length=255)
    password: str = Field(..., min_length=1, max_length=72)

    @field_validator("email")
    @classmethod
    def validate_email(cls, value: str) -> str:
        return _normalize_and_validate_email(value)

    @field_validator("password")
    @classmethod
    def validate_password(cls, value: str) -> str:
        if len(value.encode("utf-8")) > BCRYPT_MAX_BYTES:
            raise ValueError(f"Password must not exceed {BCRYPT_MAX_BYTES} bytes.")
        return value


class UserPreferencesOut(BaseModel):
    """Safe subset of user preferences returned alongside user profile."""

    model_config = ConfigDict(from_attributes=True)

    currency: Literal["INR"]
    timezone: Literal["Asia/Kolkata"]
    date_format: Literal["DD/MM/YYYY"]
    week_start_day: int
    default_weekly_limit_paise: int
    auto_reset_enabled: bool
    theme_mode: str


class UserOut(BaseModel):
    """Public user representation (never exposes password_hash)."""

    id: int
    full_name: str
    email: str
    phone_number: str | None = None
    avatar_key: str | None = None
    is_active: bool
    created_at_ist: str = Field(description="Account creation date in DD/MM/YYYY (IST)")
    preferences: UserPreferencesOut | None = None


class AuthTokenResponse(BaseModel):
    """JWT access token issued on registration or login."""

    access_token: str
    token_type: Literal["bearer"] = "bearer"
    expires_in_seconds: int
    user: UserOut


class MessageResponse(BaseModel):
    """Generic confirmation response."""

    message: str
