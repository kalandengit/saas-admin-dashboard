import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { useParams, useNavigate } from 'react-router';
import {
  Box, Typography, Button, CircularProgress, Alert, Chip, Table, TableBody,
  TableCell, TableContainer, TableHead, TableRow, Paper, Stack, Dialog,
  DialogTitle, DialogContent, DialogActions, TextField, IconButton, Tab, Tabs,
} from '@mui/material';
import { PlayArrow, Stop, RestartAlt, Delete } from '@mui/icons-material';
import { useState } from 'react';
import { apiClient } from '../api/client';

function StatusChip({ status }: { status: string }) {
  const color = status === 'running' ? 'success' : status === 'stopped' ? 'warning' : status === 'error' ? 'error' : 'default';
  const icon = status === 'running' ? '●' : status === 'stopped' ? '○' : '⚠';
  return <Chip label={`${icon} ${status}`} color={color as 'success' | 'warning' | 'error' | 'default'} size="small" />;
}

export function ProjectDetailPage() {
  const { name } = useParams<{ name: string }>();
  const navigate = useNavigate();
  const queryClient = useQueryClient();
  const [tab, setTab] = useState(0);
  const [deleteOpen, setDeleteOpen] = useState(false);

  const { data: project, isLoading, error } = useQuery({
    queryKey: ['project', name],
    queryFn: () => apiClient.getProject(name!),
    enabled: !!name,
  });

  const startMut = useMutation({ mutationFn: () => apiClient.startProject(name!), onSuccess: () => queryClient.invalidateQueries({ queryKey: ['project', name] }) });
  const stopMut = useMutation({ mutationFn: () => apiClient.stopProject(name!), onSuccess: () => queryClient.invalidateQueries({ queryKey: ['project', name] }) });
  const restartMut = useMutation({ mutationFn: () => apiClient.restartProject(name!), onSuccess: () => queryClient.invalidateQueries({ queryKey: ['project', name] }) });
  const deleteMut = useMutation({
    mutationFn: () => apiClient.deleteProject(name!),
    onSuccess: () => navigate('/'),
  });

  if (isLoading) return <CircularProgress />;
  if (error) return <Alert severity="error">{(error as Error).message}</Alert>;
  if (!project) return <Alert severity="warning">Project not found</Alert>;

  return (
    <Box>
      <Stack direction="row" alignItems="center" spacing={2} sx={{ mb: 3 }}>
        <Typography variant="h4">{project.name}</Typography>
        <StatusChip status={project.status} />
        {project.node_port && (
          <Chip label={`:${project.node_port}`} variant="outlined" />
        )}
      </Stack>

      <Stack direction="row" spacing={1} sx={{ mb: 3 }}>
        <Button variant="contained" color="success" startIcon={<PlayArrow />} onClick={() => startMut.mutate()} loading={startMut.isPending}>Start</Button>
        <Button variant="contained" color="warning" startIcon={<Stop />} onClick={() => stopMut.mutate()} loading={stopMut.isPending}>Stop</Button>
        <Button variant="outlined" startIcon={<RestartAlt />} onClick={() => restartMut.mutate()} loading={restartMut.isPending}>Restart</Button>
        <Button variant="outlined" color="error" startIcon={<Delete />} onClick={() => setDeleteOpen(true)}>Delete</Button>
      </Stack>

      <Tabs value={tab} onChange={(_, v) => setTab(v)} sx={{ mb: 2 }}>
        <Tab label="Pods" />
        <Tab label="Services" />
        <Tab label="Config" />
      </Tabs>

      {tab === 0 && (
        <TableContainer component={Paper}>
          <Table>
            <TableHead>
              <TableRow>
                <TableCell>Name</TableCell><TableCell>Status</TableCell><TableCell>Ready</TableCell>
                <TableCell>Restarts</TableCell><TableCell>Age</TableCell><TableCell>Node</TableCell>
              </TableRow>
            </TableHead>
            <TableBody>
              {project.pods.map((pod) => (
                <TableRow key={pod.name}>
                  <TableCell>{pod.name}</TableCell>
                  <TableCell><StatusChip status={pod.status} /></TableCell>
                  <TableCell>{pod.ready}</TableCell>
                  <TableCell>{pod.restarts}</TableCell>
                  <TableCell>{pod.age}</TableCell>
                  <TableCell>{pod.node}</TableCell>
                </TableRow>
              ))}
            </TableBody>
          </Table>
        </TableContainer>
      )}

      {tab === 1 && (
        <TableContainer component={Paper}>
          <Table>
            <TableHead><TableRow><TableCell>Name</TableCell><TableCell>Type</TableCell><TableCell>Ports</TableCell><TableCell>Cluster IP</TableCell></TableRow></TableHead>
            <TableBody>
              {project.services.map((s) => (
                <TableRow key={s.name}>
                  <TableCell>{s.name}</TableCell><TableCell>{s.type}</TableCell>
                  <TableCell>{s.ports.join(', ')}</TableCell><TableCell>{s.cluster_ip}</TableCell>
                </TableRow>
              ))}
            </TableBody>
          </Table>
        </TableContainer>
      )}

      {tab === 2 && (
        <Box>
          <Typography variant="h6" gutterBottom>ConfigMaps</Typography>
          {project.configmaps.map((cm) => (
            <Chip key={cm} label={cm} sx={{ mr: 1, mb: 1 }} />
          ))}
          <Typography variant="h6" sx={{ mt: 2 }} gutterBottom>Secrets</Typography>
          {project.secrets.map((s) => (
            <Chip key={s} label={s} variant="outlined" sx={{ mr: 1, mb: 1 }} />
          ))}
        </Box>
      )}

      <Dialog open={deleteOpen} onClose={() => setDeleteOpen(false)}>
        <DialogTitle>Delete project "{name}"?</DialogTitle>
        <DialogContent>This will permanently delete the namespace and ALL resources in it. This cannot be undone.</DialogContent>
        <DialogActions>
          <Button onClick={() => setDeleteOpen(false)}>Cancel</Button>
          <Button color="error" variant="contained" onClick={() => deleteMut.mutate()} loading={deleteMut.isPending}>Delete permanently</Button>
        </DialogActions>
      </Dialog>
    </Box>
  );
}
