import PropTypes from 'prop-types';
import { Box, IconButton, Toolbar, Typography, AppBar } from '@mui/material';
import MenuIcon from '@mui/icons-material/Menu';
import UserDetailsPopOver from '../../components/UserDetailsPopOver';
import Logo from '../../components/Logo';

DashboardNavbar.propTypes = {
  onOpenSidebar: PropTypes.func,
};

export default function DashboardNavbar({ onOpenSidebar }) {
  return (
    <AppBar position="absolute" sx={{ bgcolor: 'background.default', color: 'text.primary' }} elevation={0}>
      <Toolbar sx={{ justifyContent: 'space-between' }}>
        <IconButton onClick={onOpenSidebar} sx={{ mr: 1, color: 'text.primary', display: { lg: 'none' } }}>
          <MenuIcon />
        </IconButton>
        <Logo />
        <Box sx={{ flexGrow: 1 }} />
        <UserDetailsPopOver />
      </Toolbar>
    </AppBar>
  );
}
