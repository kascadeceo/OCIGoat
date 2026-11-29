import { GlobalStyles } from '@mui/material';

export function BaseOptionChartStyle() {
  return (
    <GlobalStyles
      styles={{
        '&.apexcharts-canvas': {
          '.apexcharts-tooltip': {
            borderRadius: '8px !important',
            boxShadow: '0 8px 16px 0 rgba(145, 158, 171, 0.24)',
          },
          '.apexcharts-tooltip-title': {
            borderBottom: '1px solid rgba(145, 158, 171, 0.24)',
          },
        },
      }}
    />
  );
}
