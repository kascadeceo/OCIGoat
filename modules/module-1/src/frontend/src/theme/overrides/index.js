import Button from './Button';
import Card from './Card';
import Input from './Input';
import Paper from './Paper';
import Typography from './Typography';
import CssBaseline from './CssBaseline';

export default function ComponentsOverrides(theme) {
  return Object.assign(
    Button(theme),
    Card(theme),
    Input(theme),
    Paper(theme),
    Typography(theme),
    CssBaseline(theme)
  );
}
