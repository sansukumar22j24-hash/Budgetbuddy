"""Authentication business logic backed by SQLAlchemy, bcrypt, and JWT."""

from __future__ import annotations

from datetime import datetime, timezone

from fastapi import HTTPException, status
from sqlalchemy import delete, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session, joinedload

from app.core.config import Settings
from app.core.dates import format_ddmmyyyy, now_utc
from app.core.security import create_access_token, hash_password, verify_password
from app.models import RevokedToken, User, UserPreference
from app.schemas.auth import (
    AuthTokenResponse,
    LoginRequest,
    RegisterRequest,
    UserOut,
    UserPreferencesOut,
)

# Constant dummy bcrypt hash prevents user-enumeration via timing side-channel.
_DUMMY_PASSWORD_HASH = hash_password("spendwise-dummy-timing-guard-2026")


def build_user_out(user: User) -> UserOut:
    """Serialize a User ORM instance safely without exposing password_hash."""
    prefs_out = (
        UserPreferencesOut.model_validate(user.preferences)
        if user.preferences is not None
        else None
    )
    return UserOut(
        id=user.id,
        full_name=user.full_name,
        email=user.email,
        phone_number=user.phone_number,
        avatar_key=user.avatar_key,
        is_active=user.is_active,
        created_at_ist=format_ddmmyyyy(user.created_at),
        preferences=prefs_out,
    )


def _issue_auth_response(user: User, settings: Settings) -> AuthTokenResponse:
    token = create_access_token(user.id, settings=settings)
    return AuthTokenResponse(
        access_token=token,
        token_type="bearer",
        expires_in_seconds=settings.access_token_expire_minutes * 60,
        user=build_user_out(user),
    )


def register_user(db: Session, payload: RegisterRequest, settings: Settings) -> AuthTokenResponse:
    """Register a new user with bcrypt hash and default INR/IST preferences."""
    existing = db.scalar(select(User.id).where(User.email == payload.email))
    if existing is not None:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="An account with this email already exists.",
        )

    user = User(
        full_name=payload.full_name,
        email=payload.email,
        password_hash=hash_password(payload.password),
        is_active=True,
    )
    user.preferences = UserPreference()

    db.add(user)
    try:
        db.commit()
    except IntegrityError as exc:
        db.rollback()
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="An account with this email already exists.",
        ) from exc

    db.refresh(user)
    loaded = db.scalar(
        select(User).options(joinedload(User.preferences)).where(User.id == user.id)
    )
    assert loaded is not None
    return _issue_auth_response(loaded, settings)


def authenticate_user(db: Session, payload: LoginRequest, settings: Settings) -> AuthTokenResponse:
    """Verify email/password credentials and return a signed JWT access token."""
    user = db.scalar(
        select(User).options(joinedload(User.preferences)).where(User.email == payload.email)
    )
    if user is None:
        verify_password(payload.password, _DUMMY_PASSWORD_HASH)
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid email or password.",
            headers={"WWW-Authenticate": "Bearer"},
        )

    if not verify_password(payload.password, user.password_hash):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid email or password.",
            headers={"WWW-Authenticate": "Bearer"},
        )

    if not user.is_active:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="This account is currently inactive.",
        )

    return _issue_auth_response(user, settings)


def revoke_access_token(db: Session, token_payload: dict[str, object], user: User) -> None:
    """Persist the token JTI in `revoked_tokens` so logout invalidates the JWT."""
    jti = str(token_payload.get("jti", "")).strip()
    if not jti:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid authentication token.",
            headers={"WWW-Authenticate": "Bearer"},
        )

    now = now_utc()
    exp_raw = token_payload.get("exp")
    if isinstance(exp_raw, (int, float)):
        expires_at = datetime.fromtimestamp(exp_raw, tz=timezone.utc)
    else:
        expires_at = now

    # Opportunistically clean up already-expired revocation rows.
    db.execute(delete(RevokedToken).where(RevokedToken.expires_at < now))

    already_revoked = db.scalar(select(RevokedToken.id).where(RevokedToken.jti == jti))
    if already_revoked is None:
        db.add(
            RevokedToken(
                jti=jti,
                user_id=user.id,
                expires_at=expires_at,
                revoked_at=now,
            )
        )
    db.commit()
