"""User account and preference ORM models."""

from __future__ import annotations

from datetime import datetime

from sqlalchemy import (
    Boolean,
    CheckConstraint,
    DateTime,
    ForeignKey,
    Integer,
    String,
    UniqueConstraint,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.db.base import Base, TimestampMixin
from app.models.enums import ThemeMode, sql_enum_check


class User(Base, TimestampMixin):
    """Registered SpendWise user account."""

    __tablename__ = "users"
    __table_args__ = (
        CheckConstraint("length(trim(full_name)) >= 2", name="full_name_min_len"),
        CheckConstraint("email = lower(email)", name="email_lowercase"),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    full_name: Mapped[str] = mapped_column(String(120), nullable=False)
    email: Mapped[str] = mapped_column(String(255), nullable=False, unique=True, index=True)
    password_hash: Mapped[str] = mapped_column(String(255), nullable=False)
    phone_number: Mapped[str | None] = mapped_column(String(20), nullable=True)
    avatar_key: Mapped[str | None] = mapped_column(String(64), nullable=True)
    is_active: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)

    preferences: Mapped[UserPreference | None] = relationship(
        back_populates="user",
        uselist=False,
        cascade="all, delete-orphan",
    )


class UserPreference(Base, TimestampMixin):
    """Per-user locale, weekly budget defaults, theme, and alert preferences."""

    __tablename__ = "user_preferences"
    __table_args__ = (
        UniqueConstraint("user_id"),
        CheckConstraint("currency = 'INR'", name="currency_inr"),
        CheckConstraint("timezone = 'Asia/Kolkata'", name="timezone_ist"),
        CheckConstraint("date_format = 'DD/MM/YYYY'", name="date_format_dmy"),
        CheckConstraint("week_start_day >= 0 AND week_start_day <= 6", name="week_start_day_range"),
        CheckConstraint("default_weekly_limit_paise >= 0", name="default_weekly_limit_nonneg"),
        CheckConstraint("high_expense_threshold_paise >= 0", name="high_expense_threshold_nonneg"),
        CheckConstraint(sql_enum_check("theme_mode", ThemeMode), name="theme_mode_valid"),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )

    currency: Mapped[str] = mapped_column(String(3), nullable=False, default="INR")
    timezone: Mapped[str] = mapped_column(String(32), nullable=False, default="Asia/Kolkata")
    date_format: Mapped[str] = mapped_column(String(16), nullable=False, default="DD/MM/YYYY")

    # Python weekday() convention: 0=Monday .. 6=Sunday (default Monday)
    week_start_day: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    default_weekly_limit_paise: Mapped[int] = mapped_column(Integer, nullable=False, default=500000)
    auto_reset_enabled: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)
    theme_mode: Mapped[str] = mapped_column(String(16), nullable=False, default=ThemeMode.SYSTEM.value)

    # Smart alert preferences
    notify_budget_50: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)
    notify_budget_75: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)
    notify_budget_90: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)
    notify_budget_100: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)
    notify_high_expense: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)
    high_expense_threshold_paise: Mapped[int] = mapped_column(Integer, nullable=False, default=150000)
    notify_recurring_upcoming: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)
    notify_weekly_reset: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)
    notify_unusual_spending: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)

    user: Mapped[User] = relationship(back_populates="preferences")


class RevokedToken(Base):
    """Server-side JWT blocklist enabling real token revocation on logout."""

    __tablename__ = "revoked_tokens"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    jti: Mapped[str] = mapped_column(String(64), nullable=False, unique=True, index=True)
    user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, index=True)
    revoked_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)

