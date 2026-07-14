"""HTTP Basic Auth middleware for the admin dashboard.

Uses bcrypt-verified credentials from config. When admin_password_hash is
empty (dev mode), auth is bypassed. In production, every request requires
valid credentials — the browser handles the prompt natively.
"""
from __future__ import annotations

import base64
import secrets

import bcrypt
from fastapi import Request
from fastapi.responses import JSONResponse

from app.config import get_settings


async def auth_middleware(request: Request, call_next):
    """Enforce HTTP Basic Auth on all routes except /health (which needs to
    respond to kubelet probes without credentials)."""
    settings = get_settings()

    # Bypass auth in dev mode (no hash configured) — local dev convenience
    if not settings.admin_password_hash:
        return await call_next(request)

    # /health is exempt — kubelet liveness/readiness probes don't send credentials
    if request.url.path == "/health":
        return await call_next(request)

    # Stripe webhook is exempt — verified via HMAC signature, not Basic Auth
    if request.url.path == "/api/v1/billing/webhook" and request.method == "POST":
        return await call_next(request)

    # Check for Authorization header
    auth_header = request.headers.get("Authorization")
    if not auth_header or not auth_header.startswith("Basic "):
        return _unauthorized()

    try:
        # Decode "Basic <base64(user:pass)>"
        encoded = auth_header[6:]  # strip "Basic "
        decoded = base64.b64decode(encoded).decode("utf-8")
        username, password = decoded.split(":", 1)
    except Exception:
        return _unauthorized()

    # Verify credentials
    if not _verify(username, password, settings):
        return _unauthorized()

    return await call_next(request)


def _verify(username: str, password: str, settings) -> bool:
    """Constant-time username check + bcrypt password verification."""
    # Username check (constant-time)
    if not secrets.compare_digest(username, settings.admin_username):
        return False

    # Password check (bcrypt is inherently constant-time)
    try:
        return bcrypt.checkpw(
            password.encode("utf-8"),
            settings.admin_password_hash.encode("utf-8"),
        )
    except Exception:
        return False


def _unauthorized() -> JSONResponse:
    """Return 401 with WWW-Authenticate header — triggers the browser's
    native Basic Auth prompt."""
    return JSONResponse(
        status_code=401,
        content={"detail": "Authentication required"},
        headers={"WWW-Authenticate": 'Basic realm="SaaS Admin Dashboard"'},
    )
