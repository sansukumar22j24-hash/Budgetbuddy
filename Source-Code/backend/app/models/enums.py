"""Domain enumerations shared across ORM models and Pydantic schemas."""

from __future__ import annotations

from enum import StrEnum


class ThemeMode(StrEnum):
    SYSTEM = "system"
    LIGHT = "light"
    DARK = "dark"


class CategoryKind(StrEnum):
    EXPENSE = "expense"
    INCOME = "income"


class PaymentMethodType(StrEnum):
    UPI = "upi"
    CASH = "cash"
    DEBIT_CARD = "debit_card"
    CREDIT_CARD = "credit_card"
    BANK_TRANSFER = "bank_transfer"
    WALLET = "wallet"
    OTHER = "other"


class BudgetStatus(StrEnum):
    ACTIVE = "active"
    CLOSED = "closed"


class RecurrenceFrequency(StrEnum):
    DAILY = "daily"
    WEEKLY = "weekly"
    BIWEEKLY = "biweekly"
    MONTHLY = "monthly"
    YEARLY = "yearly"


class SplitMethod(StrEnum):
    EQUAL = "equal"
    EXACT = "exact"
    PERCENTAGE = "percentage"


class SplitStatus(StrEnum):
    PENDING = "pending"
    PARTIALLY_SETTLED = "partially_settled"
    SETTLED = "settled"


class GoalStatus(StrEnum):
    ACTIVE = "active"
    COMPLETED = "completed"
    PAUSED = "paused"
    CANCELLED = "cancelled"


class ContributionType(StrEnum):
    DEPOSIT = "deposit"
    WITHDRAWAL = "withdrawal"


class NotificationType(StrEnum):
    BUDGET_THRESHOLD = "budget_threshold"
    HIGH_EXPENSE = "high_expense"
    RECURRING_UPCOMING = "recurring_upcoming"
    WEEKLY_RESET = "weekly_reset"
    UNUSUAL_SPENDING = "unusual_spending"
    ACHIEVEMENT = "achievement"
    CHALLENGE = "challenge"
    GOAL_MILESTONE = "goal_milestone"
    SYSTEM = "system"


class NotificationSeverity(StrEnum):
    INFO = "info"
    WARNING = "warning"
    CRITICAL = "critical"
    SUCCESS = "success"


class BadgeTier(StrEnum):
    BRONZE = "bronze"
    SILVER = "silver"
    GOLD = "gold"
    PLATINUM = "platinum"


class ChallengeType(StrEnum):
    UNDER_BUDGET = "under_budget"
    NO_SPEND_DAY = "no_spend_day"
    CATEGORY_CAP = "category_cap"
    SAVINGS_STREAK = "savings_streak"
    TRACKING_STREAK = "tracking_streak"


class ChallengeStatus(StrEnum):
    ACTIVE = "active"
    COMPLETED = "completed"
    FAILED = "failed"
    SKIPPED = "skipped"


def sql_enum_check(column: str, enum_cls: type[StrEnum]) -> str:
    """Return a SQLite-safe CHECK expression for a StrEnum column."""
    values = ", ".join(f"'{member.value}'" for member in enum_cls)
    return f"{column} IN ({values})"
