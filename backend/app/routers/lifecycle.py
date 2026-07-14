"""Lifecycle router — start, stop, restart, delete projects."""
from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException

from app.core.k8s_client import K8sClient, get_k8s_client
from app.services.lifecycle_service import (
    delete_project,
    restart_project,
    start_project,
    stop_project,
)

router = APIRouter(prefix="/api/v1/projects", tags=["lifecycle"])


def _check_namespace_exists(k8s: K8sClient, name: str) -> None:
    if k8s.get_namespace(name) is None:
        raise HTTPException(status_code=404, detail=f"Project '{name}' not found")


@router.post("/{name}/start")
async def start(name: str, k8s: K8sClient = Depends(get_k8s_client)) -> dict:
    """Start a project (scale deployments to 1)."""
    _check_namespace_exists(k8s, name)
    return start_project(k8s, name)


@router.post("/{name}/stop")
async def stop(name: str, k8s: K8sClient = Depends(get_k8s_client)) -> dict:
    """Stop a project (scale deployments to 0, resources freed, config preserved)."""
    _check_namespace_exists(k8s, name)
    return stop_project(k8s, name)


@router.post("/{name}/restart")
async def restart(name: str, k8s: K8sClient = Depends(get_k8s_client)) -> dict:
    """Rolling restart all deployments in a project."""
    _check_namespace_exists(k8s, name)
    return restart_project(k8s, name)


@router.delete("/{name}")
async def delete(name: str, k8s: K8sClient = Depends(get_k8s_client)) -> dict:
    """Delete a project permanently (removes the namespace and all resources)."""
    _check_namespace_exists(k8s, name)
    return delete_project(k8s, name)
