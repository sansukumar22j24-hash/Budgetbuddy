"""Service health check endpoint verifying FastAPI, IST clock, and SQLite."""

from __future__ import annotations

from typing import Annotated

from fastapi import APIRouter, Depends, Response, status
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session

from app.core.config import Settings, get_settings
from app.core.dates import format_ddmmyyyy, format_ist_datetime, now_ist
from app.db.session import get_db, verify_database_connection
from app.schemas.common import DatabaseStatus, HealthResponse

router = APIRouter(tags=["Health"])


@router.get(
    "/health",
    response_model=HealthResponse,
    summary="Check API and SQLite database health",
)
def health_check(
    response: Response,
    db: Annotated[Session, Depends(get_db)],
    settings: Annotated[Settings, Depends(get_settings)],
) -> HealthResponse:
    """Return service status, IST date/time, and live SQLite metadata."""
    ist_now = now_ist()
    try:
        db_info = verify_database_connection(db)
        db_status = DatabaseStatus(**db_info)
        service_status = "ok"
    except SQLAlchemyError:
        response.status_code = status.HTTP_503_SERVICE_UNAVAILABLE
        db_status = DatabaseStatus(connected=False, dialect="sqlite")
        service_status = "degraded"

    return HealthResponse(
        status=service_status,
        service=settings.app_name,
        version=settings.app_version,
        environment=settings.environment,
        currency=settings.default_currency,
        timezone=settings.default_timezone,
        date_format=settings.default_date_format,
        server_date_ist=format_ddmmyyyy(ist_now),
        server_datetime_ist=format_ist_datetime(ist_now),
        database=db_status,
    )
