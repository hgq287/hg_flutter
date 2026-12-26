int compareSemver(String a, String b) {
  List<int> parse(String raw) {
    final clean = raw.split('-').first.split('+').first.trim();
    final parts = clean.split('.');
    return List<int>.generate(
      3,
      (i) => i < parts.length ? (int.tryParse(parts[i]) ?? 0) : 0,
    );
  }

  final left = parse(a);
  final right = parse(b);
  for (var i = 0; i < 3; i++) {
    if (left[i] != right[i]) {
      return left[i].compareTo(right[i]);
    }
  }
  return 0;
}

bool isVersionBelow(String currentVersion, String minimumVersion) {
  return compareSemver(currentVersion, minimumVersion) < 0;
}
