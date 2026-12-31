"""Comprehensive tests for SpendWise authentication, JWT security, and logout."""

from __future__ import annotations

import re
from datetime import timedelta

from sqlalchemy import select
from sqlalchemy.orm import Session, sessionmaker

from app.core.config import Settings
from app.core.security import create_access_token, verify_password
from app.models import RevokedToken, User


def _register(client, name="Aarav Sharma", email="aarav@example.com", password="Password123"):
    return client.post(
        "/api/v1/auth/register",
        json={"full_name": name, "email": email, "password": password},
    )


def test_register_creates_user_with_bcrypt_and_preferences(client, db_session: Session):
    resp = _register(
        client,
        name="  Aarav   Sharma  ",
        email="  AARAV@Example.COM ",
        password="Password123",
    )
    assert resp.status_code == 201
    data = resp.json()
    assert data["token_type"] == "bearer"
    assert data["expires_in_seconds"] == 3600
    assert data["access_token"]
    user = data["user"]
    assert user["full_name"] == "Aarav Sharma"
    assert user["email"] == "aarav@example.com"
    assert "password_hash" not in user
    assert "password" not in user
    assert re.fullmatch(r"\d{2}/\d{2}/\d{4}", user["created_at_ist"])
    assert user["preferences"]["currency"] == "INR"
    assert user["preferences"]["timezone"] == "Asia/Kolkata"
    assert user["preferences"]["date_format"] == "DD/MM/YYYY"
    assert user["preferences"]["week_start_day"] == 0
    assert user["preferences"]["default_weekly_limit_paise"] == 500000

    db_user = db_session.scalar(select(User).where(User.email == "aarav@example.com"))
    assert db_user is not None
    assert db_user.password_hash != "Password123"
    assert db_user.password_hash.startswith("$2b$")
    assert verify_password("Password123", db_user.password_hash) is True


def test_duplicate_email_registration_rejected_case_insensitive(client):
    first = _register(client, email="priya@example.com")
    assert first.status_code == 201

    duplicate = _register(client, name="Priya Duplicate", email="PRIYA@EXAMPLE.COM")
    assert duplicate.status_code == 409
    assert duplicate.json()["error"]["message"] == "An account with this email already exists."


def test_register_validation_errors(client):
    # Invalid email
    assert _register(client, email="not-an-email").status_code == 422
    # Short password
    assert _register(client, password="Ab1").status_code == 422
    # Missing number in password
    assert _register(client, password="OnlyLettersHere").status_code == 422
    # Missing letter in password
    assert _register(client, password="123456789").status_code == 422
    # Short name
    assert _register(client, name="A").status_code == 422


def test_login_valid_and_invalid_credentials(client, db_session: Session):
    _register(client, email="meera@example.com", password="SafePass42")

    # Valid login
    ok = client.post(
        "/api/v1/auth/login",
        json={"email": "  MEERA@Example.com ", "password": "SafePass42"},
    )
    assert ok.status_code == 200
    body = ok.json()
    assert body["access_token"]
    assert body["user"]["email"] == "meera@example.com"

    # Wrong password
    wrong_pw = client.post(
        "/api/v1/auth/login",
        json={"email": "meera@example.com", "password": "WrongPassword1"},
    )
    assert wrong_pw.status_code == 401
    assert wrong_pw.json()["error"]["message"] == "Invalid email or password."

    # Unknown email returns identical generic message
    unknown = client.post(
        "/api/v1/auth/login",
        json={"email": "ghost@example.com", "password": "WrongPassword1"},
    )
    assert unknown.status_code == 401
    assert unknown.json()["error"]["message"] == "Invalid email or password."

    # Inactive user rejected
    user = db_session.scalar(select(User).where(User.email == "meera@example.com"))
    assert user is not None
    user.is_active = False
    db_session.commit()

    inactive = client.post(
        "/api/v1/auth/login",
        json={"email": "meera@example.com", "password": "SafePass42"},
    )
    assert inactive.status_code == 403


def test_protected_endpoint_requires_valid_unexpired_token(client, test_settings: Settings):
    # Missing header
    assert client.get("/api/v1/auth/me").status_code == 401
    # Malformed token
    assert (
        client.get(
            "/api/v1/auth/me",
            headers={"Authorization": "Bearer not-a-real-jwt"},
        ).status_code
        == 401
    )

    reg = _register(client, email="rohan@example.com")
    assert reg.status_code == 201
    token = reg.json()["access_token"]
    user_id = reg.json()["user"]["id"]

    # Valid token returns owning user
    me = client.get("/api/v1/auth/me", headers={"Authorization": f"Bearer {token}"})
    assert me.status_code == 200
    assert me.json()["email"] == "rohan@example.com"

    # Expired token rejected
    expired = create_access_token(
        user_id,
        settings=test_settings,
        expires_delta=timedelta(seconds=-10),
    )
    exp_resp = client.get("/api/v1/auth/me", headers={"Authorization": f"Bearer {expired}"})
    assert exp_resp.status_code == 401


def test_logout_revokes_token_and_relogin_works(client, migrated_engine):
    reg = _register(client, email="kavya@example.com", password="KavyaPass99")
    token = reg.json()["access_token"]
    headers = {"Authorization": f"Bearer {token}"}

    # Accessible before logout
    assert client.get("/api/v1/auth/me", headers=headers).status_code == 200

    # Logout revokes JWT server-side
    out = client.post("/api/v1/auth/logout", headers=headers)
    assert out.status_code == 200
    assert out.json()["message"] == "Logged out successfully."

    # Old token is permanently rejected
    after = client.get("/api/v1/auth/me", headers=headers)
    assert after.status_code == 401
    assert "logged out" in after.json()["error"]["message"].lower()

    # Verify persistence in a brand-new SQLAlchemy session
    fresh_session = sessionmaker(bind=migrated_engine)()
    try:
        revoked_rows = fresh_session.scalars(select(RevokedToken)).all()
        assert len(revoked_rows) == 1
    finally:
        fresh_session.close()

    # Re-login issues a brand-new active token
    relogin = client.post(
        "/api/v1/auth/login",
        json={"email": "kavya@example.com", "password": "KavyaPass99"},
    )
    assert relogin.status_code == 200
    new_token = relogin.json()["access_token"]
    assert new_token != token
    assert (
        client.get("/api/v1/auth/me", headers={"Authorization": f"Bearer {new_token}"}).status_code
        == 200
    )


def test_user_isolation_across_two_accounts(client):
    tok1 = _register(client, name="User One", email="one@example.com").json()["access_token"]
    tok2 = _register(client, name="User Two", email="two@example.com").json()["access_token"]

    me1 = client.get("/api/v1/auth/me", headers={"Authorization": f"Bearer {tok1}"}).json()
    me2 = client.get("/api/v1/auth/me", headers={"Authorization": f"Bearer {tok2}"}).json()
    assert me1["email"] == "one@example.com"
    assert me2["email"] == "two@example.com"
    assert me1["id"] != me2["id"]
