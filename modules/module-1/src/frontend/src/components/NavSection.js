import PropTypes from 'prop-types';
import { useState } from 'react';
import { NavLink as RouterLink, useLocation } from 'react-router-dom';
import { Box, List, ListItemButton, ListItemIcon, ListItemText } from '@mui/material';

NavItem.propTypes = {
  item: PropTypes.object,
  active: PropTypes.func,
};

function NavItem({ item, active }) {
  const isActiveRoot = active(item.path);
  const { title, path, icon, info } = item;

  return (
    <ListItemButton
      component={RouterLink}
      to={path}
      sx={{
        height: 48,
        textTransform: 'capitalize',
        color: 'text.secondary',
        borderRadius: 1,
        typography: 'body2',
        ...(isActiveRoot && {
          color: 'primary.main',
          fontWeight: 'fontWeightMedium',
          bgcolor: 'action.selected',
        }),
      }}
    >
      <ListItemIcon
        sx={{
          width: 22,
          height: 22,
          color: 'inherit',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
        }}
      >
        {icon}
      </ListItemIcon>
      <ListItemText disableTypography primary={title} />
      {info && info}
    </ListItemButton>
  );
}

NavSection.propTypes = {
  navConfig: PropTypes.array,
};

export default function NavSection({ navConfig, ...other }) {
  const { pathname } = useLocation();
  const match = (path) => (path ? !!pathname.includes(path) : false);

  return (
    <Box {...other}>
      <List disablePadding>
        {navConfig.map((item) => (
          <NavItem key={item.title} item={item} active={match} />
        ))}
      </List>
    </Box>
  );
}
