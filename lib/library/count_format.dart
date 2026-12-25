/// A count with thousands commas.
String formatCount(int count) {
  final digits = '$count';
  final out = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return out.toString();
}

/// A count's share of [total] in whole percent; a share too small to round
/// to 1% still shows it is there.
String formatShare(int count, int total) {
  final percent = total == 0 ? 0.0 : count / total * 100;
  return percent > 0 && percent < 1 ? '<1%' : '${percent.round()}%';
}

/// "1 title", "3 titles", "1,200 users". Only for words that take an s.
String formatCountOf(int count, String word) =>
    count == 1 ? '1 $word' : '${formatCount(count)} ${word}s';
