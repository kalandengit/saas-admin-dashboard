"""Project service — CRUD operations against the Kubernetes API.

Maps K8s namespaces to "projects" in the dashboard.
"""
from __future__ import annotations

from typing import Any

from kubernetes import client

from app.core.k8s_client import K8sClient
from app.schemas.project import (
    PodInfo,
    ProjectDetail,
    ProjectStatus,
    ProjectSummary,
    ServiceInfo,
)

# Repos that have no runtime (plugins, empty) — shown as "no-runtime"
NO_RUNTIME_NAMESPACES: set[str] = set()

# System namespaces to exclude from the project list
SYSTEM_NAMESPACES: set[str] = {
    "kube-system", "kube-public", "kube-node-lease",
    "calico-system", "calico-apiserver",
    "tigera-operator", "ingress-nginx",
    "metrics-server",
}


def _pod_status(pod: client.V1Pod) -> PodInfo:
    """Extract display info from a V1Pod."""
    name = pod.metadata.name
    phase = pod.status.phase or "Unknown"

    ready_containers = 0
    total_containers = len(pod.spec.containers) if pod.spec.containers else 0
    restarts = 0
    if pod.status.container_statuses:
        for cs in pod.status.container_statuses:
            if cs.ready:
                ready_containers += 1
            restarts += cs.restart_count

    ready = f"{ready_containers}/{total_containers}"
    age = "unknown"
    if pod.metadata.creation_timestamp:
        # Simplified age — just show creation time
        age = str(pod.metadata.creation_timestamp)[:19]

    node = pod.spec.node_name or ""

    return PodInfo(
        name=name,
        status=phase,
        ready=ready,
        restarts=restarts,
        age=age,
        node=node,
    )


def _service_info(svc: client.V1Service) -> ServiceInfo:
    """Extract display info from a V1Service."""
    ports = []
    if svc.spec.ports:
        for p in svc.spec.ports:
            port_str = f"{p.port}"
            if p.node_port:
                port_str += f" → {p.node_port} (NodePort)"
            if p.name:
                port_str = f"{p.name}:{port_str}"
            ports.append(port_str)

    return ServiceInfo(
        name=svc.metadata.name,
        type=svc.spec.type or "ClusterIP",
        ports=ports,
        cluster_ip=svc.spec.cluster_ip or "",
    )


def _deployment_summary(dep: client.V1Deployment) -> dict[str, Any]:
    return {
        "name": dep.metadata.name,
        "replicas": f"{dep.status.ready_replicas or 0}/{dep.spec.replicas or 0}",
        "image": dep.spec.template.spec.containers[0].image if dep.spec.template.spec.containers else "",
    }


def _get_node_port(services: list[client.V1Service]) -> int | None:
    """Find the NodePort from the service list."""
    for svc in services:
        if svc.spec.type == "NodePort" and svc.spec.ports:
            for p in svc.spec.ports:
                if p.node_port:
                    return p.node_port
    return None


def _determine_status(k8s: K8sClient, namespace: str) -> ProjectStatus:
    """Determine the project status from its deployments."""
    deployments = k8s.list_deployments(namespace)
    if not deployments:
        # No deployments — check if it's a known no-runtime project
        if namespace in NO_RUNTIME_NAMESPACES:
            return ProjectStatus.NO_RUNTIME
        return ProjectStatus.NOT_DEPLOYED

    all_stopped = True
    has_ready = False
    for dep in deployments:
        replicas = dep.spec.replicas or 0
        ready = dep.status.ready_replicas or 0
        if replicas > 0:
            all_stopped = False
        if ready > 0:
            has_ready = True

    if all_stopped:
        return ProjectStatus.STOPPED
    if has_ready:
        return ProjectStatus.RUNNING
    return ProjectStatus.ERROR


def list_projects(k8s: K8sClient, managed_namespaces: list[str]) -> list[ProjectSummary]:
    """List all managed projects with their status."""
    summaries: list[ProjectSummary] = []

    if managed_namespaces:
        namespaces_to_check = managed_namespaces
    else:
        all_ns = k8s.list_namespaces()
        namespaces_to_check = [
            ns.metadata.name for ns in all_ns
            if ns.metadata.name not in SYSTEM_NAMESPACES
        ]

    for ns_name in namespaces_to_check:
        deployments = k8s.list_deployments(ns_name)
        pods = k8s.list_pods(ns_name)
        services = k8s.list_services(ns_name)
        node_port = _get_node_port(services)

        total_replicas = 0
        total_ready = 0
        for dep in deployments:
            total_replicas += dep.spec.replicas or 0
            total_ready += dep.status.ready_replicas or 0

        status = _determine_status(k8s, ns_name)

        summaries.append(ProjectSummary(
            name=ns_name,
            namespace=ns_name,
            status=status,
            replicas=f"{total_ready}/{total_replicas}" if total_replicas > 0 else "",
            node_port=node_port,
            deployments=len(deployments),
            pods=len(pods),
        ))

    return summaries


def get_project(k8s: K8sClient, namespace: str) -> ProjectDetail:
    """Get detailed info about a single project."""
    deployments = k8s.list_deployments(namespace)
    pods = k8s.list_pods(namespace)
    services = k8s.list_services(namespace)

    # ConfigMaps and Secrets
    try:
        configmaps = k8s.core.list_namespaced_config_map(namespace=namespace)
        cm_names = [cm.metadata.name for cm in configmaps.items]
    except Exception:
        cm_names = []

    secret_names = k8s.get_secret_names(namespace)
    node_port = _get_node_port(services)
    status = _determine_status(k8s, namespace)

    return ProjectDetail(
        name=namespace,
        namespace=namespace,
        status=status,
        deployments=[_deployment_summary(d) for d in deployments],
        pods=[_pod_status(p) for p in pods],
        services=[_service_info(s) for s in services],
        configmaps=cm_names,
        secrets=secret_names,
        node_port=node_port,
    )
