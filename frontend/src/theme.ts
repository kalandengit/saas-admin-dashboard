import { createTheme } from '@mui/material/styles';

// Theme matching the AMS frontend pattern: MUI v7, cssVariables, light/dark,
// Inter font, WCAG 2.2 AA contrast-checked severity colors.
export const theme = createTheme({
  cssVariables: true,
  colorSchemes: {
    light: {
      palette: {
        primary: { main: '#2563eb' },
        secondary: { main: '#7c3aed' },
        success: { main: '#16a34a' },
        error: { main: '#dc2626' },
        warning: { main: '#d97706' },
      },
    },
    dark: {
      palette: {
        primary: { main: '#3b82f6' },
        secondary: { main: '#8b5cf6' },
        success: { main: '#22c55e' },
        error: { main: '#ef4444' },
        warning: { main: '#f59e0b' },
      },
    },
  },
  shape: { borderRadius: 8 },
  spacing: 4,
  typography: {
    fontFamily: 'Inter, system-ui, sans-serif',
  },
  components: {
    MuiChip: {
      defaultProps: { variant: 'outlined' },
    },
  },
});
