"""Stripe service — checkout sessions, customer portal, webhook verification.

Uses the async stripe.StripeClient pattern from event-management-system-.
Card data never touches the server (PCI DSS SAQ-A) — all checkout is
Stripe-hosted.
"""
from __future__ import annotations

import logging
from typing import Any

import stripe

from app.config import Settings, get_settings

logger = logging.getLogger(__name__)


class StripeService:
    """Wraps the Stripe API for subscription billing."""

    def __init__(self, settings: Settings | None = None) -> None:
        self.settings = settings or get_settings()
        self._client: stripe.StripeClient | None = None
        if self.settings.stripe_secret_key.get_secret_value():
            self._client = stripe.StripeClient(
                self.settings.stripe_secret_key.get_secret_value()
            )

    @property
    def is_enabled(self) -> bool:
        return self._client is not None

    def _require_client(self) -> stripe.StripeClient:
        if not self._client:
            raise RuntimeError("Stripe is not configured. Set DASH_STRIPE_SECRET_KEY.")
        return self._client

    def _price_id_for_plan(self, plan: str) -> str:
        if plan == "pro":
            return self.settings.stripe_price_id_pro
        if plan == "enterprise":
            return self.settings.stripe_price_id_enterprise
        raise ValueError(f"No Stripe price for plan: {plan}")

    async def create_checkout_session(
        self,
        plan: str,
        customer_email: str | None = None,
        success_url: str = "",
        cancel_url: str = "",
    ) -> dict[str, Any]:
        """Create a Stripe Checkout session for a subscription plan."""
        client = self._require_client()
        price_id = self._price_id_for_plan(plan)

        params: dict[str, Any] = {
            "mode": "subscription",
            "line_items": [{"price": price_id, "quantity": 1}],
            "success_url": success_url or self.settings.stripe_checkout_success_url,
            "cancel_url": cancel_url or self.settings.stripe_checkout_cancel_url,
        }
        if customer_email:
            params["customer_email"] = customer_email

        session = await client.checkout.sessions.create_async(**params)
        return {
            "checkout_url": session.url,
            "session_id": session.id,
        }

    async def create_portal_session(
        self,
        customer_id: str,
        return_url: str = "",
    ) -> dict[str, Any]:
        """Create a Stripe Customer Portal session for self-service management."""
        client = self._require_client()
        portal = await client.billing_portal.sessions.create_async(
            customer=customer_id,
            return_url=return_url or self.settings.stripe_checkout_success_url,
        )
        return {"portal_url": portal.url}

    def construct_webhook_event(
        self,
        payload: bytes,
        signature: str,
    ) -> stripe.Event:
        """Verify and construct a Stripe webhook event."""
        secret = self.settings.stripe_webhook_secret.get_secret_value()
        if not secret:
            raise RuntimeError("Stripe webhook secret not configured.")
        return stripe.Webhook.construct_event(
            payload,
            signature,
            secret,
        )

    async def get_subscription(self, subscription_id: str) -> dict[str, Any]:
        """Retrieve a subscription by ID."""
        client = self._require_client()
        sub = await client.subscriptions.retrieve_async(subscription_id)
        return {
            "status": sub.status,
            "current_period_end": getattr(sub, "current_period_end", None),
            "customer": sub.customer,
        }


# Singleton
_stripe_service: StripeService | None = None


def get_stripe_service() -> StripeService:
    global _stripe_service
    if _stripe_service is None:
        _stripe_service = StripeService()
    return _stripe_service
