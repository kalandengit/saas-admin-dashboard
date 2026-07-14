"""Create router — create a new project (namespace + deployment + service + config)."""
from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException

from app.core.k8s_client import K8sClient, get_k8s_client
from app.schemas.project import CreateProjectRequest, ProjectCreated
from app.services.manifest_builder import (
    build_configmap,
    build_deployment,
    build_namespace,
    build_secret,
    build_service,
)

router = APIRouter(prefix="/api/v1/projects", tags=["create"])


@router.post("", response_model=ProjectCreated, status_code=201)
async def create_project(
    req: CreateProjectRequest,
    k8s: K8sClient = Depends(get_k8s_client),
) -> ProjectCreated:
    """Create a new project: namespace + ConfigMap + Secret + Deployment + NodePort Service."""
    # Check if namespace already exists
    if k8s.get_namespace(req.name) is not None:
        raise HTTPException(
            status_code=409,
            detail=f"Project '{req.name}' already exists (namespace already in use)",
        )

    # 1. Create namespace
    k8s.core.create_namespace(body=build_namespace(req.name))

    try:
        # 2. Create ConfigMap (non-secret env vars)
        if req.env_vars:
            k8s.create_configmap(req.name, f"{req.name}-config", req.env_vars)

        # 3. Create Secret (secret env vars)
        if req.secret_vars:
            k8s.core.create_namespaced_secret(
                namespace=req.name,
                body=build_secret(req.name, f"{req.name}-secrets", req.secret_vars),
            )

        # 4. Create Deployment
        k8s.apps.create_namespaced_deployment(
            namespace=req.name,
            body=build_deployment(req),
        )

        # 5. Create NodePort Service
        k8s.core.create_namespaced_service(
            namespace=req.name,
            body=build_service(req),
        )
    except Exception as e:
        # Rollback: delete the namespace if any resource creation failed
        try:
            k8s.delete_namespace(req.name)
        except Exception:
            pass
        raise HTTPException(status_code=500, detail=f"Failed to create project: {e}") from e

    return ProjectCreated(
        name=req.name,
        namespace=req.name,
        node_port=req.node_port,
        message=f"Project '{req.name}' created. Access at http://<vps-ip>:{req.node_port}",
    )
