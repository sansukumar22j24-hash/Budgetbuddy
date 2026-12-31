"""Authentication REST endpoints: register, login, logout, and current user."""

from __future__ import annotations

from typing import Annotated

from fastapi import APIRouter, Depends, status
from sqlalchemy.orm import Session

from app.api.deps import get_current_token_payload, get_current_user
from app.core.config import Settings, get_settings
from app.db.session import get_db
from app.models import User
from app.schemas.auth import (
    AuthTokenResponse,
    LoginRequest,
    MessageResponse,
    RegisterRequest,
    UserOut,
)
from app.services.auth_service import (
    authenticate_user,
    build_user_out,
    register_user,
    revoke_access_token,
)

router = APIRouter(prefix="/auth", tags=["Authentication"])


@router.post(
    "/register",
    response_model=AuthTokenResponse,
    status_code=status.HTTP_201_CREATED,
    summary="Register a new SpendWise user account",
)
def register(
    payload: RegisterRequest,
    db: Annotated[Session, Depends(get_db)],
    settings: Annotated[Settings, Depends(get_settings)],
) -> AuthTokenResponse:
    """Create a user with bcrypt-hashed password, default preferences, and JWT."""
    return register_user(db, payload, settings)


@router.post(
    "/login",
    response_model=AuthTokenResponse,
    summary="Authenticate user and issue a JWT access token",
)
def login(
    payload: LoginRequest,
    db: Annotated[Session, Depends(get_db)],
    settings: Annotated[Settings, Depends(get_settings)],
) -> AuthTokenResponse:
    """Validate email/password credentials and return a signed JWT access token."""
    return authenticate_user(db, payload, settings)


@router.post(
    "/logout",
    response_model=MessageResponse,
    summary="Logout and revoke the current JWT access token",
)
def logout(
    token_payload: Annotated[dict[str, object], Depends(get_current_token_payload)],
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)],
) -> MessageResponse:
    """Revoke the active access token server-side so it cannot be reused."""
    revoke_access_token(db, token_payload, current_user)
    return MessageResponse(message="Logged out successfully.")


@router.get(
    "/me",
    response_model=UserOut,
    summary="Get the currently authenticated user profile",
)
def read_me(
    current_user: Annotated[User, Depends(get_current_user)],
) -> UserOut:
    """Return the authenticated user's safe profile and INR/IST preferences."""
    return build_user_out(current_user)
