"""In-memory subscription store.

For production, replace with a real database (SQLite/Postgres). This simple
store keeps a single admin subscription (the dashboard has one user: admin).

Mirrors the kolibri-studio UserSubscription model pattern:
stripe_customer_id, stripe_subscription_id, plan, status, current_period_end.
"""
from __future__ import annotations

import time
from dataclasses import dataclass, field
from threading import Lock

from app.schemas.billing import Plan, PLAN_LIMITS


@dataclass
class Subscription:
    plan: Plan = Plan.FREE
    status: str = "inactive"
    stripe_customer_id: str | None = None
    stripe_subscription_id: str | None = None
    current_period_end: int | None = None

    @property
    def max_projects(self) -> int:
        return PLAN_LIMITS[self.plan]["max_projects"]

    @property
    def max_replicas(self) -> int:
        return PLAN_LIMITS[self.plan]["max_replicas"]

    @property
    def is_active(self) -> bool:
        return self.status in ("active", "trialing")


class SubscriptionStore:
    """Thread-safe in-memory subscription store."""

    def __init__(self) -> None:
        self._lock = Lock()
        self._subscription: Subscription = Subscription()

    def get(self) -> Subscription:
        with self._lock:
            return self._subscription

    def update(
        self,
        plan: Plan | None = None,
        status: str | None = None,
        stripe_customer_id: str | None = None,
        stripe_subscription_id: str | None = None,
        current_period_end: int | None = None,
    ) -> Subscription:
        with self._lock:
            if plan is not None:
                self._subscription.plan = plan
            if status is not None:
                self._subscription.status = status
            if stripe_customer_id is not None:
                self._subscription.stripe_customer_id = stripe_customer_id
            if stripe_subscription_id is not None:
                self._subscription.stripe_subscription_id = stripe_subscription_id
            if current_period_end is not None:
                self._subscription.current_period_end = current_period_end
            return self._subscription

    def downgrade_to_free(self) -> Subscription:
        return self.update(
            plan=Plan.FREE,
            status="canceled",
            current_period_end=None,
        )


# Singleton
_store = SubscriptionStore()


def get_subscription_store() -> SubscriptionStore:
    return _store
