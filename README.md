# SaaS Admin Dashboard

A web-based administration dashboard for managing Kubernetes-deployed projects
on a Linode VPS. Built with React + FastAPI, matching the conventions of the
`event-management-system-` and `ams-enterprise-access-management` repos.

## Features

- **Launch** (start): scale deployments from 0 to their target replica count
- **Stop**: scale deployments to 0 (resources freed, config preserved)
- **Delete**: permanently delete a project's namespace and all resources
- **Restart**: rolling restart all deployments in a project
- **Modify config**: read/write ConfigMaps via a JSON editor — changes trigger
  automatic rollout (via checksum annotation)
- **Create new project**: form with name, container image, port, NodePort,
  replicas, env vars, secret vars → generates + applies K8s manifests
- **View logs**: fetch pod logs (last N lines)
- **View status**: pod health, restart counts, service ports, NodePort URL

## Architecture

```
┌─────────────────────────────────────────────┐
│  Browser (http://<vps-ip>:30000)            │
└─────────────────┬───────────────────────────┘
                  │ HTTP
┌─────────────────▼───────────────────────────┐
│  FastAPI Backend (port 8000)                │
│  ├── /health          cluster connectivity  │
│  ├── /api/v1/projects list + detail         │
│  ├── /api/v1/projects/{name}/start|stop|…   │
│  ├── /api/v1/projects/{name}/config/{cm}    │
│  ├── /api/v1/projects (POST — create)       │
│  └── /api/v1/projects/{name}/logs/{pod}     │
│  kubernetes-python client → kube-api        │
└─────────────────┬───────────────────────────┘
                  │ ServiceAccount + RBAC
┌─────────────────▼───────────────────────────┐
│  Kubernetes API (in-cluster)                │
│  namespaces: ems, quran, kolibri, simplecode│
└─────────────────────────────────────────────┘
```

## Tech stack

| Layer | Technology | Pattern source |
|---|---|---|
| Backend | FastAPI, pydantic-settings, kubernetes-python | `event-management-system-` |
| Frontend | React 19, MUI v7, react-router v7, react-query v5, axios | `ams-enterprise-access-management` |
| Build | Vite 6, TypeScript 5.7, `tsc -b && vite build` | both repos |
| API errors | RFC 7807 problem+json, Idempotency-Key on writes | `ams-enterprise-access-management` |
| Styling | MUI createTheme, cssVariables, light/dark, WCAG 2.2 AA | `ams-enterprise-access-management` |

## Local development

### Backend

```bash
cd backend
uv venv && source .venv/bin/activate  # or .venv\Scripts\activate on Windows
uv pip install fastapi 'uvicorn[standard]' pydantic pydantic-settings kubernetes
export KUBECONFIG=~/.kube/linode-config  # point to your cluster
uvicorn app.main:app --reload --port 8000
```

### Frontend

```bash
cd frontend
npm install
npm run dev  # http://localhost:5173 (proxies /api to localhost:8000)
```

## Build the combined Docker image

The Dockerfile (at `deploy/k8s/README.md` — move to repo root to build) does a
multi-stage build: Node builds the frontend, Python installs the backend, and
the runtime serves the API on port 8000.

```bash
docker build -t saas-admin-dashboard:latest -f deploy/Dockerfile .
```

## Deploy to the cluster

```bash
# 1. The dashboard namespace + RBAC are created by k8s-cluster/bootstrap.sh
#    (or manually: kubectl apply -f ../k8s-cluster/dashboard-rbac.yaml)

# 2. Build and push the image to your registry, then update deployment.yaml
#    with the correct image reference.

# 3. Deploy:
kubectl apply -k deploy/k8s/

# 4. Access:
echo "http://$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[0].address}'):30000"
```

## API reference

| Method | Path | Description |
|---|---|---|
| GET | `/health` | Cluster connectivity check |
| GET | `/api/v1/projects` | List all managed projects + status |
| GET | `/api/v1/projects/{name}` | Project detail (pods, services, configmaps, secrets) |
| POST | `/api/v1/projects/{name}/start` | Scale deployments to 1 |
| POST | `/api/v1/projects/{name}/stop` | Scale deployments to 0 |
| POST | `/api/v1/projects/{name}/restart` | Rolling restart |
| DELETE | `/api/v1/projects/{name}` | Delete namespace permanently |
| GET | `/api/v1/projects/{name}/config/{cm}` | Read ConfigMap |
| PUT | `/api/v1/projects/{name}/config/{cm}` | Update ConfigMap (triggers rollout) |
| POST | `/api/v1/projects` | Create a new project |
| GET | `/api/v1/projects/{name}/logs/{pod}` | Get pod logs |

## Environment variables (backend)

| Variable | Default | Description |
|---|---|---|
| `DASH_KUBECONFIG_PATH` | (empty) | Path to kubeconfig. Empty = in-cluster or ~/.kube/config |
| `DASH_HOST` | `0.0.0.0` | Server bind host |
| `DASH_PORT` | `8000` | Server bind port |
| `DASH_DB_PATH` | `/data/dashboard.db` | SQLite path for metadata |
| `DASH_MANAGED_NAMESPACES` | `ems,quran,...` | Comma-separated namespaces to manage |
| `DASH_CORS_ORIGINS` | `http://localhost:5173,...` | Comma-separated CORS origins |
| `DASH_ENV` | `dev` | `dev` enables /docs, `prod` hides it |

## File structure

```
saas-admin-dashboard/
├── backend/
│   ├── app/
│   │   ├── main.py              ← app factory, lifespan, CORS, routers
│   │   ├── config.py            ← pydantic-settings (DASH_ prefix)
│   │   ├── core/
│   │   │   ├── k8s_client.py    ← kubernetes-python wrapper
│   │   │   └── deps.py          ← FastAPI dependencies
│   │   ├── routers/
│   │   │   ├── health.py        ← /health
│   │   │   ├── projects.py      ← GET /projects, GET /projects/{name}
│   │   │   ├── lifecycle.py     ← start/stop/restart/delete
│   │   │   ├── config.py        ← read/write ConfigMaps
│   │   │   ├── create.py        ← POST /projects (create new)
│   │   │   └── logs.py          ← pod logs
│   │   ├── schemas/project.py   ← Pydantic DTOs
│   │   └── services/
│   │       ├── project_service.py   ← list/detail logic
│   │       ├── lifecycle_service.py ← start/stop/restart/delete
│   │       └── manifest_builder.py  ← generate K8s manifests for new projects
│   ├── pyproject.toml
│   └── Dockerfile
├── frontend/
│   ├── src/
│   │   ├── App.tsx              ← routes, layout, nav
│   │   ├── main.tsx             ← providers (query, theme, router)
│   │   ├── theme.ts             ← MUI createTheme
│   │   ├── api/client.ts        ← axios + idempotency + error normalization
│   │   ├── pages/
│   │   │   ├── DashboardPage.tsx     ← project grid
│   │   │   ├── ProjectDetailPage.tsx ← pods, services, config, lifecycle
│   │   │   ├── CreateProjectPage.tsx ← new project form
│   │   │   └── SettingsPage.tsx      ← cluster status
│   │   └── components/
│   │       └── ProjectCard.tsx       ← status badge + summary
│   ├── package.json, tsconfig.json, vite.config.ts
│   └── index.html
├── deploy/
│   ├── k8s/
│   │   ├── deployment.yaml      ← Deployment + NodePort Service (port 30000)
│   │   ├── kustomization.yaml
│   │   └── README.md            ← (contains the Dockerfile content)
└── README.md                    ← this file
```
