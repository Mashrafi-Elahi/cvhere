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
      for (final String route in <String>[
        'host',
        'demo',
        'profile',
        'report',
        'settings',
        'signup',
        'templates',
      ]) {
        expect(
          UsernamePolicy.validationMessage(route.toUpperCase()),
          'That username is reserved.',
          reason: '$route must be reserved regardless of capitalization',
        );
      }
    });

    test('builds the guaranteed path URL without changing legacy URL behavior',
        () {
      expect(UsernamePolicy.publicPath('John-Doe'), '/u/john-doe');
      expect(
        UsernamePolicy.publicPathUrl('John-Doe'),
        'https://cvhere.me/u/john-doe',
      );
      expect(UsernamePolicy.publicUrl('John-Doe'), 'john-doe.cvhere.me');
    });

    test('suggests valid deterministic alternatives', () {
      expect(
        UsernamePolicy.suggestions(
          'john-doe',
          displayName: 'John A Doe',
        ),
        <String>['john-doe-2', 'john-doe-cv', 'john-a-doe'],
      );
      expect(
        UsernamePolicy.suggestions(
          'john-doe',
          displayName: 'John A Doe',
          unavailable: <String>['JOHN-DOE-2'],
        ),
        <String>['john-doe-cv', 'john-a-doe'],
      );
    });

    test('keeps suggestions valid at the maximum length', () {
      final List<String> suggestions = UsernamePolicy.suggestions(
        'a-very-long-requested-username-value',
      );
      expect(suggestions, isNotEmpty);
      expect(
        suggestions.every(UsernamePolicy.isValid),
        isTrue,
      );
    });
  });
}
