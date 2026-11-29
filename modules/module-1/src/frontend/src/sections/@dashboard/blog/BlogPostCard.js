import PropTypes from 'prop-types';
import { Card, CardContent, CardMedia, Typography, CardActions, Button } from '@mui/material';
import { Link as RouterLink } from 'react-router-dom';

BlogPostCard.propTypes = {
  post: PropTypes.object,
  index: PropTypes.number,
};

export function BlogPostCard({ post, index }) {
  const { id, title, author, image, date } = post;

  return (
    <Card>
      <CardMedia
        component="img"
        height="194"
        image={image || '/react/static/placeholder.png'}
        alt={title}
      />
      <CardContent>
        <Typography variant="h6" noWrap>
          {title}
        </Typography>
        <Typography variant="body2" color="text.secondary">
          {author} {date ? `| ${date}` : ''}
        </Typography>
      </CardContent>
      <CardActions>
        <Button size="small" component={RouterLink} to={`/blogpost/${id}`}>
          Read More
        </Button>
      </CardActions>
    </Card>
  );
}
