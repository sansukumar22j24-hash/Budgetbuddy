"""Timezone-safe date utilities for Asia/Kolkata (IST) and DD/MM/YYYY."""

from __future__ import annotations

from datetime import date, datetime, timedelta, timezone
from zoneinfo import ZoneInfo

IST = ZoneInfo("Asia/Kolkata")
DATE_FORMAT_STR = "%d/%m/%Y"
DATETIME_FORMAT_STR = "%d/%m/%Y %H:%M:%S"

# Python weekday() convention: Monday=0 .. Sunday=6
WEEKDAY_NAMES = (
    "Monday",
    "Tuesday",
    "Wednesday",
    "Thursday",
    "Friday",
    "Saturday",
    "Sunday",
)


def now_utc() -> datetime:
    """Return timezone-aware current UTC datetime for database audit columns."""
    return datetime.now(timezone.utc)


def now_ist() -> datetime:
    """Return timezone-aware current datetime in Asia/Kolkata."""
    return datetime.now(IST)


def today_ist() -> date:
    """Return current calendar date in Asia/Kolkata."""
    return now_ist().date()


def to_ist(dt: datetime) -> datetime:
    """Convert any datetime (naive treated as UTC) to Asia/Kolkata."""
    if dt.tzinfo is None:
        dt = dt.replace(tzinfo=timezone.utc)
    return dt.astimezone(IST)


def format_ddmmyyyy(value: date | datetime) -> str:
    """Format a date or datetime as DD/MM/YYYY (converting datetimes to IST)."""
    if isinstance(value, datetime):
        return to_ist(value).strftime(DATE_FORMAT_STR)
    return value.strftime(DATE_FORMAT_STR)


def format_ist_datetime(value: datetime) -> str:
    """Format a datetime as DD/MM/YYYY HH:MM:SS IST."""
    return f"{to_ist(value).strftime(DATETIME_FORMAT_STR)} IST"


def parse_ddmmyyyy(value: str) -> date:
    """Strictly parse a DD/MM/YYYY string into a date."""
    return datetime.strptime(value.strip(), DATE_FORMAT_STR).replace(tzinfo=IST).date()


def validate_week_start_day(week_start_day: int) -> int:
    """Validate Python weekday index (0=Monday .. 6=Sunday)."""
    if isinstance(week_start_day, bool) or not isinstance(week_start_day, int):
        raise TypeError("week_start_day must be an integer between 0 (Monday) and 6 (Sunday).")
    if week_start_day < 0 or week_start_day > 6:
        raise ValueError("week_start_day must be between 0 (Monday) and 6 (Sunday).")
    return week_start_day


def get_week_bounds(target_date: date, week_start_day: int = 0) -> tuple[date, date]:
    """Return inclusive (week_start_date, week_end_date) spanning exactly 7 days.

    Works accurately across month, year, and leap-year boundaries for any
    custom week start day (0=Monday .. 6=Sunday).
    """
    start_day = validate_week_start_day(week_start_day)
    days_since_start = (target_date.weekday() - start_day) % 7
    week_start = target_date - timedelta(days=days_since_start)
    week_end = week_start + timedelta(days=6)
    return week_start, week_end


def format_week_range(week_start: date, week_end: date) -> str:
    """Return human-readable DD/MM/YYYY - DD/MM/YYYY range string."""
    return f"{format_ddmmyyyy(week_start)} - {format_ddmmyyyy(week_end)}"
