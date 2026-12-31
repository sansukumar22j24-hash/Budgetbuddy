"""Core financial ORM models: categories, payment methods, budgets, expenses, income, splits."""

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
    BudgetStatus,
    CategoryKind,
    PaymentMethodType,
    RecurrenceFrequency,
    SplitMethod,
    SplitStatus,
    sql_enum_check,
)


class Category(Base, TimestampMixin):
    """User-owned expense or income category (supports default and custom categories)."""

    __tablename__ = "categories"
    __table_args__ = (
        UniqueConstraint("user_id", "name", "kind"),
        CheckConstraint("length(trim(name)) >= 1", name="name_nonempty"),
        CheckConstraint(sql_enum_check("kind", CategoryKind), name="kind_valid"),
        CheckConstraint("length(color_hex) = 7 AND substr(color_hex, 1, 1) = '#'", name="color_hex_valid"),
        Index("ix_categories_user_kind_archived", "user_id", "kind", "is_archived"),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    name: Mapped[str] = mapped_column(String(60), nullable=False)
    kind: Mapped[str] = mapped_column(String(16), nullable=False, default=CategoryKind.EXPENSE.value)
    icon_key: Mapped[str] = mapped_column(String(40), nullable=False, default="category")
    color_hex: Mapped[str] = mapped_column(String(7), nullable=False, default="#0F766E")
    is_default: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    is_archived: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    sort_order: Mapped[int] = mapped_column(Integer, nullable=False, default=0)


class PaymentMethod(Base, TimestampMixin):
    """Non-sensitive payment method label (never stores UPI PIN, CVV, or bank passwords)."""

    __tablename__ = "payment_methods"
    __table_args__ = (
        UniqueConstraint("user_id", "name"),
        CheckConstraint("length(trim(name)) >= 1", name="name_nonempty"),
        CheckConstraint(sql_enum_check("method_type", PaymentMethodType), name="method_type_valid"),
        CheckConstraint(
            "last_four_digits IS NULL OR (length(last_four_digits) = 4 AND last_four_digits GLOB '[0-9][0-9][0-9][0-9]')",
            name="last_four_digits_valid",
        ),
        Index("ix_payment_methods_user_archived", "user_id", "is_archived"),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    name: Mapped[str] = mapped_column(String(60), nullable=False)
    method_type: Mapped[str] = mapped_column(String(24), nullable=False)
    provider_label: Mapped[str | None] = mapped_column(String(60), nullable=True)
    last_four_digits: Mapped[str | None] = mapped_column(String(4), nullable=True)
    is_default: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    is_archived: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)


class WeeklyBudget(Base, TimestampMixin):
    """Weekly spending limit window. Prevents duplicates via UNIQUE(user_id, week_start_date)."""

    __tablename__ = "weekly_budgets"
    __table_args__ = (
        UniqueConstraint("user_id", "week_start_date"),
        CheckConstraint("week_end_date > week_start_date", name="week_end_after_start"),
        CheckConstraint("week_start_day >= 0 AND week_start_day <= 6", name="week_start_day_range"),
        CheckConstraint("limit_paise > 0", name="limit_positive"),
        CheckConstraint("total_spent_paise >= 0", name="total_spent_nonneg"),
        CheckConstraint(sql_enum_check("status", BudgetStatus), name="status_valid"),
        Index("ix_weekly_budgets_user_status_start", "user_id", "status", "week_start_date"),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    week_start_date: Mapped[date] = mapped_column(Date, nullable=False)
    week_end_date: Mapped[date] = mapped_column(Date, nullable=False)
    week_start_day: Mapped[int] = mapped_column(Integer, nullable=False, default=0)

    # All monetary columns stored as exact integer paise (1 INR = 100 paise)
    limit_paise: Mapped[int] = mapped_column(Integer, nullable=False)
    total_spent_paise: Mapped[int] = mapped_column(Integer, nullable=False, default=0)

    alert_50_triggered: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    alert_75_triggered: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    alert_90_triggered: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    alert_100_triggered: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)

    status: Mapped[str] = mapped_column(String(16), nullable=False, default=BudgetStatus.ACTIVE.value)
    notes: Mapped[str | None] = mapped_column(Text, nullable=True)

    envelopes: Mapped[list[BudgetEnvelope]] = relationship(
        back_populates="weekly_budget",
        cascade="all, delete-orphan",
    )


class BudgetEnvelope(Base, TimestampMixin):
    """Category allocation within a specific weekly budget."""

    __tablename__ = "budget_envelopes"
    __table_args__ = (
        UniqueConstraint("weekly_budget_id", "category_id"),
        CheckConstraint("allocated_paise >= 0", name="allocated_nonneg"),
        Index("ix_budget_envelopes_user_week", "user_id", "weekly_budget_id"),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    weekly_budget_id: Mapped[int] = mapped_column(
        ForeignKey("weekly_budgets.id", ondelete="CASCADE"),
        nullable=False,
    )
    category_id: Mapped[int] = mapped_column(
        ForeignKey("categories.id", ondelete="RESTRICT"),
        nullable=False,
    )
    allocated_paise: Mapped[int] = mapped_column(Integer, nullable=False)

    weekly_budget: Mapped[WeeklyBudget] = relationship(back_populates="envelopes")


class RecurringExpense(Base, TimestampMixin):
    """Scheduled recurring expense template."""

    __tablename__ = "recurring_expenses"
    __table_args__ = (
        CheckConstraint("length(trim(title)) >= 1", name="title_nonempty"),
        CheckConstraint("amount_paise > 0", name="amount_positive"),
        CheckConstraint(sql_enum_check("frequency", RecurrenceFrequency), name="frequency_valid"),
        CheckConstraint("interval_count >= 1", name="interval_positive"),
        CheckConstraint("end_date IS NULL OR end_date >= start_date", name="end_after_start"),
        Index("ix_recurring_expenses_user_active_due", "user_id", "is_active", "next_due_date"),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    category_id: Mapped[int] = mapped_column(
        ForeignKey("categories.id", ondelete="RESTRICT"),
        nullable=False,
    )
    payment_method_id: Mapped[int | None] = mapped_column(
        ForeignKey("payment_methods.id", ondelete="SET NULL"),
        nullable=True,
    )

    title: Mapped[str] = mapped_column(String(120), nullable=False)
    amount_paise: Mapped[int] = mapped_column(Integer, nullable=False)
    frequency: Mapped[str] = mapped_column(String(16), nullable=False)
    interval_count: Mapped[int] = mapped_column(Integer, nullable=False, default=1)
    start_date: Mapped[date] = mapped_column(Date, nullable=False)
    next_due_date: Mapped[date] = mapped_column(Date, nullable=False)
    end_date: Mapped[date | None] = mapped_column(Date, nullable=True)
    last_generated_date: Mapped[date | None] = mapped_column(Date, nullable=True)
    auto_create_expense: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    is_active: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)
    notes: Mapped[str | None] = mapped_column(Text, nullable=True)


class Expense(Base, TimestampMixin):
    """Historical expense record preserved permanently across weekly budget resets."""

    __tablename__ = "expenses"
    __table_args__ = (
        CheckConstraint("length(trim(title)) >= 1", name="title_nonempty"),
        CheckConstraint("amount_paise > 0", name="amount_positive"),
        Index("ix_expenses_user_date", "user_id", "expense_date"),
        Index("ix_expenses_user_week", "user_id", "weekly_budget_id"),
        Index("ix_expenses_user_category_date", "user_id", "category_id", "expense_date"),
        Index("ix_expenses_user_payment_method", "user_id", "payment_method_id"),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    weekly_budget_id: Mapped[int | None] = mapped_column(
        ForeignKey("weekly_budgets.id", ondelete="SET NULL"),
        nullable=True,
    )
    category_id: Mapped[int] = mapped_column(
        ForeignKey("categories.id", ondelete="RESTRICT"),
        nullable=False,
    )
    payment_method_id: Mapped[int | None] = mapped_column(
        ForeignKey("payment_methods.id", ondelete="SET NULL"),
        nullable=True,
    )
    recurring_expense_id: Mapped[int | None] = mapped_column(
        ForeignKey("recurring_expenses.id", ondelete="SET NULL"),
        nullable=True,
    )

    title: Mapped[str] = mapped_column(String(120), nullable=False)
    amount_paise: Mapped[int] = mapped_column(Integer, nullable=False)
    expense_date: Mapped[date] = mapped_column(Date, nullable=False)
    merchant: Mapped[str | None] = mapped_column(String(120), nullable=True)
    notes: Mapped[str | None] = mapped_column(Text, nullable=True)
    is_split: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    is_high_expense: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)

    split_detail: Mapped[SplitExpense | None] = relationship(
        back_populates="expense",
        uselist=False,
        cascade="all, delete-orphan",
    )


class Income(Base, TimestampMixin):
    """Income transaction record stored in exact integer paise."""

    __tablename__ = "income"
    __table_args__ = (
        CheckConstraint("length(trim(source_title)) >= 1", name="source_title_nonempty"),
        CheckConstraint("amount_paise > 0", name="amount_positive"),
        Index("ix_income_user_date", "user_id", "income_date"),
        Index("ix_income_user_category_date", "user_id", "category_id", "income_date"),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    category_id: Mapped[int | None] = mapped_column(
        ForeignKey("categories.id", ondelete="RESTRICT"),
        nullable=True,
    )
    payment_method_id: Mapped[int | None] = mapped_column(
        ForeignKey("payment_methods.id", ondelete="SET NULL"),
        nullable=True,
    )

    source_title: Mapped[str] = mapped_column(String(120), nullable=False)
    amount_paise: Mapped[int] = mapped_column(Integer, nullable=False)
    income_date: Mapped[date] = mapped_column(Date, nullable=False)
    notes: Mapped[str | None] = mapped_column(Text, nullable=True)
    is_recurring: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)


class SplitExpense(Base, TimestampMixin):
    """Metadata for a shared expense linked 1-to-1 with an expense record."""

    __tablename__ = "split_expenses"
    __table_args__ = (
        UniqueConstraint("expense_id"),
        CheckConstraint("total_amount_paise > 0", name="total_positive"),
        CheckConstraint("user_share_paise >= 0", name="user_share_nonneg"),
        CheckConstraint("user_share_paise <= total_amount_paise", name="user_share_lte_total"),
        CheckConstraint(sql_enum_check("split_method", SplitMethod), name="split_method_valid"),
        CheckConstraint(sql_enum_check("status", SplitStatus), name="status_valid"),
        Index("ix_split_expenses_user_status", "user_id", "status"),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    expense_id: Mapped[int] = mapped_column(
        ForeignKey("expenses.id", ondelete="CASCADE"),
        nullable=False,
    )
    total_amount_paise: Mapped[int] = mapped_column(Integer, nullable=False)
    user_share_paise: Mapped[int] = mapped_column(Integer, nullable=False)
    split_method: Mapped[str] = mapped_column(String(16), nullable=False, default=SplitMethod.EQUAL.value)
    status: Mapped[str] = mapped_column(String(24), nullable=False, default=SplitStatus.PENDING.value)
    notes: Mapped[str | None] = mapped_column(Text, nullable=True)

    expense: Mapped[Expense] = relationship(back_populates="split_detail")
    participants: Mapped[list[SplitParticipant]] = relationship(
        back_populates="split_expense",
        cascade="all, delete-orphan",
    )


class SplitParticipant(Base, TimestampMixin):
    """Individual participant share for a split expense."""

    __tablename__ = "split_participants"
    __table_args__ = (
        UniqueConstraint("split_expense_id", "participant_name"),
        CheckConstraint("length(trim(participant_name)) >= 1", name="participant_name_nonempty"),
        CheckConstraint("share_paise >= 0", name="share_nonneg"),
        Index("ix_split_participants_user_settled", "user_id", "is_settled"),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    split_expense_id: Mapped[int] = mapped_column(
        ForeignKey("split_expenses.id", ondelete="CASCADE"),
        nullable=False,
    )
    participant_name: Mapped[str] = mapped_column(String(100), nullable=False)
    participant_contact: Mapped[str | None] = mapped_column(String(120), nullable=True)
    share_paise: Mapped[int] = mapped_column(Integer, nullable=False)
    is_settled: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    settled_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)

    split_expense: Mapped[SplitExpense] = relationship(back_populates="participants")
