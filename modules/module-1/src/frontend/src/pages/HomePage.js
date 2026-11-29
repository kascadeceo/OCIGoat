import { Box, Container, Typography, Button, Stack } from '@mui/material';
import { Link as RouterLink } from 'react-router-dom';
import Page from '../components/Page';
import Logo from '../components/Logo';

export default function HomePage() {
  return (
    <Page title="OCIGoat - A Damn Vulnerable Oracle Cloud Infrastructure">
      <Box
        sx={{
          minHeight: '100vh',
          display: 'flex',
          flexDirection: 'column',
          bgcolor: 'background.default',
        }}
      >
        <Box sx={{ py: 2, px: 3, display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
          <Logo />
          <Stack direction="row" spacing={2}>
            <Button component={RouterLink} to="/login" variant="outlined">
              Login
            </Button>
            <Button component={RouterLink} to="/register" variant="contained">
              Register
            </Button>
          </Stack>
        </Box>

        <Box
          sx={{
            flexGrow: 1,
            display: 'flex',
            flexDirection: 'column',
            alignItems: 'center',
            justifyContent: 'center',
            textAlign: 'center',
            px: 3,
          }}
        >
          <Typography variant="h2" sx={{ mb: 2, color: 'primary.main' }}>
            OCIGoat
          </Typography>
          <Typography variant="h5" sx={{ mb: 4, color: 'text.secondary', maxWidth: 600 }}>
            A Damn Vulnerable Oracle Cloud Infrastructure
          </Typography>
          <Typography variant="body1" sx={{ mb: 4, maxWidth: 500, color: 'text.secondary' }}>
            OCIGoat is a deliberately vulnerable Oracle Cloud Infrastructure environment for security practitioners to practice cloud pentesting and defensive auditing.
          </Typography>
          <Stack direction="row" spacing={2}>
            <Button component={RouterLink} to="/register" variant="contained" size="large">
              Get Started
            </Button>
            <Button component={RouterLink} to="/login" variant="outlined" size="large">
              Sign In
            </Button>
          </Stack>
        </Box>

        <Box sx={{ py: 3, textAlign: 'center' }}>
          <Typography variant="body2" color="text.secondary">
            Powered by Oracle Cloud Infrastructure | Built for Security Training
          </Typography>
        </Box>
      </Box>
    </Page>
  );
}
