import { Button, Typography, Box, Container } from '@mui/material';
import { Link as RouterLink } from 'react-router-dom';
import Page from '../components/Page';

export default function Page404() {
  return (
    <Page title="404 Page Not Found">
      <Box
        sx={{
          minHeight: '100vh',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
        }}
      >
        <Container maxWidth="md" sx={{ textAlign: 'center' }}>
          <Typography variant="h1" sx={{ fontSize: 120, color: 'primary.main' }}>
            404
          </Typography>
          <Typography variant="h4" sx={{ mb: 3 }}>
            Sorry, page not found!
          </Typography>
          <Typography variant="body1" sx={{ mb: 4, color: 'text.secondary' }}>
            The page you are looking for might have been removed, had its name changed, or is temporarily unavailable.
          </Typography>
          <Button variant="contained" size="large" component={RouterLink} to="/home">
            Go to Home
          </Button>
        </Container>
      </Box>
    </Page>
  );
}
