import PropTypes from 'prop-types';
import { Box, Drawer, Typography, Divider } from '@mui/material';
import { useLocation, useNavigate } from 'react-router-dom';
import Iconify from '../../components/Iconify';
import NavSection from '../../components/NavSection';

const NAV_CONFIG = [
  {
    title: 'dashboard',
    path: '/dashboard/app',
    icon: <Iconify icon="eva:pie-chart-2-fill" />,
  },
  {
    title: 'posts',
    path: '/dashboard/posts',
    icon: <Iconify icon="eva:file-text-fill" />,
  },
  {
    title: 'new post',
    path: '/dashboard/newpost',
    icon: <Iconify icon="eva:plus-circle-fill" />,
  },
  {
    title: 'user',
    path: '/dashboard/user',
    icon: <Iconify icon="eva:people-fill" />,
  },
  {
    title: 'profile',
    path: '/dashboard/profile',
    icon: <Iconify icon="eva:person-fill" />,
  },
];

DashboardSidebar.propTypes = {
  isOpenSidebar: PropTypes.bool,
  onCloseSidebar: PropTypes.func,
};

export default function DashboardSidebar({ isOpenSidebar, onCloseSidebar }) {
  const { pathname } = useLocation();

  return (
    <Drawer
      open={isOpenSidebar}
      onClose={onCloseSidebar}
      PaperProps={{
        sx: { width: 260, bgcolor: 'background.default' },
      }}
      variant="temporary"
      sx={{ display: { lg: 'none' } }}
    >
      <Box sx={{ px: 2.5, py: 3 }}>
        <Typography variant="h6" sx={{ color: 'primary.main' }}>
          OCIGoat
        </Typography>
      </Box>
      <Divider />
      <NavSection navConfig={NAV_CONFIG} />
    </Drawer>
  );
}
