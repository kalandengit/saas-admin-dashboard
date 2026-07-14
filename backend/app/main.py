"""SaaS Admin Dashboard — FastAPI application factory.

Patterns mirrored from event-management-system-:
- app factory + lifespan for app.state resources
- pydantic-settings config with env prefix
- CORS locked to frontend origin
- /health at root (no API prefix)
- generic exception handler
- docs gated to dev
"""
from __future__ import annotations

import logging
from contextlib import asynccontextmanager
from collections.abc import AsyncIterator

from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

from app.config import Settings, get_settings
from app.core.auth import auth_middleware
from app.core.k8s_client import get_k8s_client
from app.routers import billing, config, create, health, lifecycle, logs, projects

logger = logging.getLogger(__name__)


@asynccontextmanager
async def _lifespan(app: FastAPI) -> AsyncIterator[None]:
    """Initialize shared resources on startup."""
    settings = get_settings()
    try:
        k8s = get_k8s_client()
        app.state.k8s = k8s
        app.state.settings = settings
        logger.info("Kubernetes client initialized successfully")
    except Exception as e:
        logger.warning(f"Kubernetes client initialization failed: {e}")
        app.state.k8s = None
        app.state.settings = settings

    yield

    # Cleanup (nothing to dispose for the kubernetes client)


def create_app(settings: Settings | None = None) -> FastAPI:
    """Application factory."""
    if settings is None:
        settings = get_settings()

    app = FastAPI(
        title="SaaS Admin Dashboard",
        description="Manage Kubernetes-deployed projects: launch, stop, delete, modify config, create new projects.",
        version="0.1.0",
        docs_url="/docs" if settings.is_dev else None,
        redoc_url=None,
        lifespan=_lifespan,
    )

    # CORS — locked to frontend origins
    app.add_middleware(
        CORSMiddleware,
        allow_origins=settings.cors_origin_list,
        allow_credentials=True,
        allow_methods=["*"],
        allow_headers=["*"],
    )

    # Authentication — HTTP Basic Auth on all routes (except /health for probes)
    # Bypassed automatically in dev mode (no hash configured)
    app.middleware("http")(auth_middleware)

    # Routers
    app.include_router(health.router)          # /health (no prefix)
    app.include_router(projects.router)         # /api/v1/projects
    app.include_router(lifecycle.router)        # /api/v1/projects/{name}/start|stop|restart
    app.include_router(config.router)           # /api/v1/projects/{name}/config/{cm}
    app.include_router(create.router)           # /api/v1/projects (POST)
    app.include_router(logs.router)             # /api/v1/projects/{name}/logs/{pod}
    app.include_router(billing.router)          # /api/v1/billing (checkout, portal, webhook, status)

    # Generic exception handler — never expose stack traces
    @app.exception_handler(Exception)
    async def generic_exception_handler(request: Request, exc: Exception) -> JSONResponse:
        logger.exception(f"Unhandled exception on {request.method} {request.url.path}")
        return JSONResponse(status_code=500, content={"detail": "Internal server error"})

    return app


# Module-level app for uvicorn
app = create_app()
