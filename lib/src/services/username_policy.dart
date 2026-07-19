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
    'help',
    'legal',
    'login',
    'mail',
    'moderation',
    'privacy',
    'register',
    'security',
    'status',
    'support',
    'terms',
    'www',
  };

  static String normalize(String value) => value.trim().toLowerCase();

  static String publicUrl(String value) {
    final String username = normalize(value);
    return username.isEmpty ? 'username.cvhere.me' : '$username.cvhere.me';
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
}
