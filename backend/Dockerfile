# syntax=docker/dockerfile:1
# SaaS Admin Dashboard backend — multi-stage, non-root, slim runtime.
FROM python:3.13-slim AS builder

ENV DEBIAN_FRONTEND=noninteractive \
    PYTHONDONTWRITEBYTECODE=1 \
    UV_PYTHON_DOWNLOADS=never

RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential \
    && rm -rf /var/lib/apt/lists/*

COPY --from=ghcr.io/astral-sh/uv:0.8.17 /uv /usr/local/bin/uv

WORKDIR /build
COPY pyproject.toml ./
RUN uv venv /opt/venv && uv pip install --python /opt/venv/bin/python fastapi 'uvicorn[standard]' pydantic pydantic-settings kubernetes bcrypt stripe

COPY app ./app

FROM python:3.13-slim AS runtime

RUN groupadd -g 10001 dash && useradd -u 10001 -g dash -m -s /usr/sbin/nologin dash

COPY --from=builder /opt/venv /opt/venv
COPY --from=builder --chown=dash:dash /build/app /srv/dashboard/app

ENV PATH=/opt/venv/bin:$PATH \
    PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1

WORKDIR /srv/dashboard
USER dash
EXPOSE 8000

HEALTHCHECK --interval=30s --timeout=3s --start-period=10s --retries=3 \
    CMD ["python", "-c", "import urllib.request,sys; sys.exit(0 if urllib.request.urlopen('http://127.0.0.1:8000/health', timeout=2).status == 200 else 1)"]

CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000", "--no-server-header"]
