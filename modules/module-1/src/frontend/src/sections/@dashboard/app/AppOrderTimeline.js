import PropTypes from 'prop-types';
import { Card, Typography, Timeline, TimelineDot, TimelineItem, TimelineContent, TimelineSeparator, TimelineConnector } from '@mui/lab';
import { CardHeader, Box } from '@mui/material';

AppOrderTimeline.propTypes = {
  title: PropTypes.string,
  list: PropTypes.array,
};

export default function AppOrderTimeline({ title, list, ...other }) {
  return (
    <Card {...other}>
      <CardHeader title={title} />
      <Box sx={{ pl: 3, pr: 3, pb: 3 }}>
        <Timeline>
          {list.map((item, index) => (
            <TimelineItem key={item.id}>
              <TimelineSeparator>
                <TimelineDot
                  sx={{
                    bgcolor: 'primary.main',
                  }}
                />
                {index < list.length - 1 && <TimelineConnector />}
              </TimelineSeparator>
              <TimelineContent>
                <Typography variant="body2">{item.title}</Typography>
              </TimelineContent>
            </TimelineItem>
          ))}
        </Timeline>
      </Box>
    </Card>
  );
}
