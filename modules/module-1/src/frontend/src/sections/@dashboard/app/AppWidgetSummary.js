import PropTypes from 'prop-types';
import { Card, Typography, Box } from '@mui/material';
import { fNumber } from '../../utils/formatNumber';

AppWidgetSummary.propTypes = {
  chartColor: PropTypes.string,
  title: PropTypes.string,
  total: PropTypes.number,
  color: PropTypes.string,
};

export default function AppWidgetSummary({ title, total, color = 'primary', sx, ...other }) {
  return (
    <Card
      sx={{
        py: 3,
        px: 2,
        boxShadow: 0,
        textAlign: 'center',
        color: (theme) => theme.palette[color].darker,
        bgcolor: (theme) => theme.palette[color].lighter,
        ...sx,
      }}
      {...other}
    >
      <Typography variant="h3">{fNumber(total)}</Typography>
      <Typography variant="subtitle2" sx={{ opacity: 0.72 }}>
        {title}
      </Typography>
    </Card>
  );
}
