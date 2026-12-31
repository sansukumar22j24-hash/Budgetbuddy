"""Stage 1 foundation tests: migrations, constraints, money, IST dates, security, health."""

from __future__ import annotations

import re
from datetime import date, timedelta
from decimal import Decimal

import pytest
from sqlalchemy import inspect
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.dates import (
    format_ddmmyyyy,
    get_week_bounds,
    parse_ddmmyyyy,
)
from app.core.money import (
    calculate_remaining_paise,
    calculate_utilization_percent,
    format_inr,
    paise_to_decimal,
    rupees_to_paise,
    split_paise_evenly,
)
from app.core.security import (
    TokenValidationError,
    create_access_token,
    decode_access_token,
    hash_password,
    verify_password,
)
from app.models import (
    Category,
    PaymentMethod,
    User,
    UserPreference,
    WeeklyBudget,
)

EXPECTED_TABLES = {
    "users",
    "user_preferences",
    "categories",
    "payment_methods",
    "weekly_budgets",
    "budget_envelopes",
    "recurring_expenses",
    "revoked_tokens",
    "expenses",
    "income",
    "split_expenses",
    "split_participants",
    "savings_goals",
    "goal_contributions",
    "notifications",
    "achievements",
    "challenges",
    "alembic_version",
}


def test_health_endpoint_live_sqlite(client):
    resp = client.get("/api/v1/health")
    assert resp.status_code == 200
    body = resp.json()
    assert body["status"] == "ok"
    assert body["currency"] == "INR"
    assert body["timezone"] == "Asia/Kolkata"
    assert body["date_format"] == "DD/MM/YYYY"
    assert re.fullmatch(r"\d{2}/\d{2}/\d{4}", body["server_date_ist"])
    assert body["server_datetime_ist"].endswith("IST")
    assert body["database"]["connected"] is True
    assert body["database"]["foreign_keys_enabled"] is True
    assert body["database"]["migration_revision"] is not None


def test_all_required_tables_created_by_alembic(migrated_engine):
    inspector = inspect(migrated_engine)
    actual_tables = set(inspector.get_table_names())
    missing = EXPECTED_TABLES - actual_tables
    assert not missing, f"Missing tables: {sorted(missing)}"


def test_duplicate_weekly_budget_blocked_by_db(db_session: Session):
    user = User(full_name="Aarav Sharma", email="aarav@example.com", password_hash="hashed")
    db_session.add(user)
    db_session.flush()

    wb1 = WeeklyBudget(
        user_id=user.id,
        week_start_date=date(2026, 12, 28),
        week_end_date=date(2027, 1, 3),
        week_start_day=0,
        limit_paise=500000,
    )
    wb2 = WeeklyBudget(
        user_id=user.id,
        week_start_date=date(2026, 12, 28),
        week_end_date=date(2027, 1, 3),
        week_start_day=0,
        limit_paise=600000,
    )
    db_session.add(wb1)
    db_session.flush()
    db_session.add(wb2)
    with pytest.raises(IntegrityError):
        db_session.flush()


def test_database_check_constraints_reject_invalid_values(db_session: Session):
    user = User(full_name="Meera Nair", email="meera@example.com", password_hash="hashed")
    db_session.add(user)
    db_session.flush()

    # Invalid week_start_day (7)
    bad_pref = UserPreference(user_id=user.id, week_start_day=7)
    db_session.add(bad_pref)
    with pytest.raises(IntegrityError):
        db_session.flush()
    db_session.rollback()

    # Re-create valid user & test non-digit last_four_digits
    user = User(full_name="Meera Nair", email="meera2@example.com", password_hash="hashed")
    db_session.add(user)
    db_session.flush()
    bad_pm = PaymentMethod(
        user_id=user.id,
        name="Card",
        method_type="debit_card",
        last_four_digits="12ab",
    )
    db_session.add(bad_pm)
    with pytest.raises(IntegrityError):
        db_session.flush()
    db_session.rollback()

    # Test category color hex constraint
    user = User(full_name="Rohan Verma", email="rohan@example.com", password_hash="hashed")
    db_session.add(user)
    db_session.flush()
    bad_cat = Category(user_id=user.id, name="Food", kind="expense", color_hex="teal")
    db_session.add(bad_cat)
    with pytest.raises(IntegrityError):
        db_session.flush()


def test_money_precision_and_spec_example():
    limit = rupees_to_paise("5000")
    spent = rupees_to_paise(Decimal("2850.00"))
    remaining = calculate_remaining_paise(limit, spent)
    utilization = calculate_utilization_percent(spent, limit)

    assert limit == 500000
    assert spent == 285000
    assert remaining == 215000
    assert utilization == Decimal("57.00")
    assert format_inr(limit) == "₹5,000"
    assert format_inr(spent) == "₹2,850"
    assert format_inr(remaining) == "₹2,150"
    assert format_inr(123456750) == "₹12,34,567.50"
    assert format_inr(-25000) == "-₹250"
    assert paise_to_decimal(rupees_to_paise("0.10") + rupees_to_paise("0.20")) == Decimal("0.30")

    # Floats and bools are strictly rejected
    with pytest.raises(TypeError):
        rupees_to_paise(10.5)  # type: ignore[arg-type]
    with pytest.raises(TypeError):
        rupees_to_paise(True)  # type: ignore[arg-type]

    # Split distributes remainder paise cleanly without loss
    shares = split_paise_evenly(10000, 3)
    assert shares == [3334, 3333, 3333]
    assert sum(shares) == 10000


def test_week_bounds_across_month_year_and_leap_boundaries():
    # Year boundary (default Monday=0): Thu 31/12/2026 & Fri 01/01/2027 share same week
    assert get_week_bounds(date(2026, 12, 31), 0) == (date(2026, 12, 28), date(2027, 1, 3))
    assert get_week_bounds(date(2027, 1, 1), 0) == (date(2026, 12, 28), date(2027, 1, 3))
    assert get_week_bounds(date(2027, 1, 4), 0) == (date(2027, 1, 4), date(2027, 1, 10))

    # Month boundary
    assert get_week_bounds(date(2026, 1, 31), 0) == (date(2026, 1, 26), date(2026, 2, 1))

    # Leap year boundary
    assert get_week_bounds(date(2024, 2, 29), 0) == (date(2024, 2, 26), date(2024, 3, 3))

    # Custom week start day: Sunday=6
    assert get_week_bounds(date(2027, 1, 2), 6) == (date(2026, 12, 27), date(2027, 1, 2))
    assert get_week_bounds(date(2027, 1, 3), 6) == (date(2027, 1, 3), date(2027, 1, 9))

    # DD/MM/YYYY formatting & parsing
    assert format_ddmmyyyy(date(2026, 12, 31)) == "31/12/2026"
    assert parse_ddmmyyyy("31/12/2026") == date(2026, 12, 31)


def test_bcrypt_and_jwt_roundtrip_and_expiry(test_settings: Settings):
    pw_hash = hash_password("SpendWise#2026!")
    assert pw_hash != "SpendWise#2026!"
    assert verify_password("SpendWise#2026!", pw_hash) is True
    assert verify_password("wrong-password", pw_hash) is False

    token = create_access_token(42, settings=test_settings)
    payload = decode_access_token(token, settings=test_settings)
    assert payload["sub"] == "42"
    assert payload["type"] == "access"

    expired = create_access_token(
        42,
        settings=test_settings,
        expires_delta=timedelta(seconds=-5),
    )
    with pytest.raises(TokenValidationError):
        decode_access_token(expired, settings=test_settings)
