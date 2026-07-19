import 'package:flutter_test/flutter_test.dart';
import 'package:resume_me/src/services/username_policy.dart';

void main() {
  group('UsernamePolicy', () {
    test('accepts a normal public-profile username', () {
      expect(UsernamePolicy.isValid('mashrafi-elahi'), isTrue);
      expect(
        UsernamePolicy.publicUrl('Mashrafi-Elahi'),
        'mashrafi-elahi.cvhere.me',
      );
    });

    test('rejects malformed and reserved usernames', () {
      expect(UsernamePolicy.validationMessage('-name'), isNotNull);
      expect(UsernamePolicy.validationMessage('first--last'), isNotNull);
      expect(UsernamePolicy.validationMessage('app'), isNotNull);
    });
  });
}
