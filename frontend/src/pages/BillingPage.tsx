import { useQuery, useMutation } from '@tanstack/react-query';
import {
  Box, Typography, Card, CardContent, CardActions, Button, CircularProgress,
  Alert, Chip, Stack, Grid,
} from '@mui/material';
import { Check as CheckIcon } from '@mui/icons-material';
import { apiClient } from '../api/client';

interface PlanInfo {
  plan: string;
  price: string;
  max_projects: number;
  max_replicas: number;
}

interface SubscriptionStatus {
  plan: string;
  status: string;
  stripe_customer_id: string | null;
  current_period_end: number | null;
  max_projects: number;
  max_replicas: number;
}

export function BillingPage() {
  const { data: status, isLoading: statusLoading } = useQuery({
    queryKey: ['billing-status'],
    queryFn: () => apiClient.getBillingStatus(),
  });
  const { data: plans } = useQuery({
    queryKey: ['plans'],
    queryFn: () => apiClient.getPlans(),
  });

  const checkoutMut = useMutation({
    mutationFn: (plan: string) => apiClient.createCheckout(plan),
    onSuccess: (data: { checkout_url: string }) => {
      window.location.href = data.checkout_url;
    },
  });

  const portalMut = useMutation({
    mutationFn: () => apiClient.createPortal(),
    onSuccess: (data: { portal_url: string }) => {
      window.location.href = data.portal_url;
    },
  });

  if (statusLoading) return <CircularProgress />;

  const currentPlan = (status as SubscriptionStatus)?.plan || 'free';

  return (
    <Box sx={{ maxWidth: 960 }}>
      <Typography variant="h4" gutterBottom>Billing & Plans</Typography>

      {(status as SubscriptionStatus)?.status === 'active' && (
        <Alert severity="success" sx={{ mb: 3 }}>
          Your <strong>{currentPlan}</strong> plan is active.
          {currentPlan !== 'free' && (
            <Button size="small" onClick={() => portalMut.mutate()} loading={portalMut.isPending} sx={{ ml: 2 }}>
              Manage subscription
            </Button>
          )}
        </Alert>
      )}

      <Grid container spacing={3}>
        {(plans as PlanInfo[] | undefined)?.map((p) => (
          <Grid key={p.plan} size={{ xs: 12, sm: 6, md: 4 }}>
            <Card sx={{
              border: currentPlan === p.plan ? 2 : 0,
              borderColor: 'primary.main',
              height: '100%',
            }}>
              <CardContent>
                <Stack direction="row" justifyContent="space-between" alignItems="center">
                  <Typography variant="h5" textTransform="uppercase">{p.plan}</Typography>
                  {currentPlan === p.plan && <Chip label="Current" color="primary" size="small" />}
                </Stack>
                <Typography variant="h4" sx={{ my: 2 }}>{p.price}</Typography>
                <Stack spacing={1}>
                  <Typography variant="body2">
                    <CheckIcon fontSize="small" color="success" /> {p.max_projects === 999 ? 'Unlimited' : p.max_projects} projects
                  </Typography>
                  <Typography variant="body2">
                    <CheckIcon fontSize="small" color="success" /> {p.max_replicas} replicas per project
                  </Typography>
                </Stack>
              </CardContent>
              <CardActions>
                {p.plan === 'free' ? (
                  <Button disabled>Free forever</Button>
                ) : currentPlan === p.plan ? (
                  <Button disabled>Current plan</Button>
                ) : (
                  <Button
                    variant="contained"
                    fullWidth
                    onClick={() => checkoutMut.mutate(p.plan)}
                    loading={checkoutMut.isPending}
                  >
                    Upgrade to {p.plan}
                  </Button>
                )}
              </CardActions>
            </Card>
          </Grid>
        ))}
      </Grid>
    </Box>
  );
}
