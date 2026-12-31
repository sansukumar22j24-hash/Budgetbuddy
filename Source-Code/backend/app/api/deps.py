"""Reusable FastAPI dependencies for authentication and authorization."""

from __future__ import annotations

from typing import Annotated

from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy import select
from sqlalchemy.orm import Session, joinedload

from app.core.config import Settings, get_settings
from app.core.security import TokenValidationError, decode_access_token
from app.db.session import get_db
from app.models import RevokedToken, User

_bearer_scheme = HTTPBearer(auto_error=False)


def _unauthorized(detail: str = "Authentication required.") -> HTTPException:
    return HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail=detail,
        headers={"WWW-Authenticate": "Bearer"},
    )


def get_current_token_payload(
    credentials: Annotated[HTTPAuthorizationCredentials | None, Depends(_bearer_scheme)],
    db: Annotated[Session, Depends(get_db)],
    settings: Annotated[Settings, Depends(get_settings)],
) -> dict[str, object]:
    """Validate Bearer JWT signature, expiry, token type, and revocation status."""
    if credentials is None or credentials.scheme.lower() != "bearer":
        raise _unauthorized("Missing or invalid authorization header.")

    token = credentials.credentials.strip()
    if not token:
        raise _unauthorized("Missing authentication token.")

    try:
        payload = decode_access_token(token, settings=settings)
    except TokenValidationError as exc:
        raise _unauthorized(str(exc)) from exc

    jti = str(payload.get("jti", "")).strip()
    if not jti:
        raise _unauthorized("Invalid authentication token.")

    revoked = db.scalar(select(RevokedToken.id).where(RevokedToken.jti == jti))
    if revoked is not None:
        raise _unauthorized("Session has been logged out. Please sign in again.")

    return payload


def get_current_user(
    payload: Annotated[dict[str, object], Depends(get_current_token_payload)],
    db: Annotated[Session, Depends(get_db)],
) -> User:
    """Resolve and verify the active User owning the current Bearer token."""
    raw_sub = payload.get("sub")
    try:
        user_id = int(str(raw_sub))
    except (TypeError, ValueError) as exc:
        raise _unauthorized("Invalid token subject.") from exc

    user = db.scalar(
        select(User).options(joinedload(User.preferences)).where(User.id == user_id)
    )
    if user is None:
        raise _unauthorized("User account no longer exists.")
    if not user.is_active:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="This account is currently inactive.",
        )
    return user
