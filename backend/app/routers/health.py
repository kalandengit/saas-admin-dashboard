"""Health router — cluster connectivity check."""
from __future__ import annotations

from fastapi import APIRouter, Depends

from app.config import Settings, get_settings
from app.core.k8s_client import K8sClient, get_k8s_client
from app.schemas.project import HealthResponse

router = APIRouter(tags=["health"])


@router.get("/health", response_model=HealthResponse)
async def health(
    k8s: K8sClient = Depends(get_k8s_client),
    settings: Settings = Depends(get_settings),
) -> HealthResponse:
    """Check dashboard + cluster connectivity."""
    connected = k8s.is_connected()
    node_count = 0
    if connected:
        try:
            nodes = k8s.get_nodes()
            node_count = len(nodes)
        except Exception:
            node_count = 0

    return HealthResponse(
        status="ok" if connected else "degraded",
        cluster_connected=connected,
        node_count=node_count,
    )
