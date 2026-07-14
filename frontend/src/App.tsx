import { Routes, Route, Link, NavLink } from 'react-router';
import { Box, AppBar, Toolbar, Typography, Container, Button } from '@mui/material';
import { Dashboard as DashboardIcon, Add as AddIcon, Settings as SettingsIcon, CreditCard as BillingIcon } from '@mui/icons-material';
import { DashboardPage } from './pages/DashboardPage';
import { ProjectDetailPage } from './pages/ProjectDetailPage';
import { CreateProjectPage } from './pages/CreateProjectPage';
import { SettingsPage } from './pages/SettingsPage';
import { BillingPage } from './pages/BillingPage';

const navStyle = ({ isActive }: { isActive: boolean }) => ({
  color: isActive ? 'primary.contrastText' : 'inherit',
  fontWeight: isActive ? 700 : 400,
  textDecoration: 'none',
  ml: 2,
});

export function App() {
  return (
    <Box sx={{ minHeight: '100vh', bgcolor: 'background.default' }}>
      <a href="#main" style={{ position: 'absolute', left: -9999, top: 'auto', width: 1, height: 1, overflow: 'hidden' }}>
        Skip to main content
      </a>
      <AppBar position="static">
        <Toolbar>
          <Typography variant="h6" component="h1" sx={{ flexGrow: 0, pr: 4 }}>
            🚀 SaaS Admin
          </Typography>
          <Box sx={{ flexGrow: 1 }}>
            <NavLink to="/" style={navStyle}>
              <Button color="inherit" startIcon={<DashboardIcon />}>Dashboard</Button>
            </NavLink>
            <NavLink to="/create" style={navStyle}>
              <Button color="inherit" startIcon={<AddIcon />}>New Project</Button>
            </NavLink>
            <NavLink to="/billing" style={navStyle}>
              <Button color="inherit" startIcon={<BillingIcon />}>Billing</Button>
            </NavLink>
            <NavLink to="/settings" style={navStyle}>
              <Button color="inherit" startIcon={<SettingsIcon />}>Settings</Button>
            </NavLink>
          </Box>
        </Toolbar>
      </AppBar>
      <Container maxWidth="xl" component="main" id="main" sx={{ py: 4 }}>
        <Routes>
          <Route path="/" element={<DashboardPage />} />
          <Route path="/projects/:name" element={<ProjectDetailPage />} />
          <Route path="/create" element={<CreateProjectPage />} />
          <Route path="/billing" element={<BillingPage />} />
          <Route path="/settings" element={<SettingsPage />} />
          <Route path="*" element={<DashboardPage />} />
        </Routes>
      </Container>
    </Box>
  );
}
