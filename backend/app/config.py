"""Dashboard configuration — pydantic-settings with DASH_ env prefix.

Mirrors the EMS config pattern: BaseSettings, env prefix, SecretStr for secrets,
cached via lru_cache.
"""
from __future__ import annotations

from functools import lru_cache
from pathlib import Path

from pydantic import SecretStr
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_prefix="DASH_",
        env_file=".env",
        extra="ignore",
    )

    # --- Cluster connection ---
    # Path to kubeconfig file. If empty, falls back to in-cluster service account
    # (when running inside K8s) or the default ~/.kube/config.
    kubeconfig_path: str = ""

    # --- Server ---
    host: str = "0.0.0.0"
    port: int = 8000

    # --- Dashboard metadata DB (SQLite) ---
    db_path: str = "/data/dashboard.db"

    # --- Managed project namespaces ---
    # Namespaces the dashboard is allowed to manage. Empty = manage all
    # namespaces except kube-system.
    managed_namespaces: str = "ems,quran,kolibri-studio,simplecode,dashboard"

    # --- CORS ---
    cors_origins: str = "http://localhost:5173,http://localhost:30000"

    # --- Authentication (HTTP Basic Auth) ---
    # Username + bcrypt hash for the admin dashboard.
    # Generate a hash with: python -c "import bcrypt; print(bcrypt.hashpw(b'YOUR_PASSWORD', bcrypt.gensalt()).decode())"
    admin_username: str = "admin"
    admin_password_hash: str = ""  # bcrypt hash; empty = auth disabled (dev only)

    # --- Stripe billing ---
    # Empty = Stripe disabled (dev mode). Set in production via K8s Secret.
    stripe_secret_key: SecretStr = SecretStr("")
    stripe_webhook_secret: SecretStr = SecretStr("")
    stripe_price_id_pro: str = ""
    stripe_price_id_enterprise: str = ""
    # Frontend URL for Stripe Checkout success/cancel redirects
    stripe_checkout_success_url: str = "http://localhost:5173/billing?status=success"
    stripe_checkout_cancel_url: str = "http://localhost:5173/billing?status=cancel"

    # --- Environment ---
    env: str = "dev"

    @property
    def is_dev(self) -> bool:
        return self.env in ("dev", "test")

    @property
    def cors_origin_list(self) -> list[str]:
        return [o.strip() for o in self.cors_origins.split(",") if o.strip()]

    @property
    def managed_namespace_list(self) -> list[str]:
        return [n.strip() for n in self.managed_namespaces.split(",") if n.strip()]

    @property
    def db_url(self) -> str:
        return f"sqlite:///{self.db_path}"


@lru_cache
def get_settings() -> Settings:
    return Settings()
