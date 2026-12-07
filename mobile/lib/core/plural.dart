/// Polish plural form: 1 krasnal, 2-4 krasnale, 5+ krasnali (12-14 take the last form).
String plural(int n, String one, String few, String many) {
  if (n == 1) return one;
  final lastDigit = n % 10, lastTwo = n % 100;
  final isFew = lastDigit >= 2 && lastDigit <= 4 && (lastTwo < 12 || lastTwo > 14);
  return isFew ? few : many;
}
