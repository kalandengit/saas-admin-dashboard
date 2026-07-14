"""Pydantic DTOs for the dashboard API."""
from __future__ import annotations

from enum import Enum
from typing import Any

from pydantic import BaseModel, Field


class ProjectStatus(str, Enum):
    RUNNING = "running"
    STOPPED = "stopped"
    ERROR = "error"
    NOT_DEPLOYED = "not-deployed"
    NO_RUNTIME = "no-runtime"


class PodInfo(BaseModel):
    name: str
    status: str
    ready: str
    restarts: int
    age: str
    node: str


class ServiceInfo(BaseModel):
    name: str
    type: str
    ports: list[str]
    cluster_ip: str


class ProjectSummary(BaseModel):
    name: str
    namespace: str
    status: ProjectStatus
    replicas: str = ""  # "2/2" format
    node_port: int | None = None
    deployments: int = 0
    pods: int = 0


class ProjectDetail(BaseModel):
    name: str
    namespace: str
    status: ProjectStatus
    deployments: list[dict[str, Any]]
    pods: list[PodInfo]
    services: list[ServiceInfo]
    configmaps: list[str]
    secrets: list[str]
    node_port: int | None = None


class ConfigUpdate(BaseModel):
    configmap_name: str
    data: dict[str, str]


class CreateProjectRequest(BaseModel):
    name: str = Field(..., min_length=2, max_length=63, pattern=r"^[a-z0-9]([-a-z0-9]*[a-z0-9])?$")
    image: str = Field(..., description="Container image, e.g. myapp:latest")
    port: int = Field(..., ge=1, le=65535, description="Container port the app listens on")
    node_port: int = Field(..., ge=30000, le=32767, description="NodePort for external access")
    replicas: int = Field(1, ge=1, le=10)
    env_vars: dict[str, str] = Field(default_factory=dict)
    secret_vars: dict[str, str] = Field(default_factory=dict)


class ProjectCreated(BaseModel):
    name: str
    namespace: str
    node_port: int
    message: str


class HealthResponse(BaseModel):
    status: str
    cluster_connected: bool
    node_count: int = 0
