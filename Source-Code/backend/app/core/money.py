"""Exact monetary utilities using integer paise and Decimal (zero floats)."""

from __future__ import annotations

from decimal import ROUND_HALF_UP, Decimal, InvalidOperation

PAISE_PER_RUPEE = 100
_TWO_DP = Decimal("0.01")
_HUNDRED = Decimal(100)


def rupees_to_paise(amount: int | str | Decimal, *, allow_negative: bool = False) -> int:
    """Convert an INR amount to exact integer paise.

    Explicitly rejects float and bool inputs so binary floating-point rounding
    errors can never enter financial calculations.
    """
    if isinstance(amount, bool):
        raise TypeError("Boolean values are not valid monetary amounts.")
    if isinstance(amount, float):
        raise TypeError("Floating-point values are forbidden for money; pass Decimal, int, or str.")

    if isinstance(amount, int):
        dec = Decimal(amount)
    elif isinstance(amount, Decimal):
        dec = amount
    elif isinstance(amount, str):
        cleaned = amount.strip().replace(",", "").replace("₹", "").strip()
        if not cleaned:
            raise ValueError("Monetary amount string cannot be empty.")
        try:
            dec = Decimal(cleaned)
        except InvalidOperation as exc:
            raise ValueError(f"Invalid monetary amount: {amount!r}") from exc
    else:
        raise TypeError(f"Unsupported monetary amount type: {type(amount).__name__}")

    if not dec.is_finite():
        raise ValueError("Monetary amount must be finite.")

    scaled = dec * _HUNDRED
    if scaled != scaled.to_integral_value():
        raise ValueError("INR amounts support at most 2 decimal places (paise precision).")

    paise = int(scaled.quantize(Decimal(1), rounding=ROUND_HALF_UP))
    if not allow_negative and paise < 0:
        raise ValueError("Monetary amount cannot be negative.")
    return paise


def paise_to_decimal(paise: int) -> Decimal:
    """Convert integer paise to a quantized Decimal rupee value (2 decimal places)."""
    if isinstance(paise, bool) or not isinstance(paise, int):
        raise TypeError("paise must be an int.")
    return (Decimal(paise) / _HUNDRED).quantize(_TWO_DP, rounding=ROUND_HALF_UP)


def calculate_remaining_paise(limit_paise: int, spent_paise: int) -> int:
    """Return remaining budget balance in paise (negative when overspent)."""
    return int(limit_paise) - int(spent_paise)


def calculate_utilization_percent(spent_paise: int, limit_paise: int) -> Decimal:
    """Return budget utilization percentage rounded to 2 decimal places."""
    if isinstance(spent_paise, bool) or isinstance(limit_paise, bool):
        raise TypeError("paise values must be ints.")
    if limit_paise <= 0:
        return Decimal("0.00")
    raw = (Decimal(spent_paise) * _HUNDRED) / Decimal(limit_paise)
    return raw.quantize(_TWO_DP, rounding=ROUND_HALF_UP)


def split_paise_evenly(total_paise: int, parts: int) -> list[int]:
    """Split integer paise across `parts` without losing a single paisa.

    Any remainder paise are distributed +1 paisa each to the first `remainder` shares.
    """
    if isinstance(total_paise, bool) or isinstance(parts, bool):
        raise TypeError("Arguments must be ints.")
    if total_paise < 0:
        raise ValueError("total_paise cannot be negative.")
    if parts <= 0:
        raise ValueError("parts must be at least 1.")
    base, remainder = divmod(total_paise, parts)
    return [base + (1 if idx < remainder else 0) for idx in range(parts)]


def _format_indian_integer(value: int) -> str:
    """Format non-negative integer using Indian numbering groups (e.g., 12,34,567)."""
    digits = str(abs(value))
    if len(digits) <= 3:
        return digits
    last_three = digits[-3:]
    rest = digits[:-3]
    groups: list[str] = []
    while len(rest) > 2:
        groups.append(rest[-2:])
        rest = rest[:-2]
    if rest:
        groups.append(rest)
    return f"{','.join(reversed(groups))},{last_three}"


def format_inr(paise: int, *, include_decimals: bool | None = None) -> str:
    """Format integer paise as an Indian Rupee string using en_IN grouping.

    When `include_decimals` is None, decimals are shown only if paise % 100 != 0.
    """
    if isinstance(paise, bool) or not isinstance(paise, int):
        raise TypeError("paise must be an int.")
    sign = "-" if paise < 0 else ""
    abs_paise = abs(paise)
    rupees, rem_paise = divmod(abs_paise, PAISE_PER_RUPEE)
    formatted_rupees = _format_indian_integer(rupees)
    show_decimals = (rem_paise != 0) if include_decimals is None else include_decimals
    if show_decimals:
        return f"{sign}₹{formatted_rupees}.{rem_paise:02d}"
    return f"{sign}₹{formatted_rupees}"
