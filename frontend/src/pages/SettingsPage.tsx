import { useQuery } from '@tanstack/react-query';
import { Box, Typography, CircularProgress, Alert, Card, CardContent, Stack, Chip } from '@mui/material';
import { apiClient } from '../api/client';

export function SettingsPage() {
  const { data: health, isLoading, error } = useQuery({
    queryKey: ['health'],
    queryFn: apiClient.health,
    refetchInterval: 10_000,
  });

  if (isLoading) return <CircularProgress />;
  if (error) return <Alert severity="error">{(error as Error).message}</Alert>;

  return (
    <Box sx={{ maxWidth: 640 }}>
      <Typography variant="h4" gutterBottom>Cluster Settings</Typography>
      <Card>
        <CardContent>
          <Stack spacing={2}>
            <Typography variant="h6">Cluster Connection</Typography>
            <Stack direction="row" spacing={1} alignItems="center">
              <Chip
                label={health?.cluster_connected ? '● Connected' : '⚠ Disconnected'}
                color={health?.cluster_connected ? 'success' : 'error'}
              />
              <Chip label={`Nodes: ${health?.node_count || 0}`} variant="outlined" />
            </Stack>
            <Typography variant="body2" color="text.secondary">
              The dashboard communicates with the Kubernetes API via an in-cluster
              ServiceAccount with cluster-admin RBAC. If disconnected, verify the
              dashboard pod is running and the ServiceAccount token is mounted.
            </Typography>
          </Stack>
        </CardContent>
      </Card>
    </Box>
  );
}
