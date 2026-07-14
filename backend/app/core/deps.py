"""FastAPI dependencies."""
from __future__ import annotations

from fastapi import Depends

from app.config import Settings, get_settings
from app.core.k8s_client import K8sClient, get_k8s_client


def settings() -> Settings:
    return Depends(get_settings)


def k8s() -> K8sClient:
    return Depends(get_k8s_client)
