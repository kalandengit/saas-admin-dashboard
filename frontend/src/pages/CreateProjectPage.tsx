import { useState } from 'react';
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { useNavigate } from 'react-router';
import {
  Box, Typography, TextField, Button, Paper, Alert, Stack, Divider,
} from '@mui/material';
import { apiClient, type CreateProjectRequest } from '../api/client';

export function CreateProjectPage() {
  const navigate = useNavigate();
  const queryClient = useQueryClient();
  const [form, setForm] = useState<CreateProjectRequest>({
    name: '',
    image: '',
    port: 8080,
    node_port: 30084,
    replicas: 1,
    env_vars: {},
    secret_vars: {},
  });
  const [envText, setEnvText] = useState('KEY=value\nANOTHER=value2');
  const [secretText, setSecretText] = useState('SECRET_KEY=replace-me');
  const [error, setError] = useState('');

  const mutation = useMutation({
    mutationFn: (req: CreateProjectRequest) => apiClient.createProject(req),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['projects'] });
      navigate('/');
    },
    onError: (e: Error) => setError(e.message),
  });

  const parseEnv = (text: string): Record<string, string> => {
    const result: Record<string, string> = {};
    for (const line of text.split('\n')) {
      const trimmed = line.trim();
      if (!trimmed || trimmed.startsWith('#')) continue;
      const [key, ...rest] = trimmed.split('=');
      if (key) result[key.trim()] = rest.join('=').trim();
    }
    return result;
  };

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    setError('');
    mutation.mutate({
      ...form,
      env_vars: parseEnv(envText),
      secret_vars: parseEnv(secretText),
    });
  };

  return (
    <Box sx={{ maxWidth: 640 }}>
      <Typography variant="h4" gutterBottom>Create New Project</Typography>
      {error && <Alert severity="error" sx={{ mb: 2 }}>{error}</Alert>}
      <Paper sx={{ p: 3 }}>
        <form onSubmit={handleSubmit}>
          <Stack spacing={2}>
            <TextField label="Project name (namespace)" required value={form.name}
              onChange={(e) => setForm({ ...form, name: e.target.value })}
              helperText="Lowercase, alphanumeric, hyphens. Becomes the K8s namespace." />
            <TextField label="Container image" required value={form.image}
              onChange={(e) => setForm({ ...form, image: e.target.value })}
              helperText="e.g. my-registry/my-app:latest" />
            <Stack direction="row" spacing={2}>
              <TextField label="Container port" type="number" value={form.port}
                onChange={(e) => setForm({ ...form, port: parseInt(e.target.value) || 8080 })} />
              <TextField label="NodePort" type="number" value={form.node_port}
                onChange={(e) => setForm({ ...form, node_port: parseInt(e.target.value) || 30084 })}
                helperText="30000-32767" />
              <TextField label="Replicas" type="number" value={form.replicas}
                onChange={(e) => setForm({ ...form, replicas: parseInt(e.target.value) || 1 })} />
            </Stack>
            <Divider>Environment variables (ConfigMap)</Divider>
            <TextField multiline rows={4} value={envText} onChange={(e) => setEnvText(e.target.value)}
              helperText="KEY=value per line" />
            <Divider>Secret variables (K8s Secret)</Divider>
            <TextField multiline rows={4} value={secretText} onChange={(e) => setSecretText(e.target.value)}
              helperText="KEY=value per line — stored as K8s Secret" />
            <Stack direction="row" spacing={2}>
              <Button type="submit" variant="contained" size="large" loading={mutation.isPending}>
                Create Project
              </Button>
              <Button variant="outlined" size="large" onClick={() => navigate('/')}>Cancel</Button>
            </Stack>
          </Stack>
        </form>
      </Paper>
    </Box>
  );
}
