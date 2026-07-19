import 'dart:convert';
import 'dart:math';

/// Local first-line refresh deduplication for analytics collection.
///
/// The identifier is a random opaque browser token. It contains no IP address
/// or other visitor data. Clearing browser storage creates a new identifier, so
/// unique-visitor totals are intentionally approximate. Edge-side rate limits
/// and deduplication are still required for production event ingestion.
class AnonymousViewDeduplicator {
  AnonymousViewDeduplicator({
    this.cooldown = const Duration(minutes: 30),
  });

  final Duration cooldown;
  final Map<String, DateTime> _lastRecordedAt = <String, DateTime>{};

  bool shouldRecord({
    required String publishedCvId,
    required String anonymousVisitorHash,
    required DateTime viewedAt,
  }) {
    if (publishedCvId.isEmpty || !isValidVisitorHash(anonymousVisitorHash)) {
      return false;
    }
    final String key = '$publishedCvId:$anonymousVisitorHash';
    final DateTime? previous = _lastRecordedAt[key];
    if (previous != null) {
      final Duration elapsed = viewedAt.difference(previous);
      if (elapsed.isNegative || elapsed < cooldown) return false;
    }
    _lastRecordedAt[key] = viewedAt;
    return true;
  }

  void forgetCv(String publishedCvId) {
    _lastRecordedAt.removeWhere(
      (String key, DateTime _) => key.startsWith('$publishedCvId:'),
    );
  }

  static String createVisitorHash({
    Random? random,
    int byteLength = 24,
  }) {
    if (byteLength < 16) {
      throw ArgumentError.value(
        byteLength,
        'byteLength',
        'Use at least 16 random bytes.',
      );
    }
    final Random generator = random ?? Random.secure();
    final List<int> bytes = List<int>.generate(
      byteLength,
      (int _) => generator.nextInt(256),
      growable: false,
    );
    return base64UrlEncode(bytes).replaceAll('=', '');
  }

  static bool isValidVisitorHash(String value) =>
      RegExp(r'^[A-Za-z0-9_-]{22,128}$').hasMatch(value);
}
