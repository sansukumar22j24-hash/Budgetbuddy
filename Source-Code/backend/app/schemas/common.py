"""Shared API response and error schemas."""

from __future__ import annotations

from typing import Literal

from pydantic import BaseModel, Field


class ErrorDetail(BaseModel):
    code: str
    message: str
    details: dict[str, object] | list[object] | None = None


class ErrorResponse(BaseModel):
    error: ErrorDetail


class DatabaseStatus(BaseModel):
    connected: bool
    dialect: str
    foreign_keys_enabled: bool | None = None
    journal_mode: str | None = None
    sqlite_version: str | None = None
    migration_revision: str | None = None


class HealthResponse(BaseModel):
    status: Literal["ok", "degraded"]
    service: str
    version: str
    environment: str
    currency: Literal["INR"] = "INR"
    timezone: Literal["Asia/Kolkata"] = "Asia/Kolkata"
    date_format: Literal["DD/MM/YYYY"] = "DD/MM/YYYY"
    server_date_ist: str = Field(description="Current server date in DD/MM/YYYY (Asia/Kolkata)")
    server_datetime_ist: str = Field(description="Current server timestamp in IST")
    database: DatabaseStatus
