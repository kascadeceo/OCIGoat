import { useEffect, useState } from 'react';
import { Grid, Container, Typography, Card, CardContent } from '@mui/material';
import { getUser } from '../sections/auth/AuthService';
import Page from '../components/Page';
import httpService from '../common/httpService';

export default function DashboardApp() {
  const [newChartLabel, setNewChartLabel] = useState([]);
  const [newChartData, setNewChartData] = useState([]);
  const [newChartRecentUsersName, setNewChartRecentUsersName] = useState([]);
  const [totalPostsTab, setTotalPostsTab] = useState(0);
  const [totalUsersTab, setTotalUsersTab] = useState(0);
  const [recentPostsTab, setRecentPostsTab] = useState(0);

  const user = getUser();
  const name = user !== 'undefined' && user ? user.name : '';

  useEffect(() => {
    httpService
      .get('/get-dashboard')
      .then((response) => {
        const posts = response.data.recent_posts || [];
        const counts = Array(12).fill(0);
        posts.forEach((p) => { const month = new Date(p.date).getMonth(); if (!Number.isNaN(month)) counts[month] += 1; });
        setRecentPostsTab(counts[new Date().getMonth()]);
        setNewChartLabel(['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec']);
        setNewChartData(counts);
        setTotalPostsTab(response.data.total_posts);
        setTotalUsersTab(response.data.total_users);
        setNewChartRecentUsersName((response.data.all_users || []).map((u) => u.name));
      })
      .catch((error) => {
        console.error('Dashboard error', error);
      });
  }, []);

  return (
    <Page title="Dashboard">
      <Container maxWidth="xl">
        <Typography variant="h4" sx={{ mb: 5 }}>
          Welcome back, {name}
        </Typography>

        <Grid container spacing={3}>
          <Grid item xs={12} sm={6} md={3}>
            <Card sx={{ display: 'flex', alignItems: 'center', p: 3 }}>
              <CardContent>
                <Typography variant="subtitle2" gutterBottom>
                  Total Posts
                </Typography>
                <Typography variant="h3">{totalPostsTab}</Typography>
              </CardContent>
            </Card>
          </Grid>

          <Grid item xs={12} sm={6} md={3}>
            <Card sx={{ display: 'flex', alignItems: 'center', p: 3 }}>
              <CardContent>
                <Typography variant="subtitle2" gutterBottom>
                  Total Users
                </Typography>
                <Typography variant="h3">{totalUsersTab}</Typography>
              </CardContent>
            </Card>
          </Grid>

          <Grid item xs={12} sm={6} md={3}>
            <Card sx={{ display: 'flex', alignItems: 'center', p: 3 }}>
              <CardContent>
                <Typography variant="subtitle2" gutterBottom>
                  Recent Users
                </Typography>
                <Typography variant="h3">{newChartRecentUsersName ? newChartRecentUsersName.length : 0}</Typography>
              </CardContent>
            </Card>
          </Grid>

          <Grid item xs={12} sm={6} md={3}>
            <Card sx={{ display: 'flex', alignItems: 'center', p: 3 }}>
              <CardContent>
                <Typography variant="subtitle2" gutterBottom>
                  Recent Posts
                </Typography>
                <Typography variant="h3">{recentPostsTab}</Typography>
              </CardContent>
            </Card>
          </Grid>

          <Grid item xs={12} md={6} lg={8}>
            <Card sx={{ p: 3 }}>
              <Typography variant="h6" gutterBottom>
                Post Analytics
              </Typography>
              <Typography variant="body2" color="text.secondary">
                Monthly post data: {newChartData.join(', ')}
              </Typography>
            </Card>
          </Grid>

          <Grid item xs={12} md={6} lg={4}>
            <Card sx={{ p: 3 }}>
              <Typography variant="h6" gutterBottom>
                Recent Users
              </Typography>
              {newChartRecentUsersName &&
                newChartRecentUsersName.slice(0, 5).map((u, i) => (
                  <Typography key={i} variant="body2">
                    {u}
                  </Typography>
                ))}
            </Card>
          </Grid>
        </Grid>
      </Container>
    </Page>
  );
}
