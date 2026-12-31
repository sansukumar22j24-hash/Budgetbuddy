"""Application settings loaded from environment variables or .env."""

from __future__ import annotations

import logging
import secrets
from functools import lru_cache
from pathlib import Path
from typing import Literal

from pydantic import field_validator
from pydantic_settings import BaseSettings, SettingsConfigDict

logger = logging.getLogger(__name__)

BACKEND_ROOT = Path(__file__).resolve().parents[2]
_DEV_EPHEMERAL_SECRET = secrets.token_urlsafe(48)


class Settings(BaseSettings):
    """Typed runtime configuration for the SpendWise API."""

    model_config = SettingsConfigDict(
        env_prefix="SPENDWISE_",
        env_file=str(BACKEND_ROOT / ".env"),
        env_file_encoding="utf-8",
        extra="ignore",
    )

    app_name: str = "SpendWise API"
    app_version: str = "0.1.0"
    api_v1_prefix: str = "/api/v1"
    environment: Literal["development", "staging", "production", "test"] = "development"
    debug: bool = True

    database_url: str = f"sqlite:///{(BACKEND_ROOT / 'data' / 'spendwise.db').as_posix()}"

    jwt_secret_key: str = ""
    jwt_algorithm: str = "HS256"
    access_token_expire_minutes: int = 60

    cors_origins: list[str] = [
        "http://localhost:8080",
        "http://127.0.0.1:8080",
        "http://localhost:3000",
        "http://127.0.0.1:3000",
    ]

    default_currency: Literal["INR"] = "INR"
    default_timezone: Literal["Asia/Kolkata"] = "Asia/Kolkata"
    default_date_format: Literal["DD/MM/YYYY"] = "DD/MM/YYYY"

    @field_validator("access_token_expire_minutes")
    @classmethod
    def validate_token_expiry(cls, value: int) -> int:
        if value < 5 or value > 43200:
            raise ValueError("access_token_expire_minutes must be between 5 and 43200")
        return value

    def effective_jwt_secret(self) -> str:
        """Return configured JWT secret, or fail fast in production if missing."""
        key = self.jwt_secret_key.strip()
        insecure_placeholder = key.startswith("change-this-") or len(key) < 32
        if self.environment == "production":
            if not key or insecure_placeholder:
                raise RuntimeError(
                    "SPENDWISE_JWT_SECRET_KEY must be set to a random secret of at least "
                    "32 characters in production."
                )
            return key
        if not key or insecure_placeholder:
            if self.environment == "development":
                dev_secret_file = BACKEND_ROOT / ".dev_secret"
                if dev_secret_file.is_file():
                    persisted = dev_secret_file.read_text(encoding="utf-8").strip()
                    if len(persisted) >= 32:
                        return persisted
                generated = secrets.token_urlsafe(48)
                try:
                    dev_secret_file.write_text(generated, encoding="utf-8")
                    logger.warning(
                        "Generated local development JWT secret at %s; set "
                        "SPENDWISE_JWT_SECRET_KEY in .env for explicit configuration.",
                        dev_secret_file.name,
                    )
                    return generated
                except OSError:
                    pass
            logger.warning(
                "Using ephemeral development JWT secret; set SPENDWISE_JWT_SECRET_KEY "
                "in .env so tokens survive restarts."
            )
            return _DEV_EPHEMERAL_SECRET
        return key

    @property
    def is_sqlite(self) -> bool:
        return self.database_url.startswith("sqlite")

    def resolve_sqlite_path(self) -> Path | None:
        """Return filesystem Path for file-backed SQLite URLs, or None for in-memory."""
        if not self.is_sqlite:
            return None
        raw = self.database_url.removeprefix("sqlite:///")
        if raw in ("", ":memory:") or "mode=memory" in raw:
            return None
        path = Path(raw)
        if not path.is_absolute():
            path = (BACKEND_ROOT / path).resolve()
        return path


@lru_cache(maxsize=1)
def get_settings() -> Settings:
    """Cached Settings instance for dependency injection."""
    return Settings()
