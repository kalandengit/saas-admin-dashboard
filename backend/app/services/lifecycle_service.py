"""Lifecycle service — start, stop, restart, delete operations."""
from __future__ import annotations

from app.core.k8s_client import K8sClient


def start_project(k8s: K8sClient, namespace: str, target_replicas: int = 1) -> dict:
    """Scale all deployments in a namespace to their original replica count.

    Since we can't know the "original" count after scaling to 0, we default
    to 1 (or the provided target_replicas).
    """
    deployments = k8s.list_deployments(namespace)
    if not deployments:
        return {"message": f"No deployments found in namespace '{namespace}'", "namespace": namespace}

    for dep in deployments:
        # If the deployment had 0 replicas (stopped), scale to target
        current = dep.spec.replicas or 0
        if current == 0:
            k8s.scale_deployment(namespace, dep.metadata.name, target_replicas)

    return {"message": f"Started {len(deployments)} deployment(s) in '{namespace}'", "namespace": namespace}


def stop_project(k8s: K8sClient, namespace: str) -> dict:
    """Scale all deployments in a namespace to 0 (stop, don't delete)."""
    deployments = k8s.list_deployments(namespace)
    if not deployments:
        return {"message": f"No deployments found in namespace '{namespace}'", "namespace": namespace}

    for dep in deployments:
        k8s.scale_deployment(namespace, dep.metadata.name, 0)

    return {"message": f"Stopped {len(deployments)} deployment(s) in '{namespace}'", "namespace": namespace}


def restart_project(k8s: K8sClient, namespace: str) -> dict:
    """Rolling restart all deployments in a namespace."""
    deployments = k8s.list_deployments(namespace)
    if not deployments:
        return {"message": f"No deployments found in namespace '{namespace}'", "namespace": namespace}

    for dep in deployments:
        k8s.restart_deployment(namespace, dep.metadata.name)

    return {"message": f"Restarted {len(deployments)} deployment(s) in '{namespace}'", "namespace": namespace}


def delete_project(k8s: K8sClient, namespace: str) -> dict:
    """Delete the namespace entirely (permanent — removes all resources)."""
    # Verify it exists
    ns = k8s.get_namespace(namespace)
    if ns is None:
        return {"message": f"Namespace '{namespace}' does not exist", "namespace": namespace}

    k8s.delete_namespace(namespace)
    return {"message": f"Deleted namespace '{namespace}' and all its resources", "namespace": namespace}
