import { useQuery } from '@tanstack/react-query';
import { useNavigate } from 'react-router';
import { Grid, CircularProgress, Alert, Typography, Box } from '@mui/material';
import { apiClient, type ProjectSummary } from '../api/client';
import { ProjectCard } from '../components/ProjectCard';

export function DashboardPage() {
  const navigate = useNavigate();
  const { data: projects, isLoading, error } = useQuery({
    queryKey: ['projects'],
    queryFn: apiClient.listProjects,
  });

  if (isLoading) return <CircularProgress aria-label="Loading projects" />;
  if (error) return <Alert severity="error">{(error as Error).message}</Alert>;

  const running = projects?.filter((p) => p.status === 'running').length || 0;
  const stopped = projects?.filter((p) => p.status === 'stopped').length || 0;

  return (
    <Box>
      <Typography variant="h4" gutterBottom>Projects</Typography>
      <Box sx={{ display: 'flex', gap: 3, mb: 3 }}>
        <Typography variant="body1">
          <strong>{projects?.length || 0}</strong> total ·
          <strong style={{ color: 'success.main' }}> {running} running</strong> ·
          <strong style={{ color: 'warning.main' }}> {stopped} stopped</strong>
        </Typography>
      </Box>
      <Grid container spacing={3}>
        {projects?.map((p: ProjectSummary) => (
          <Grid key={p.namespace} size={{ xs: 12, sm: 6, md: 4, lg: 3 }}>
            <ProjectCard project={p} onClick={() => navigate(`/projects/${p.namespace}`)} />
          </Grid>
        ))}
      </Grid>
    </Box>
  );
}
