"""Pydantic DTOs for the billing/stripe API."""
from __future__ import annotations

from enum import Enum
from typing import Any

from pydantic import BaseModel


class Plan(str, Enum):
    FREE = "free"
    PRO = "pro"
    ENTERPRISE = "enterprise"


class CheckoutRequest(BaseModel):
    plan: Plan
    success_url: str = ""
    cancel_url: str = ""


class CheckoutResponse(BaseModel):
    checkout_url: str
    session_id: str


class SubscriptionStatus(BaseModel):
    plan: Plan = Plan.FREE
    status: str = "inactive"  # active, trialing, past_due, canceled, inactive
    stripe_customer_id: str | None = None
    current_period_end: int | None = None  # Unix timestamp
    max_projects: int = 1
    max_replicas: int = 1


class PortalResponse(BaseModel):
    portal_url: str


class WebhookResult(BaseModel):
    received: bool = True
    event_type: str = ""
    processed: bool = False


# Plan limits
PLAN_LIMITS: dict[Plan, dict[str, int]] = {
    Plan.FREE: {"max_projects": 1, "max_replicas": 1},
    Plan.PRO: {"max_projects": 10, "max_replicas": 3},
    Plan.ENTERPRISE: {"max_projects": 999, "max_replicas": 10},
}
