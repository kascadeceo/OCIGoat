import { useState } from 'react';
import { useNavigate, Link as RouterLink } from 'react-router-dom';
import * as Yup from 'yup';
import { useFormik, Form, FormikProvider } from 'formik';
import { Stack, TextField, IconButton, InputAdornment, Box, Typography, Card, CardContent, CardMedia, Link, Button } from '@mui/material';
import { LoadingButton } from '@mui/lab';
import Iconify from '../components/Iconify';
import { setToken } from '../sections/auth/AuthService';
import httpService from '../common/httpService';

export default function Login() {
  const navigate = useNavigate();
  const [showPassword, setShowPassword] = useState(false);

  const LoginSchema = Yup.object().shape({
    email: Yup.string().email('Email must be a valid email address').required('Email is required'),
    password: Yup.string().required('Password is required'),
  });

  const formik = useFormik({
    initialValues: {
      email: '',
      password: '',
    },
    validationSchema: LoginSchema,
    onSubmit: (values, { setSubmitting }) => {
      httpService
        .post('/login', {
          email: values.email,
          password: values.password,
        })
        .then((response) => {
          const data = response.data;
          if (data.user && data.user.token) {
            setToken(data.user);
            navigate('/dashboard/app');
          }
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
    <Box sx={{ minHeight: '100vh', display: 'flex', alignItems: 'center', justifyContent: 'center', bgcolor: 'background.default' }}>
      <Card sx={{ maxWidth: 480, width: '100%', m: 2 }}>
        <CardMedia
          component="img"
          height="200"
          image="/react/static/images/login.jpg"
          alt="OCIGoat Login"
        />
        <CardContent sx={{ p: 4 }}>
          <Typography variant="h4" gutterBottom>
            Sign in to OCIGoat
          </Typography>
          <Typography variant="body2" sx={{ mb: 3, color: 'text.secondary' }}>
            Enter your details below
          </Typography>

          <FormikProvider value={formik}>
            <Form autoComplete="off" noValidate onSubmit={handleSubmit}>
              <Stack spacing={3}>
                <TextField
                  fullWidth
                  autoComplete="username"
                  type="email"
                  label="Email address"
                  {...getFieldProps('email')}
                  error={Boolean(touched.email && errors.email)}
                  helperText={touched.email && errors.email}
                />

                <TextField
                  fullWidth
                  autoComplete="current-password"
                  type={showPassword ? 'text' : 'password'}
                  label="Password"
                  {...getFieldProps('password')}
                  InputProps={{
                    endAdornment: (
                      <InputAdornment position="end">
                        <IconButton onClick={() => setShowPassword((prev) => !prev)} edge="end">
                          <Iconify icon={showPassword ? 'eva:eye-fill' : 'eva:eye-off-fill'} />
                        </IconButton>
                      </InputAdornment>
                    ),
                  }}
                  error={Boolean(touched.password && errors.password)}
                  helperText={touched.password && errors.password}
                />
              </Stack>

              <Stack direction="row" alignItems="center" justifyContent="space-between" sx={{ my: 2 }}>
                <Link component={RouterLink} variant="subtitle2" to="/reset-password" underline="hover">
                  Forgot password?
                </Link>
              </Stack>

              <LoadingButton fullWidth size="large" type="submit" variant="contained" loading={isSubmitting}>
                Login
              </LoadingButton>
            </Form>
          </FormikProvider>

          <Typography variant="body2" align="center" sx={{ mt: 3 }}>
            Don't have an account?{' '}
            <Link variant="subtitle2" component={RouterLink} to="/register" underline="hover">
              Get started
            </Link>
          </Typography>
        </CardContent>
      </Card>
    </Box>
  );
}
