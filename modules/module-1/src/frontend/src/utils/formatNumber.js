import numeral from 'numeral';

export function fNumber(number) {
  return numeral(number).format();
}

export function fCurrency(number) {
  const format = number ? numeral(number).format('$0,0.00') : '';
  return result(format, '$0.00');
}

export function fPercent(number) {
  const format = number ? numeral(Number(number) / 100).format('0.0%') : '';
  return result(format, '0.0%');
}

export function fShortenNumber(number) {
  const format = number ? numeral(number).format('0.00a') : '';
  return result(format, '');
}

export function fData(number) {
  const format = number ? numeral(number).format('0.0 b') : '';
  return result(format, '0.0 b');
}

function result(format, placeholder) {
  return format === 'NaN' ? placeholder : format || placeholder;
}
