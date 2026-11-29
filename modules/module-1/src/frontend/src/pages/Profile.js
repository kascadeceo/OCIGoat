import { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import * as Yup from 'yup';
import { useFormik, Form, FormikProvider } from 'formik';
import { Container, Typography, TextField, Stack, Card, CardContent } from '@mui/material';
import { LoadingButton } from '@mui/lab';
import Page from '../components/Page';
import { getUser, setToken } from '../sections/auth/AuthService';
import httpService from '../common/httpService';

export default function Profile() {
  const navigate = useNavigate();
  const user = getUser();

  const ProfileSchema = Yup.object().shape({
    name: Yup.string().required('Name is required'),
    email: Yup.string().email('Invalid email').required('Email is required'),
  });

  const formik = useFormik({
    initialValues: {
      name: user?.name || '',
      email: user?.email || '',
    },
    validationSchema: ProfileSchema,
    onSubmit: (values, { setSubmitting }) => {
      httpService
        .post('/change-profile', {
          name: values.name,
          email: values.email,
        })
        .then((response) => {
          const updatedUser = { ...user, name: values.name, email: values.email };
          setToken(updatedUser);
          setSubmitting(false);
        })
        .catch((error) => {
          console.error(error);
          setSubmitting(false);
        });
    },
  });

  const { errors, touched, isSubmitting, handleSubmit, getFieldProps } = formik;

  return (
    <Page title="Profile">
      <Container>
        <Typography variant="h4" sx={{ mb: 3 }}>
          Profile
        </Typography>
        <Card>
          <CardContent>
            <FormikProvider value={formik}>
              <Form autoComplete="off" noValidate onSubmit={handleSubmit}>
                <Stack spacing={3}>
                  <TextField
                    fullWidth
                    label="Name"
                    {...getFieldProps('name')}
                    error={Boolean(touched.name && errors.name)}
                    helperText={touched.name && errors.name}
                  />
                  <TextField
                    fullWidth
                    label="Email"
                    {...getFieldProps('email')}
                    error={Boolean(touched.email && errors.email)}
                    helperText={touched.email && errors.email}
                  />
                  <LoadingButton fullWidth size="large" type="submit" variant="contained" loading={isSubmitting}>
                    Save Changes
                  </LoadingButton>
                </Stack>
              </Form>
            </FormikProvider>
          </CardContent>
        </Card>
      </Container>
    </Page>
  );
}
