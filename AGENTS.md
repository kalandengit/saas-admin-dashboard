# AGENTS.md — saas-admin-dashboard

## Project purpose

SaaS admin dashboard for managing Kubernetes-deployed projects on a Linode VPS.
React + FastAPI, running inside the K8s cluster. Manages 4 deployable projects:
`ems`, `quran`, `kolibri-studio`, `simplecode`.

## Tech stack

- **Backend**: Python 3.13, FastAPI, pydantic-settings, kubernetes-python
- **Frontend**: React 19, MUI v7, react-router v7, react-query v5, axios, Vite 6
- **Patterns**: app factory + lifespan (from EMS), axios + idempotency keys + RFC 7807 (from AMS), MUI createTheme (from AMS)

## Architecture

The dashboard runs in `namespace: dashboard` with a ServiceAccount that has
cluster-admin RBAC (created by `k8s-cluster/bootstrap.sh`). It talks to the
kube-api via the `kubernetes` Python client to list/scale/delete deployments,
read/write ConfigMaps, and stream pod logs.

## Conventions

- **Config**: `DASH_` env prefix via `pydantic-settings`. Secrets are never in ConfigMaps.
- **API**: all endpoints under `/api/v1/` except `/health` (root).
- **Errors**: generic exception handler returns `{"detail": "Internal server error"}`.
- **Frontend**: `tsc -b && vite build`. Dev proxy `/api` → `localhost:8000`.
- **Security**: runAsNonRoot, readOnlyRootFilesystem, drop ALL caps (from AMS pattern).
- **Idempotency**: `Idempotency-Key: <uuid>` on all POST/PUT/PATCH/DELETE (from AMS).

## K8s deployment

- Namespace: `dashboard` (created by `k8s-cluster/dashboard-rbac.yaml`)
- NodePort: 30000 (`http://<vps-ip>:30000`)
- RBAC: `dashboard-admin` ServiceAccount + ClusterRole/ClusterRoleBinding
- Image: `saas-admin-dashboard:latest` (build with the multi-stage Dockerfile)

## Managed projects

| Namespace | Project | NodePort |
|---|---|---|
| `ems` | event-management-system | 30080 |
| `quran` | ai-quran-teacher | 30081 (API), 30082 (signaling) |
| `kolibri-studio` | kolibri-studio | 30090 |
| `simplecode` | simplecode_saas | 30083 |

## Notes

- The dashboard can create new projects via the "New Project" form — it generates namespace + ConfigMap + Secret + Deployment + NodePort Service.
- Stopping a project scales deployments to 0 (resources freed, config preserved). Starting scales back to 1.
- Deleting a project removes the namespace entirely — permanent.
- ConfigMap changes trigger automatic rollout via the checksum annotation pattern (from AMS Helm chart).
