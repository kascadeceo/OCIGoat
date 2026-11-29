import { Icon } from '@iconify/react';

export default function Iconify({ icon, sx, ...other }) {
  return <Icon icon={icon} sx={{ ...sx }} {...other} />;
}
