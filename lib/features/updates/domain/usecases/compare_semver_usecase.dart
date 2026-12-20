/// Pure domain use case for comparing semantic versions (`major.minor.patch`).
final class CompareSemVerUseCase {
  const CompareSemVerUseCase();

  /// Returns `true` when [latest] is strictly newer than [current].
  bool isNewer({required String current, required String latest}) =>
      compare(latest, current) > 0;

  /// Compares two semantic version strings ignoring `v`/`V` prefixes and
  /// `-prerelease`/`+build` suffixes. Returns `-1`, `0`, or `1`.
  int compare(String a, String b) {
    final List<int> left = _parseCore(a);
    final List<int> right = _parseCore(b);
    for (int i = 0; i < 3; i++) {
      if (left[i] != right[i]) return left[i] < right[i] ? -1 : 1;
    }
    return 0;
  }

  List<int> _parseCore(String raw) {
    final String core = _stripAffixes(raw);
    final List<String> parts = core.split('.');
    return <int>[
      _partAt(parts, 0),
      _partAt(parts, 1),
      _partAt(parts, 2),
    ];
  }

  String _stripAffixes(String raw) {
    String cleaned = raw.trim();
    if (cleaned.startsWith('v') || cleaned.startsWith('V')) {
      cleaned = cleaned.substring(1);
    }
    return cleaned.split('+').first.split('-').first;
  }

  int _partAt(List<String> parts, int index) =>
      index < parts.length ? (int.tryParse(parts[index]) ?? 0) : 0;
}
