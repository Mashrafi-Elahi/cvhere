class EmailDomainPolicy {
  EmailDomainPolicy._();

  /// Version 1.1 intentionally accepts only established consumer providers.
  ///
  /// Keep this explicit: accepting arbitrary domains would require domain and
  /// deliverability verification that the local Flutter client cannot perform.
  static const Set<String> knownProviderDomains = <String>{
    'aol.com',
    'fastmail.com',
    'gmail.com',
    'gmx.com',
    'gmx.net',
    'googlemail.com',
    'hey.com',
    'hotmail.co.uk',
    'hotmail.com',
    'icloud.com',
    'live.com',
    'mail.com',
    'me.com',
    'msn.com',
    'outlook.com',
    'proton.me',
    'protonmail.com',
    'tuta.com',
    'tutanota.com',
    'yahoo.co.in',
    'yahoo.co.uk',
    'yahoo.com',
    'yahoo.in',
    'ymail.com',
    'zoho.com',
    'zohomail.com',
  };

  static String normalize(String value) => value.trim().toLowerCase();

  static String? domainOf(String value) {
    final String email = normalize(value);
    final int separator = email.lastIndexOf('@');
    if (separator <= 0 || separator == email.length - 1) return null;
    if (email.indexOf('@') != separator) return null;
    return email.substring(separator + 1);
  }

  static bool isKnownProvider(String value) {
    final String? domain = domainOf(value);
    return domain != null && knownProviderDomains.contains(domain);
  }

  static String? validationMessage(String value) {
    final String email = normalize(value);
    if (email.isEmpty) return 'Enter your email address.';
    if (email.length > 254) return 'That email address is too long.';

    final String? domain = domainOf(email);
    if (domain == null) return 'Enter a valid email address.';

    final String localPart = email.substring(0, email.lastIndexOf('@'));
    if (localPart.length > 64 ||
        localPart.startsWith('.') ||
        localPart.endsWith('.') ||
        localPart.contains('..') ||
        !RegExp(
          r"^[a-z0-9.!#$%&'*+/=?^_`{|}~-]+$",
        ).hasMatch(localPart) ||
        !RegExp(r'^[a-z0-9.-]+\.[a-z]{2,}$').hasMatch(domain) ||
        domain.contains('..')) {
      return 'Enter a valid email address.';
    }

    if (!knownProviderDomains.contains(domain)) {
      return 'Use a supported email provider such as Gmail, Outlook, '
          'Hotmail, Proton Mail or Yahoo.';
    }
    return null;
  }

  static bool isValid(String value) => validationMessage(value) == null;
}
