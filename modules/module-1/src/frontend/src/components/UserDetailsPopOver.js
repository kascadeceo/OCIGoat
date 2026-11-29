import { useState, useRef } from 'react';
import { Box, Popover, Typography, IconButton, Stack, Avatar } from '@mui/material';
import { getUser, removeToken } from '../sections/auth/AuthService';
import { useNavigate } from 'react-router-dom';

export default function UserDetailsPopOver() {
  const anchorRef = useRef(null);
  const [open, setOpen] = useState(false);
  const navigate = useNavigate();
  const user = getUser();

  const handleLogout = () => {
    removeToken();
    navigate('/home');
  };

  return (
    <>
      <IconButton ref={anchorRef} onClick={() => setOpen(true)}>
        <Avatar sx={{ width: 32, height: 32, bgcolor: 'primary.main' }}>
          {user?.name ? user.name.charAt(0).toUpperCase() : 'U'}
        </Avatar>
      </IconButton>

      <Popover
        open={open}
        anchorEl={anchorRef.current}
        onClose={() => setOpen(false)}
        anchorOrigin={{ vertical: 'bottom', horizontal: 'right' }}
        transformOrigin={{ vertical: 'top', horizontal: 'right' }}
        PaperProps={{
          sx: { mt: 1.5, ml: 0.75, width: 200 },
        }}
      >
        <Box sx={{ my: 1.5, px: 2.5 }}>
          <Typography variant="subtitle2" noWrap>
            {user?.name || 'User'}
          </Typography>
          <Typography variant="body2" sx={{ color: 'text.secondary' }} noWrap>
            {user?.email || ''}
          </Typography>
        </Box>
        <Box sx={{ p: 1 }}>
          <Stack spacing={0.5}>
            <Typography
              component="button"
              variant="body2"
              onClick={() => { setOpen(false); navigate('/dashboard/profile'); }}
              sx={{
                textAlign: 'left',
                border: 'none',
                background: 'none',
                cursor: 'pointer',
                p: 1,
                borderRadius: 1,
                width: '100%',
                '&:hover': { bgcolor: 'action.hover' },
              }}
            >
              Profile
            </Typography>
            <Typography
              component="button"
              variant="body2"
              onClick={handleLogout}
              sx={{
                textAlign: 'left',
                border: 'none',
                background: 'none',
                cursor: 'pointer',
                p: 1,
                borderRadius: 1,
                width: '100%',
                '&:hover': { bgcolor: 'action.hover' },
              }}
            >
              Logout
            </Typography>
          </Stack>
        </Box>
      </Popover>
    </>
  );
}
