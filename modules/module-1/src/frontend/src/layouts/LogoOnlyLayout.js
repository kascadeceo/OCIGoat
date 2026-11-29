import { Link as RouterLink } from 'react-router-dom';
import { styled } from '@mui/material/styles';
import Logo from '../components/Logo';

const HeaderStyle = styled('header')({
  top: 0,
  left: 0,
  lineHeight: 0,
  width: '100%',
  position: 'absolute',
  padding: '20px 20px 0',
  display: 'flex',
  justifyContent: 'space-between',
});

export default function LogoOnlyLayout({ children }) {
  return (
    <HeaderStyle>
      <RouterLink to="/home">
        <Logo disabledLink />
      </RouterLink>
    </HeaderStyle>
  );
}
