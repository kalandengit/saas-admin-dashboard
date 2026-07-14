"""Manifest builder — generates K8s manifests for creating new projects."""
from __future__ import annotations

from kubernetes import client

from app.schemas.project import CreateProjectRequest


def build_namespace(name: str) -> client.V1Namespace:
    return client.V1Namespace(
        metadata=client.V1ObjectMeta(
            name=name,
            labels={
                "app.kubernetes.io/name": name,
                "app.kubernetes.io/part-of": "kalandengit-projects",
                "app.kubernetes.io/managed-by": "saas-admin-dashboard",
            },
        )
    )


def build_configmap(namespace: str, name: str, data: dict[str, str]) -> client.V1ConfigMap:
    return client.V1ConfigMap(
        metadata=client.V1ObjectMeta(
            name=name,
            namespace=namespace,
            labels={"app.kubernetes.io/name": namespace},
        ),
        data=data,
    )


def build_secret(namespace: str, name: str, string_data: dict[str, str]) -> client.V1Secret:
    return client.V1Secret(
        metadata=client.V1ObjectMeta(
            name=name,
            namespace=namespace,
            labels={"app.kubernetes.io/name": namespace},
        ),
        string_data=string_data,
        type="Opaque",
    )


def build_deployment(req: CreateProjectRequest) -> client.V1Deployment:
    """Build a Deployment from the create-project request."""
    container = client.V1Container(
        name="app",
        image=req.image,
        image_pull_policy="IfNotPresent",
        ports=[client.V1ContainerPort(name="http", container_port=req.port)],
        env_from=[
            client.V1EnvFromSource(
                config_map_ref=client.V1ConfigMapEnvSource(name=f"{req.name}-config")
            ),
            client.V1EnvFromSource(
                secret_ref=client.V1SecretEnvSource(name=f"{req.name}-secrets")
            ),
        ],
        resources=client.V1ResourceRequirements(
            requests={"cpu": "100m", "memory": "128Mi"},
            limits={"cpu": "500m", "memory": "512Mi"},
        ),
        security_context=client.V1SecurityContext(
            allow_privilege_escalation=False,
            capabilities=client.V1Capabilities(drop=["ALL"]),
        ),
        liveness_probe=client.V1Probe(
            tcp_socket=client.V1TCPSocketAction(port="http"),
            initial_delay_seconds=15,
            period_seconds=30,
        ),
        readiness_probe=client.V1Probe(
            tcp_socket=client.V1TCPSocketAction(port="http"),
            initial_delay_seconds=5,
            period_seconds=10,
        ),
    )

    template = client.V1PodTemplateSpec(
        metadata=client.V1ObjectMeta(
            labels={
                "app.kubernetes.io/name": req.name,
                "app.kubernetes.io/component": "web",
            },
        ),
        spec=client.V1PodSpec(
            containers=[container],
            security_context=client.V1PodSecurityContext(
                run_as_non_root=True,
                seccomp_profile=client.V1SeccompProfile(type="RuntimeDefault"),
            ),
        ),
    )

    return client.V1Deployment(
        metadata=client.V1ObjectMeta(
            name=req.name,
            namespace=req.name,
            labels={"app.kubernetes.io/name": req.name},
        ),
        spec=client.V1DeploymentSpec(
            replicas=req.replicas,
            selector=client.V1LabelSelector(
                match_labels={"app.kubernetes.io/name": req.name}
            ),
            template=template,
        ),
    )


def build_service(req: CreateProjectRequest) -> client.V1Service:
    """Build a NodePort Service."""
    return client.V1Service(
        metadata=client.V1ObjectMeta(
            name=req.name,
            namespace=req.name,
            labels={"app.kubernetes.io/name": req.name},
        ),
        spec=client.V1ServiceSpec(
            type="NodePort",
            selector={"app.kubernetes.io/name": req.name},
            ports=[
                client.V1ServicePort(
                    name="http",
                    port=80,
                    target_port="http",
                    node_port=req.node_port,
                )
            ],
        ),
    )
