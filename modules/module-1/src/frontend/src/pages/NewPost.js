import { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { Container, Typography, TextField, Stack, Card, CardContent } from '@mui/material';
import { LoadingButton } from '@mui/lab';
import ReactQuill from 'react-quill-new';
import 'react-quill-new/dist/quill.snow.css';
import Page from '../components/Page';
import { getUser } from '../sections/auth/AuthService';
import httpService from '../common/httpService';

export default function NewPost() {
  const navigate = useNavigate();
  const user = getUser();
  const [title, setTitle] = useState('');
  const [content, setContent] = useState('');

  const handleSubmit = () => {
    httpService
      .post('/save-post', {
        title,
        content,
        author: user?.name || '',
        email: user?.email || '',
        image: '',
      })
      .then(() => {
        navigate('/dashboard/posts');
      })
      .catch((error) => {
        console.error(error);
      });
  };

  return (
    <Page title="New Post">
      <Container>
        <Typography variant="h4" sx={{ mb: 3 }}>
          New Post
        </Typography>
        <Card>
          <CardContent>
            <Stack spacing={3}>
              <TextField
                fullWidth
                label="Post Title"
                value={title}
                onChange={(e) => setTitle(e.target.value)}
              />
              <ReactQuill theme="snow" value={content} onChange={setContent} />
              <LoadingButton
                fullWidth
                size="large"
                type="button"
                variant="contained"
                onClick={handleSubmit}
              >
                Create Post
              </LoadingButton>
            </Stack>
          </CardContent>
        </Card>
      </Container>
    </Page>
  );
}
