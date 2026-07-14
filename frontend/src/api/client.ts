import axios, { AxiosError } from 'axios';

// API client matching the AMS pattern: axios instance, idempotency keys on writes,
// RFC 7807 error normalization.
const api = axios.create({
  baseURL: '/api/v1',
  headers: { 'Content-Type': 'application/json' },
});

// Request interceptor: add Idempotency-Key on POST/PUT/PATCH/DELETE
api.interceptors.request.use((config) => {
  const method = (config.method || 'get').toLowerCase();
  if (['post', 'put', 'patch', 'delete'].includes(method)) {
    if (!config.headers['Idempotency-Key']) {
      config.headers['Idempotency-Key'] = crypto.randomUUID();
    }
  }
  return config;
});

// Response interceptor: normalize errors into a typed Problem
export interface Problem {
  type: string;
  title: string;
  status: number;
  detail: string;
  instance?: string;
}

api.interceptors.response.use(
  (response) => response,
  (error: AxiosError<{ detail?: string }>) => {
    const problem: Problem = {
      type: error.config?.url || 'unknown',
      title: error.name || 'Error',
      status: error.response?.status || 0,
      detail: error.response?.data?.detail || error.message || 'Network error',
      instance: error.config?.url,
    };
    return Promise.reject(problem);
  }
);

// API helpers
export interface ProjectSummary {
  name: string;
  namespace: string;
  status: 'running' | 'stopped' | 'error' | 'not-deployed' | 'no-runtime';
  replicas: string;
  node_port: number | null;
  deployments: number;
  pods: number;
}

export interface ProjectDetail extends ProjectSummary {
  deployments: Array<{ name: string; replicas: string; image: string }>;
  pods: Array<{ name: string; status: string; ready: string; restarts: number; age: string; node: string }>;
  services: Array<{ name: string; type: string; ports: string[]; cluster_ip: string }>;
  configmaps: string[];
  secrets: string[];
  node_port: number | null;
}

export const apiClient = {
  listProjects: () => api.get<ProjectSummary[]>('/projects').then((r) => r.data),
  getProject: (name: string) => api.get<ProjectDetail>(`/projects/${name}`).then((r) => r.data),
  startProject: (name: string) => api.post(`/projects/${name}/start`).then((r) => r.data),
  stopProject: (name: string) => api.post(`/projects/${name}/stop`).then((r) => r.data),
  restartProject: (name: string) => api.post(`/projects/${name}/restart`).then((r) => r.data),
  deleteProject: (name: string) => api.delete(`/projects/${name}`).then((r) => r.data),
  getConfig: (name: string, cm: string) => api.get(`/projects/${name}/config/${cm}`).then((r) => r.data),
  updateConfig: (name: string, cm: string, data: Record<string, string>) =>
    api.put(`/projects/${name}/config/${cm}`, { configmap_name: cm, data }).then((r) => r.data),
  getLogs: (name: string, pod: string, tail = 100) =>
    axios.get<string>(`/api/v1/projects/${name}/logs/${pod}?tail_lines=${tail}`, { responseType: 'text' }).then((r) => r.data),
  createProject: (req: CreateProjectRequest) => api.post('/projects', req).then((r) => r.data),
  health: () => axios.get('/health').then((r) => r.data),
  // Billing
  getBillingStatus: () => api.get('/billing/status').then((r) => r.data),
  getPlans: () => api.get('/billing/plans').then((r) => r.data),
  createCheckout: (plan: string) => api.post('/billing/checkout', { plan }).then((r) => r.data),
  createPortal: () => api.post('/billing/portal').then((r) => r.data),
};

export interface CreateProjectRequest {
  name: string;
  image: string;
  port: number;
  node_port: number;
  replicas: number;
  env_vars: Record<string, string>;
  secret_vars: Record<string, string>;
}
