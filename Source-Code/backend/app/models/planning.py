"""Savings goals, notifications, achievements, and challenges ORM models."""

from __future__ import annotations

from datetime import date, datetime

from sqlalchemy import (
    Boolean,
    CheckConstraint,
    Date,
    DateTime,
    ForeignKey,
    Index,
    Integer,
    String,
    Text,
    UniqueConstraint,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.db.base import Base, TimestampMixin
from app.models.enums import (
    BadgeTier,
    ChallengeStatus,
    ChallengeType,
    ContributionType,
    GoalStatus,
    NotificationSeverity,
    NotificationType,
    sql_enum_check,
)


class SavingsGoal(Base, TimestampMixin):
    """User savings goal tracked in exact integer paise."""

    __tablename__ = "savings_goals"
    __table_args__ = (
        CheckConstraint("length(trim(title)) >= 1", name="title_nonempty"),
        CheckConstraint("target_amount_paise > 0", name="target_positive"),
        CheckConstraint("current_amount_paise >= 0", name="current_nonneg"),
        CheckConstraint(sql_enum_check("status", GoalStatus), name="status_valid"),
        CheckConstraint("length(color_hex) = 7 AND substr(color_hex, 1, 1) = '#'", name="color_hex_valid"),
        Index("ix_savings_goals_user_status", "user_id", "status"),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    title: Mapped[str] = mapped_column(String(120), nullable=False)
    description: Mapped[str | None] = mapped_column(Text, nullable=True)
    target_amount_paise: Mapped[int] = mapped_column(Integer, nullable=False)
    current_amount_paise: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    target_date: Mapped[date | None] = mapped_column(Date, nullable=True)
    icon_key: Mapped[str] = mapped_column(String(40), nullable=False, default="savings")
    color_hex: Mapped[str] = mapped_column(String(7), nullable=False, default="#059669")
    status: Mapped[str] = mapped_column(String(16), nullable=False, default=GoalStatus.ACTIVE.value)

    contributions: Mapped[list[GoalContribution]] = relationship(
        back_populates="goal",
        cascade="all, delete-orphan",
    )


class GoalContribution(Base, TimestampMixin):
    """Deposit or withdrawal entry toward a savings goal."""

    __tablename__ = "goal_contributions"
    __table_args__ = (
        CheckConstraint("amount_paise > 0", name="amount_positive"),
        CheckConstraint(
            sql_enum_check("contribution_type", ContributionType),
            name="contribution_type_valid",
        ),
        Index("ix_goal_contributions_goal_date", "goal_id", "contribution_date"),
        Index("ix_goal_contributions_user_date", "user_id", "contribution_date"),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    goal_id: Mapped[int] = mapped_column(
        ForeignKey("savings_goals.id", ondelete="CASCADE"),
        nullable=False,
    )
    amount_paise: Mapped[int] = mapped_column(Integer, nullable=False)
    contribution_date: Mapped[date] = mapped_column(Date, nullable=False)
    contribution_type: Mapped[str] = mapped_column(
        String(16),
        nullable=False,
        default=ContributionType.DEPOSIT.value,
    )
    notes: Mapped[str | None] = mapped_column(Text, nullable=True)

    goal: Mapped[SavingsGoal] = relationship(back_populates="contributions")


class Notification(Base, TimestampMixin):
    """Persisted in-app alert/notification with optional dedup_key uniqueness."""

    __tablename__ = "notifications"
    __table_args__ = (
        UniqueConstraint("user_id", "dedup_key"),
        CheckConstraint("length(trim(title)) >= 1", name="title_nonempty"),
        CheckConstraint(sql_enum_check("notification_type", NotificationType), name="type_valid"),
        CheckConstraint(sql_enum_check("severity", NotificationSeverity), name="severity_valid"),
        Index("ix_notifications_user_read_created", "user_id", "is_read", "created_at"),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    notification_type: Mapped[str] = mapped_column(String(32), nullable=False)
    severity: Mapped[str] = mapped_column(String(16), nullable=False, default=NotificationSeverity.INFO.value)
    title: Mapped[str] = mapped_column(String(160), nullable=False)
    body: Mapped[str] = mapped_column(Text, nullable=False)
    dedup_key: Mapped[str | None] = mapped_column(String(120), nullable=True)
    related_entity_type: Mapped[str | None] = mapped_column(String(40), nullable=True)
    related_entity_id: Mapped[int | None] = mapped_column(Integer, nullable=True)
    is_read: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    read_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)


class Achievement(Base, TimestampMixin):
    """Per-user achievement progress derived from real financial activity."""

    __tablename__ = "achievements"
    __table_args__ = (
        UniqueConstraint("user_id", "code"),
        CheckConstraint("progress_current >= 0", name="progress_current_nonneg"),
        CheckConstraint("progress_target > 0", name="progress_target_positive"),
        CheckConstraint(sql_enum_check("badge_tier", BadgeTier), name="badge_tier_valid"),
        Index("ix_achievements_user_unlocked", "user_id", "is_unlocked"),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    code: Mapped[str] = mapped_column(String(64), nullable=False)
    title: Mapped[str] = mapped_column(String(120), nullable=False)
    description: Mapped[str] = mapped_column(Text, nullable=False)
    icon_key: Mapped[str] = mapped_column(String(40), nullable=False, default="emoji_events")
    badge_tier: Mapped[str] = mapped_column(String(16), nullable=False, default=BadgeTier.BRONZE.value)
    progress_current: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    progress_target: Mapped[int] = mapped_column(Integer, nullable=False, default=1)
    is_unlocked: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    unlocked_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)


class Challenge(Base, TimestampMixin):
    """Time-bounded spending or savings challenge for a user."""

    __tablename__ = "challenges"
    __table_args__ = (
        UniqueConstraint("user_id", "code", "start_date"),
        CheckConstraint(sql_enum_check("challenge_type", ChallengeType), name="challenge_type_valid"),
        CheckConstraint(sql_enum_check("status", ChallengeStatus), name="status_valid"),
        CheckConstraint("target_value > 0", name="target_positive"),
        CheckConstraint("current_value >= 0", name="current_nonneg"),
        CheckConstraint("reward_points >= 0", name="reward_points_nonneg"),
        CheckConstraint("end_date >= start_date", name="end_after_start"),
        Index("ix_challenges_user_status_end", "user_id", "status", "end_date"),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    code: Mapped[str] = mapped_column(String(64), nullable=False)
    title: Mapped[str] = mapped_column(String(120), nullable=False)
    description: Mapped[str] = mapped_column(Text, nullable=False)
    challenge_type: Mapped[str] = mapped_column(String(32), nullable=False)
    target_value: Mapped[int] = mapped_column(Integer, nullable=False)
    current_value: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    reward_points: Mapped[int] = mapped_column(Integer, nullable=False, default=50)
    start_date: Mapped[date] = mapped_column(Date, nullable=False)
    end_date: Mapped[date] = mapped_column(Date, nullable=False)
    status: Mapped[str] = mapped_column(String(16), nullable=False, default=ChallengeStatus.ACTIVE.value)
    completed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
