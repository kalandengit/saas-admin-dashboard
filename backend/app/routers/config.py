"""Config router — read and modify project ConfigMaps."""
from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException

from app.core.k8s_client import K8sClient, get_k8s_client
from app.schemas.project import ConfigUpdate

router = APIRouter(prefix="/api/v1/projects/{name}/config", tags=["config"])


@router.get("/{configmap_name}")
async def get_config(
    name: str,
    configmap_name: str,
    k8s: K8sClient = Depends(get_k8s_client),
) -> dict:
    """Read a project's ConfigMap as a JSON object."""
    cm = k8s.get_configmap(name, configmap_name)
    if cm is None:
        raise HTTPException(
            status_code=404,
            detail=f"ConfigMap '{configmap_name}' not found in namespace '{name}'",
        )
    return {"name": cm.metadata.name, "namespace": name, "data": cm.data or {}}


@router.put("/{configmap_name}")
async def update_config(
    name: str,
    configmap_name: str,
    update: ConfigUpdate,
    k8s: K8sClient = Depends(get_k8s_client),
) -> dict:
    """Update a project's ConfigMap. Triggers automatic rollout via checksum annotation."""
    cm = k8s.get_configmap(name, configmap_name)
    if cm is None:
        raise HTTPException(
            status_code=404,
            detail=f"ConfigMap '{configmap_name}' not found in namespace '{name}'",
        )

    k8s.update_configmap(name, configmap_name, update.data)

    return {
        "message": f"ConfigMap '{configmap_name}' updated in '{name}'. Deployments with the checksum annotation will roll out automatically.",
        "namespace": name,
        "configmap": configmap_name,
    }
