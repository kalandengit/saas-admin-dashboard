"""Projects router — list and inspect projects."""
from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException

from app.config import Settings, get_settings
from app.core.k8s_client import K8sClient, get_k8s_client
from app.schemas.project import ProjectDetail, ProjectSummary
from app.services.project_service import get_project, list_projects

router = APIRouter(prefix="/api/v1/projects", tags=["projects"])


@router.get("", response_model=list[ProjectSummary])
async def list_all_projects(
    k8s: K8sClient = Depends(get_k8s_client),
    settings: Settings = Depends(get_settings),
) -> list[ProjectSummary]:
    """List all managed projects with their status."""
    return list_projects(k8s, settings.managed_namespace_list)


@router.get("/{name}", response_model=ProjectDetail)
async def get_project_detail(
    name: str,
    k8s: K8sClient = Depends(get_k8s_client),
) -> ProjectDetail:
    """Get detailed info about a specific project (namespace)."""
    ns = k8s.get_namespace(name)
    if ns is None:
        raise HTTPException(status_code=404, detail=f"Project '{name}' not found")
    return get_project(k8s, name)
