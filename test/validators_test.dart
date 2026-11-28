import 'package:flutter_test/flutter_test.dart';
import 'package:tapin/core/formatters.dart';
import 'package:tapin/core/validators.dart';

void main() {
  group('Validators.email', () {
    test('accepts a normal school address', () {
      expect(Validators.email('juan.dela@school.edu.ph'), isNull);
    });

    test('rejects an address without a domain', () {
      expect(Validators.email('juan@'), isNotNull);
    });

    test('rejects an empty value with a message about the field', () {
      expect(Validators.email(''), 'Email is required.');
    });
  });

  group('Validators.password', () {
    test('accepts six characters or more', () {
      expect(Validators.password('tapin123'), isNull);
    });

    test('rejects anything shorter', () {
      expect(Validators.password('12345'), isNotNull);
    });
  });

  group('Validators.personName', () {
    test('accepts a first and last name', () {
      expect(Validators.personName('Mark Albert'), isNull);
    });

    test('rejects a single word', () {
      expect(Validators.personName('Mark'), isNotNull);
    });
  });

  group('Validators.studentNumber', () {
    test('accepts a school-style number', () {
      expect(Validators.studentNumber('2024-00123'), isNull);
    });

    test('rejects something too short to be one', () {
      expect(Validators.studentNumber('12'), isNotNull);
    });
  });

  group('Formatters', () {
    test('relative time describes the last day in words', () {
      final DateTime now = DateTime.now();
      expect(Formatters.relative(now), 'just now');
      expect(
        Formatters.relative(now.subtract(const Duration(minutes: 12))),
        '12 min ago',
      );
      expect(
        Formatters.relative(now.subtract(const Duration(hours: 3))),
        '3 h ago',
      );
      expect(
        Formatters.relative(now.subtract(const Duration(days: 1))),
        'yesterday',
      );
    });

    test('count picks the singular for one', () {
      expect(Formatters.count(1, 'scan'), '1 scan');
      expect(Formatters.count(0, 'scan'), '0 scans');
      expect(Formatters.count(3, 'session'), '3 sessions');
    });
  });
}
