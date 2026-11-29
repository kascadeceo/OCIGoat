import { useEffect, useState } from 'react';
import { Container, Typography, Card, CardContent, CardMedia, Box } from '@mui/material';
import { useParams } from 'react-router-dom';
import Page from '../components/Page';
import httpService from '../common/httpService';
import { getUser } from '../sections/auth/AuthService';

export default function Blogpost() {
  const { id } = useParams();
  const [post, setPost] = useState(null);
  const user = getUser();

  useEffect(() => {
    httpService
      .post('/list-posts', {
        authLevel: user?.authLevel || '',
        email: user?.email || '',
        postStatus: 'all',
      })
      .then((response) => {
        const found = response.data.posts.find((p) => p.id === id);
        setPost(found);
      })
      .catch((error) => {
        console.error(error);
      });
  }, [id, user]);

  if (!post) {
    return (
      <Page title="Loading...">
        <Container>
          <Typography>Loading post...</Typography>
        </Container>
      </Page>
    );
  }

  return (
    <Page title={post.title}>
      <Container>
        <Card>
          <CardMedia
            component="img"
            height="300"
            image={post.image || '/react/static/placeholder.png'}
            alt={post.title}
          />
          <CardContent>
            <Typography variant="h3" gutterBottom>
              {post.title}
            </Typography>
            <Typography variant="subtitle2" color="text.secondary" gutterBottom>
              By {post.author} | {post.date}
            </Typography>
            <Box sx={{ mt: 3 }}>
              <div dangerouslySetInnerHTML={{ __html: post.content }} />
            </Box>
          </CardContent>
        </Card>
      </Container>
    </Page>
  );
}
