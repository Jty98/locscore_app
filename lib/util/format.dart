// 숫자·% 표시 도우미.

/// 0.5718 → "57%"
String pct(double p, {int digits = 0}) => '${(p * 100).toStringAsFixed(digits)}%';

/// -7.4 → "−7.4%p", 2.5 → "+2.5%p", 0 → "±0.0%p"
String signedPp(double pp, {int digits = 1}) {
  final v = pp.abs().toStringAsFixed(digits);
  if (double.parse(v) == 0) return '±$v%p';
  return '${pp > 0 ? '+' : '−'}$v%p';
}

/// 70.83 → "70.8"
String score1(double s) => s.toStringAsFixed(1);

/// 12345 → "12,345"
String thousands(int n) {
  final s = n.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return n < 0 ? '-$b' : b.toString();
}

/// 서버 주소의 부번 0 정리: "동일로 1414-0" → "동일로 1414", "상계동 333-0" → "상계동 333".
String cleanAddress(String a) => a.trim().replaceAllMapped(RegExp(r'(\d+)-0(?=\s|$)'), (m) => m[1]!);

/// 212 → "212m", 1000 → "1km", 1350 → "1.4km"
String distance(double m) {
  if (m < 1000) return '${m.round()}m';
  final km = m / 1000;
  return km == km.roundToDouble() ? '${km.round()}km' : '${km.toStringAsFixed(1)}km';
}

/// "2023-07" → "2023.07"
String ym(String s) => s.replaceAll('-', '.');
