/// Formats [value] as a Korean Won string (e.g., `1,000원`).
///
/// Negative values are prefixed with `-` (e.g., `-500원`).
String won(int value) {
  final digits = value.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) {
      buffer.write(',');
    }
    buffer.write(digits[i]);
  }
  return '${value < 0 ? '-' : ''}${buffer.toString()}원';
}
