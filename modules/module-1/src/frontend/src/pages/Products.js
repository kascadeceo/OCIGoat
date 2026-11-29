import { Container, Typography, Card, CardContent, Grid } from '@mui/material';
import Page from '../components/Page';

export default function Products() {
  return (
    <Page title="Products">
      <Container>
        <Typography variant="h4" sx={{ mb: 3 }}>
          Products
        </Typography>
        <Grid container spacing={3}>
          <Grid item xs={12}>
            <Card>
              <CardContent>
                <Typography variant="h6" color="text.secondary">
                  Products section coming soon
                </Typography>
              </CardContent>
            </Card>
          </Grid>
        </Grid>
      </Container>
    </Page>
  );
}
