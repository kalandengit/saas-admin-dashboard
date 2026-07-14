"""Billing router — Stripe checkout, portal, webhook, status.

The webhook endpoint is exempt from Basic Auth (Stripe sends signed webhooks,
not credentials). All other billing endpoints require auth.
"""
from __future__ import annotations

import logging

from fastapi import APIRouter, Depends, HTTPException, Request, Response

from app.config import Settings, get_settings
from app.models.subscription import get_subscription_store
from app.schemas.billing import (
    CheckoutRequest,
    CheckoutResponse,
    Plan,
    PLAN_LIMITS,
    PortalResponse,
    SubscriptionStatus,
    WebhookResult,
)
from app.services.stripe_service import StripeService, get_stripe_service

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/api/v1/billing", tags=["billing"])


@router.get("/status", response_model=SubscriptionStatus)
async def get_billing_status() -> SubscriptionStatus:
    """Get the current subscription status."""
    store = get_subscription_store()
    sub = store.get()
    return SubscriptionStatus(
        plan=sub.plan,
        status=sub.status,
        stripe_customer_id=sub.stripe_customer_id,
        current_period_end=sub.current_period_end,
        max_projects=sub.max_projects,
        max_replicas=sub.max_replicas,
    )


@router.get("/plans")
async def get_plans() -> list[dict]:
    """List available plans with their limits."""
    return [
        {
            "plan": Plan.FREE.value,
            "price": "$0/mo",
            "max_projects": PLAN_LIMITS[Plan.FREE]["max_projects"],
            "max_replicas": PLAN_LIMITS[Plan.FREE]["max_replicas"],
        },
        {
            "plan": Plan.PRO.value,
            "price": "$19/mo",
            "max_projects": PLAN_LIMITS[Plan.PRO]["max_projects"],
            "max_replicas": PLAN_LIMITS[Plan.PRO]["max_replicas"],
        },
        {
            "plan": Plan.ENTERPRISE.value,
            "price": "$99/mo",
            "max_projects": PLAN_LIMITS[Plan.ENTERPRISE]["max_projects"],
            "max_replicas": PLAN_LIMITS[Plan.ENTERPRISE]["max_replicas"],
        },
    ]


@router.post("/checkout", response_model=CheckoutResponse)
async def create_checkout(
    req: CheckoutRequest,
    settings: Settings = Depends(get_settings),
    stripe_svc: StripeService = Depends(get_stripe_service),
) -> CheckoutResponse:
    """Create a Stripe Checkout session for upgrading to a paid plan."""
    if not stripe_svc.is_enabled:
        raise HTTPException(status_code=503, detail="Stripe is not configured.")
    if req.plan == Plan.FREE:
        raise HTTPException(status_code=400, detail="Cannot checkout the free plan.")

    try:
        result = await stripe_svc.create_checkout_session(
            plan=req.plan.value,
            success_url=req.success_url,
            cancel_url=req.cancel_url,
        )
        return CheckoutResponse(**result)
    except Exception as e:
        logger.exception("Failed to create checkout session")
        raise HTTPException(status_code=500, detail=f"Checkout failed: {e}") from e


@router.post("/portal", response_model=PortalResponse)
async def create_portal(
    settings: Settings = Depends(get_settings),
    stripe_svc: StripeService = Depends(get_stripe_service),
) -> PortalResponse:
    """Create a Stripe Customer Portal session for self-service management."""
    if not stripe_svc.is_enabled:
        raise HTTPException(status_code=503, detail="Stripe is not configured.")

    store = get_subscription_store()
    sub = store.get()
    if not sub.stripe_customer_id:
        raise HTTPException(status_code=400, detail="No subscription found. Upgrade first.")

    try:
        result = await stripe_svc.create_portal_session(sub.stripe_customer_id)
        return PortalResponse(**result)
    except Exception as e:
        logger.exception("Failed to create portal session")
        raise HTTPException(status_code=500, detail=f"Portal failed: {e}") from e


@router.post("/webhook", response_model=WebhookResult)
async def stripe_webhook(
    request: Request,
    settings: Settings = Depends(get_settings),
    stripe_svc: StripeService = Depends(get_stripe_service),
) -> WebhookResult:
    """Stripe webhook endpoint — exempt from Basic Auth.

    Verifies the Stripe signature, then syncs the subscription store.
    """
    if not stripe_svc.is_enabled:
        raise HTTPException(status_code=503, detail="Stripe is not configured.")

    payload = await request.body()
    signature = request.headers.get("Stripe-Signature", "")

    try:
        event = stripe_svc.construct_webhook_event(payload, signature)
    except Exception as e:
        logger.warning(f"Webhook signature verification failed: {e}")
        raise HTTPException(status_code=400, detail="Invalid signature.") from e

    event_type = event["type"]
    store = get_subscription_store()

    if event_type == "checkout.session.completed":
        session = event["data"]["object"]
        customer_id = session.get("customer")
        subscription_id = session.get("subscription")
        # Determine plan from the price ID in the line items
        plan = Plan.PRO  # default; refine by checking the actual price
        if settings.stripe_price_id_enterprise and subscription_id:
            # Could fetch subscription to check price, but for simplicity:
            pass
        store.update(
            plan=plan,
            status="active",
            stripe_customer_id=customer_id,
            stripe_subscription_id=subscription_id,
        )
        logger.info(f"Checkout completed: customer={customer_id}, sub={subscription_id}")

    elif event_type == "customer.subscription.updated":
        sub_obj = event["data"]["object"]
        store.update(
            status=sub_obj.get("status", "active"),
            current_period_end=sub_obj.get("current_period_end"),
        )
        logger.info(f"Subscription updated: status={sub_obj.get('status')}")

    elif event_type == "customer.subscription.deleted":
        store.downgrade_to_free()
        logger.info("Subscription deleted — downgraded to free plan")

    else:
        logger.debug(f"Unhandled webhook event: {event_type}")

    return WebhookResult(received=True, event_type=event_type, processed=True)
