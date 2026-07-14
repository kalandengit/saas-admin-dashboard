import { Card, CardContent, CardActions, Button, Typography, Chip, Stack } from '@mui/material';
import type { ProjectSummary } from '../api/client';

const statusColor = (status: string) =>
  status === 'running' ? 'success' : status === 'stopped' ? 'warning' : status === 'error' ? 'error' : 'default';

export function ProjectCard({ project, onClick }: { project: ProjectSummary; onClick: () => void }) {
  return (
    <Card>
      <CardContent>
        <Stack direction="row" justifyContent="space-between" alignItems="center" sx={{ mb: 1 }}>
          <Typography variant="h6">{project.name}</Typography>
          <Chip
            label={project.status}
            color={statusColor(project.status) as 'success' | 'warning' | 'error' | 'default'}
            size="small"
          />
        </Stack>
        <Typography variant="body2" color="text.secondary">
          {project.deployments} deployment(s) · {project.pods} pod(s)
        </Typography>
        {project.replicas && (
          <Typography variant="body2">Replicas: {project.replicas}</Typography>
        )}
        {project.node_port && (
          <Typography variant="body2">
            External: <code>:{project.node_port}</code>
          </Typography>
        )}
      </CardContent>
      <CardActions>
        <Button size="small" onClick={onClick}>Manage</Button>
      </CardActions>
    </Card>
  );
}
