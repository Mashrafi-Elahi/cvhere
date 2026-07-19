class UsernamePolicy {
  UsernamePolicy._();

  static const int minimumLength = 3;
  static const int maximumLength = 30;

  static const Set<String> reserved = <String>{
    'admin',
    'api',
    'app',
    'assets',
    'auth',
    'billing',
    'blog',
    'cvhere',
    'demo',
    'help',
    'host',
    'legal',
    'login',
    'mail',
    'moderation',
    'privacy',
    'profile',
    'register',
    'report',
    'security',
    'settings',
    'signup',
    'status',
    'support',
    'templates',
    'terms',
    'www',
  };

  static String normalize(String value) => value.trim().toLowerCase();

  static String publicUrl(String value) {
    final String username = normalize(value);
    return username.isEmpty ? 'username.cvhere.me' : '$username.cvhere.me';
  }

  /// The guaranteed version 1.1 public path, without a scheme or host.
  static String publicPath(String value) {
    final String username = normalize(value);
    return username.isEmpty ? '/u/username' : '/u/$username';
  }

  /// The guaranteed version 1.1 public URL.
  static String publicPathUrl(
    String value, {
    String origin = 'https://cvhere.me',
  }) {
    final String normalizedOrigin =
        origin.endsWith('/') ? origin.substring(0, origin.length - 1) : origin;
    return '$normalizedOrigin${publicPath(value)}';
  }

  /// Produces valid, deterministic alternatives without checking availability.
  ///
  /// Callers must still perform an atomic database claim. [unavailable] is
  /// useful for filtering names that a prior availability query already found.
  static List<String> suggestions(
    String value, {
    String? displayName,
    Iterable<String> unavailable = const <String>[],
  }) {
    final String requested = _slug(value);
    final Set<String> blocked = unavailable.map(normalize).toSet();
    final List<String> candidates = <String>[
      _appendSuffix(requested, '-2'),
      _appendSuffix(requested, '-cv'),
    ];

    final String? nameSuggestion = _displayNameSuggestion(displayName);
    if (nameSuggestion != null) {
      candidates.add(nameSuggestion);
    }

    final List<String> result = <String>[];
    for (final String candidate in candidates) {
      if (isValid(candidate) &&
          !blocked.contains(candidate) &&
          !result.contains(candidate)) {
        result.add(candidate);
      }
    }
    return List<String>.unmodifiable(result);
  }

  static String? validationMessage(String value) {
    final String username = normalize(value);
    if (username.isEmpty) return 'Choose a username.';
    if (username.length < minimumLength) {
      return 'Use at least $minimumLength characters.';
    }
    if (username.length > maximumLength) {
      return 'Use no more than $maximumLength characters.';
    }
    if (!RegExp(r'^[a-z0-9-]+$').hasMatch(username)) {
      return 'Use only letters, numbers and hyphens.';
    }
    if (!RegExp(r'^[a-z0-9].*[a-z0-9]$').hasMatch(username)) {
      return 'Start and end with a letter or number.';
    }
    if (username.contains('--')) {
      return 'Do not use two hyphens together.';
    }
    if (reserved.contains(username)) {
      return 'That username is reserved.';
    }
    return null;
  }

  static bool isValid(String value) => validationMessage(value) == null;

  static String _slug(String value) {
    final String slug = normalize(value)
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    if (slug.length >= minimumLength) return slug;
    return 'my-cv';
  }

  static String _appendSuffix(String value, String suffix) {
    final int maximumBaseLength = maximumLength - suffix.length;
    String base = value.length <= maximumBaseLength
        ? value
        : value.substring(0, maximumBaseLength);
    base = base.replaceFirst(RegExp(r'-+$'), '');
    return '$base$suffix';
  }

  static String? _displayNameSuggestion(String? displayName) {
    if (displayName == null) return null;
    final List<String> parts = displayName
        .trim()
        .toLowerCase()
        .split(RegExp(r'[^a-z0-9]+'))
        .where((String part) => part.isNotEmpty)
        .toList(growable: false);
    if (parts.length < 3) return null;

    final String candidate = _slug(
      '${parts.first}-${parts[1].substring(0, 1)}-${parts.last}',
    );
    if (candidate.length <= maximumLength) return candidate;
    return null;
  }
}
