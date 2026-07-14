"""Kubernetes client — singleton wrapper around the kubernetes-python client.

Handles three loading modes:
1. In-cluster (ServiceAccount) — when running inside K8s
2. Explicit kubeconfig path — when DASH_KUBECONFIG is set
3. Default kubeconfig — ~/.kube/config (local dev)
"""
from __future__ import annotations

from functools import lru_cache
from typing import Any

from kubernetes import client, config
from kubernetes.client.rest import ApiException

from app.config import get_settings


class K8sClient:
    """Thin wrapper around the kubernetes-python client APIs."""

    def __init__(self) -> None:
        settings = get_settings()
        try:
            if settings.kubeconfig_path:
                config.load_kubeconfig(config_file=settings.kubeconfig_path)
            else:
                try:
                    config.load_incluster_config()
                except config.ConfigException:
                    config.load_kubeconfig()
        except Exception as e:
            raise RuntimeError(f"Failed to load Kubernetes configuration: {e}") from e

        self.core = client.CoreV1Api()
        self.apps = client.AppsV1Api()
        self.networking = client.NetworkingV1Api()
        self.batch = client.BatchV1Api()

    # --- Namespaces ---

    def list_namespaces(self) -> list[client.V1Namespace]:
        try:
            result = self.core.list_namespace()
            return list(result.items)
        except ApiException as e:
            raise RuntimeError(f"Failed to list namespaces: {e}") from e

    def get_namespace(self, name: str) -> client.V1Namespace | None:
        try:
            return self.core.read_namespace(name=name)
        except ApiException as e:
            if e.status == 404:
                return None
            raise RuntimeError(f"Failed to get namespace {name}: {e}") from e

    def create_namespace(self, name: str, labels: dict[str, str] | None = None) -> client.V1Namespace:
        body = client.V1Namespace(
            metadata=client.V1ObjectMeta(name=name, labels=labels or {})
        )
        try:
            return self.core.create_namespace(body=body)
        except ApiException as e:
            raise RuntimeError(f"Failed to create namespace {name}: {e}") from e

    def delete_namespace(self, name: str) -> None:
        try:
            self.core.delete_namespace(name=name)
        except ApiException as e:
            if e.status != 404:
                raise RuntimeError(f"Failed to delete namespace {name}: {e}") from e

    # --- Deployments ---

    def list_deployments(self, namespace: str) -> list[client.V1Deployment]:
        try:
            result = self.apps.list_namespaced_deployment(namespace=namespace)
            return list(result.items)
        except ApiException as e:
            if e.status == 404:
                return []
            raise RuntimeError(f"Failed to list deployments in {namespace}: {e}") from e

    def get_deployment(self, namespace: str, name: str) -> client.V1Deployment | None:
        try:
            return self.apps.read_namespaced_deployment(name=name, namespace=namespace)
        except ApiException as e:
            if e.status == 404:
                return None
            raise RuntimeError(f"Failed to get deployment {namespace}/{name}: {e}") from e

    def scale_deployment(self, namespace: str, name: str, replicas: int) -> None:
        body = {"spec": {"replicas": replicas}}
        try:
            self.apps.patch_namespaced_deployment_scale(name=name, namespace=namespace, body=body)
        except ApiException as e:
            raise RuntimeError(f"Failed to scale deployment {namespace}/{name}: {e}") from e

    def restart_deployment(self, namespace: str, name: str) -> None:
        """Rolling restart by patching the restart annotation."""
        body = {
            "spec": {
                "template": {
                    "metadata": {
                        "annotations": {
                            "kubectl.kubernetes.io/restartedAt": __import__("datetime").datetime.now().isoformat()
                        }
                    }
                }
            }
        }
        try:
            self.apps.patch_namespaced_deployment(name=name, namespace=namespace, body=body)
        except ApiException as e:
            raise RuntimeError(f"Failed to restart deployment {namespace}/{name}: {e}") from e

    # --- Pods ---

    def list_pods(self, namespace: str, label_selector: str = "") -> list[client.V1Pod]:
        try:
            result = self.core.list_namespaced_pod(namespace=namespace, label_selector=label_selector)
            return list(result.items)
        except ApiException as e:
            if e.status == 404:
                return []
            raise RuntimeError(f"Failed to list pods in {namespace}: {e}") from e

    def get_pod_logs(self, namespace: str, name: str, tail_lines: int = 100) -> str:
        try:
            return self.core.read_namespaced_pod_log(
                name=name, namespace=namespace, tail_lines=tail_lines
            )
        except ApiException as e:
            raise RuntimeError(f"Failed to get logs for pod {namespace}/{name}: {e}") from e

    # --- Services ---

    def list_services(self, namespace: str) -> list[client.V1Service]:
        try:
            result = self.core.list_namespaced_service(namespace=namespace)
            return list(result.items)
        except ApiException as e:
            if e.status == 404:
                return []
            raise RuntimeError(f"Failed to list services in {namespace}: {e}") from e

    # --- ConfigMaps ---

    def get_configmap(self, namespace: str, name: str) -> client.V1ConfigMap | None:
        try:
            return self.core.read_namespaced_config_map(name=name, namespace=namespace)
        except ApiException as e:
            if e.status == 404:
                return None
            raise RuntimeError(f"Failed to get configmap {namespace}/{name}: {e}") from e

    def update_configmap(self, namespace: str, name: str, data: dict[str, str]) -> None:
        body = {"data": data}
        try:
            self.core.patch_namespaced_config_map(name=name, namespace=namespace, body=body)
        except ApiException as e:
            raise RuntimeError(f"Failed to update configmap {namespace}/{name}: {e}") from e

    def create_configmap(self, namespace: str, name: str, data: dict[str, str]) -> client.V1ConfigMap:
        body = client.V1ConfigMap(
            metadata=client.V1ObjectMeta(name=name, namespace=namespace),
            data=data,
        )
        try:
            return self.core.create_namespaced_config_map(namespace=namespace, body=body)
        except ApiException as e:
            raise RuntimeError(f"Failed to create configmap {namespace}/{name}: {e}") from e

    # --- Secrets ---

    def get_secret_names(self, namespace: str) -> list[str]:
        try:
            result = self.core.list_namespaced_secret(namespace=namespace)
            return [s.metadata.name for s in result.items]
        except ApiException as e:
            if e.status == 404:
                return []
            raise RuntimeError(f"Failed to list secrets in {namespace}: {e}") from e

    # --- Cluster info ---

    def get_nodes(self) -> list[client.V1Node]:
        try:
            result = self.core.list_node()
            return list(result.items)
        except ApiException as e:
            raise RuntimeError(f"Failed to list nodes: {e}") from e

    def is_connected(self) -> bool:
        """Health check: can we reach the kube-api?"""
        try:
            self.core.list_node()
            return True
        except Exception:
            return False


@lru_cache
def get_k8s_client() -> K8sClient:
    return K8sClient()
