import { formatDistanceToNow, format, isToday, isYesterday } from 'date-fns';

export function fDate(date) {
  return format(new Date(date), 'dd MMM yyyy');
}

export function fDateTime(date) {
  return format(new Date(date), 'dd MMM yyyy HH:mm');
}

export function fToNow(date) {
  return formatDistanceToNow(new Date(date), { addSuffix: true });
}

export function fDateString(date) {
  if (isToday(new Date(date))) return 'Today';
  if (isYesterday(new Date(date))) return 'Yesterday';
  return format(new Date(date), 'dd MMM yyyy');
}
