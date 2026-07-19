import 'package:flutter_test/flutter_test.dart';
import 'package:resume_me/src/services/email_domain_policy.dart';

void main() {
  group('EmailDomainPolicy', () {
    test('accepts known providers and normalizes capitalization', () {
      for (final String email in <String>[
        'name@gmail.com',
        'Name@HOTMAIL.COM',
        'person@outlook.com',
        'hello@proton.me',
        'hello@protonmail.com',
        'person@yahoo.com',
        'person@icloud.com',
      ]) {
        expect(
          EmailDomainPolicy.isValid(email),
          isTrue,
          reason: email,
        );
      }
      expect(
        EmailDomainPolicy.normalize('  Name@GMAIL.COM '),
        'name@gmail.com',
      );
    });

    test('supports ordinary plus-address aliases', () {
      expect(
        EmailDomainPolicy.isValid('student+cvhere@gmail.com'),
        isTrue,
      );
    });

    test('rejects malformed addresses and unknown providers', () {
      expect(
        EmailDomainPolicy.validationMessage('not-an-email'),
        'Enter a valid email address.',
      );
      expect(
        EmailDomainPolicy.validationMessage('name@unknown-provider.example'),
        contains('supported email provider'),
      );
      expect(EmailDomainPolicy.isValid('a..b@gmail.com'), isFalse);
      expect(EmailDomainPolicy.isValid('.name@gmail.com'), isFalse);
    });
  });
}
