import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_cards/core/utils/formatters.dart';
import 'package:monthly_cards/core/utils/validators.dart';

void main() {
  group('Formatters', () {
    test('formats INR currency without decimals for whole numbers', () {
      expect(Formatters.currency(750), '₹750');
      expect(Formatters.currency(1250), '₹1,250');
    });

    test('formats Indian 10-digit and 91-prefixed numbers cleanly', () {
      expect(Formatters.indianPhone('9876543210'), '+91 98765 43210');
      expect(Formatters.indianPhone('919876543210'), '+91 98765 43210');
    });

    test('extracts monogram initials correctly', () {
      expect(Formatters.initials('Ali Mohammed'), 'AM');
      expect(Formatters.initials('Ramesh'), 'RA');
      expect(Formatters.initials(''), 'MC');
    });

    test('formats ISO date yyyy-MM-dd', () {
      expect(Formatters.isoDate(DateTime(2026, 12, 3)), '2026-12-03');
    });
  });

  group('Validators', () {
    test('validates email addresses', () {
      expect(Validators.email(''), 'Email is required');
      expect(Validators.email('bad-email'), 'Enter a valid email address');
      expect(Validators.email('vendor@monthlycards.app'), isNull);
    });

    test('validates phone numbers', () {
      expect(Validators.phone('123'), 'Enter a valid mobile number');
      expect(Validators.phone('9876543210'), isNull);
    });

    test('validates password and confirmation', () {
      expect(Validators.password('123'), 'Password must be at least 6 characters');
      expect(Validators.password('secret123'), isNull);
      expect(Validators.confirmPassword('other', 'secret123'), 'Passwords do not match');
      expect(Validators.confirmPassword('secret123', 'secret123'), isNull);
    });
  });
}
