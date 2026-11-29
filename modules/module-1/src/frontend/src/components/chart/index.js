import { merge } from 'lodash';
import ReactApexChart from 'react-apexcharts';
import { useTheme } from '@mui/material/styles';
import palette from '../../theme/palette';

const BASE_OPTIONS = {
  colors: [palette.primary.main, palette.secondary.main],
  chart: { toolbar: { show: false }, zoom: { enabled: false } },
  xaxis: {
    categories: ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'],
    axisBorder: { show: false },
    axisTicks: { show: false },
  },
  grid: { show: false },
  tooltip: { theme: 'light' },
  legend: { position: 'top', horizontalAlign: 'right' },
};

export default function BaseOptionChart({ options, series, type, width, height }) {
  const theme = useTheme();
  const mode = theme.palette.mode;

  const chartOptions = merge({}, BASE_OPTIONS, {
    chart: { type },
    theme: { mode },
    ...(mode === 'light'
      ? {}
      : {
          tooltip: { theme: 'dark' },
          xaxis: { labels: { style: { colors: theme.palette.text.secondary } } },
        }),
  });

  return (
    <ReactApexChart
      options={merge(chartOptions, options)}
      series={series}
      type={type}
      width={width}
      height={height}
    />
  );
}
