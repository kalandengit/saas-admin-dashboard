"""Logs router — stream pod logs."""
from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException
from fastapi.responses import PlainTextResponse

from app.core.k8s_client import K8sClient, get_k8s_client

router = APIRouter(prefix="/api/v1/projects/{name}/logs", tags=["logs"])


@router.get("/{pod_name}", response_class=PlainTextResponse)
async def get_logs(
    name: str,
    pod_name: str,
    tail_lines: int = 100,
    k8s: K8sClient = Depends(get_k8s_client),
) -> str:
    """Get the last N lines of a pod's logs."""
    if k8s.get_namespace(name) is None:
        raise HTTPException(status_code=404, detail=f"Project '{name}' not found")

    try:
        logs = k8s.get_pod_logs(name, pod_name, tail_lines=tail_lines)
        return logs or "(no logs available)"
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to get logs: {e}") from e
