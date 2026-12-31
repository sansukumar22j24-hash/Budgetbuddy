"""SQLAlchemy engine and session management with SQLite reliability PRAGMAs."""

from __future__ import annotations

from collections.abc import Generator
from contextlib import contextmanager
from typing import Any

from sqlalchemy import Engine, create_engine, event, text
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session, sessionmaker

from app.core.config import Settings, get_settings


def _configure_sqlite_connection(dbapi_connection: Any, is_memory: bool) -> None:
    """Enforce foreign keys and WAL durability on every SQLite connection."""
    cursor = dbapi_connection.cursor()
    try:
        cursor.execute("PRAGMA foreign_keys=ON")
        cursor.execute("PRAGMA busy_timeout=5000")
        if not is_memory:
            cursor.execute("PRAGMA journal_mode=WAL")
            cursor.execute("PRAGMA synchronous=NORMAL")
    finally:
        cursor.close()


def create_db_engine(settings: Settings | None = None) -> Engine:
    """Create a configured SQLAlchemy Engine for the SpendWise database."""
    cfg = settings or get_settings()
    sqlite_path = cfg.resolve_sqlite_path()
    if sqlite_path is not None:
        sqlite_path.parent.mkdir(parents=True, exist_ok=True)

    connect_args: dict[str, Any] = {}
    if cfg.is_sqlite:
        connect_args["check_same_thread"] = False

    engine = create_engine(
        cfg.database_url,
        connect_args=connect_args,
        future=True,
        pool_pre_ping=True,
    )

    if cfg.is_sqlite:
        is_memory = sqlite_path is None

        @event.listens_for(engine, "connect")
        def _on_connect(dbapi_conn: Any, _connection_record: Any) -> None:
            _configure_sqlite_connection(dbapi_conn, is_memory=is_memory)

    return engine


engine = create_db_engine()
SessionLocal = sessionmaker(bind=engine, autoflush=False, autocommit=False, expire_on_commit=False)


def get_db() -> Generator[Session, None, None]:
    """FastAPI dependency yielding a database session with rollback on error."""
    db = SessionLocal()
    try:
        yield db
    except Exception:
        db.rollback()
        raise
    finally:
        db.close()


@contextmanager
def db_transaction(db: Session) -> Generator[Session, None, None]:
    """Execute a block atomically, rolling back cleanly on any failure."""
    try:
        yield db
        db.commit()
    except Exception:
        db.rollback()
        raise


def verify_database_connection(db: Session) -> dict[str, Any]:
    """Check database connectivity, SQLite foreign keys, and Alembic head."""
    db.execute(text("SELECT 1")).scalar_one()
    info: dict[str, Any] = {"connected": True, "dialect": db.bind.dialect.name if db.bind else "unknown"}
    if info["dialect"] == "sqlite":
        info["foreign_keys_enabled"] = bool(db.execute(text("PRAGMA foreign_keys")).scalar_one())
        info["journal_mode"] = str(db.execute(text("PRAGMA journal_mode")).scalar_one())
        info["sqlite_version"] = str(db.execute(text("SELECT sqlite_version()")).scalar_one())
    try:
        revision = db.execute(text("SELECT version_num FROM alembic_version LIMIT 1")).scalar_one_or_none()
        info["migration_revision"] = revision
    except SQLAlchemyError:
        info["migration_revision"] = None
    return info
