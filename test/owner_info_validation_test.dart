import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/owner_info/owner_info_validation.dart';

void main() {
  group('OwnerInfoValidation.phone', () {
    test('accepts a valid phone number', () {
      expect(OwnerInfoValidation.phone('+92 300-1234567'), isNull);
    });

    test('accepts a phone number without country code', () {
      expect(OwnerInfoValidation.phone('03001234567'), isNull);
    });

    test('accepts an empty optional phone number', () {
      expect(OwnerInfoValidation.phone(''), isNull);
    });

    test('rejects invalid phone characters', () {
      expect(
        OwnerInfoValidation.phone('0300ABC4567'),
        'phone_invalid_characters',
      );
    });

    test('rejects a phone number with fewer than 7 digits', () {
      expect(OwnerInfoValidation.phone('123456'), 'phone_invalid_length');
    });

    test('rejects a phone number with more than 16 digits', () {
      expect(
        OwnerInfoValidation.phone('12345678901234567'),
        'phone_invalid_length',
      );
    });
  });

  group('OwnerInfoValidation.dateOfBirth', () {
    test('rejects a future date', () {
      final futureDate = DateTime.now().add(const Duration(days: 365));
      final formattedDate =
          '${futureDate.year.toString().padLeft(4, '0')}-'
          '${futureDate.month.toString().padLeft(2, '0')}-'
          '${futureDate.day.toString().padLeft(2, '0')}';
      expect(OwnerInfoValidation.dateOfBirth(formattedDate), 'date_in_future');
    });

    test('rejects 30 February', () {
      expect(OwnerInfoValidation.dateOfBirth('2020-02-30'), 'date_invalid');
    });

    test('accepts a valid historical date', () {
      expect(OwnerInfoValidation.dateOfBirth('1995-05-15'), isNull);
    });

    test('rejects an incorrect date format', () {
      expect(
        OwnerInfoValidation.dateOfBirth('15-05-1995'),
        'date_invalid_format',
      );
    });
  });

  group('OwnerInfoValidation.maskedId', () {
    test('accepts 12345-XXXXXXX-6789', () {
      expect(OwnerInfoValidation.maskedId('12345-XXXXXXX-6789'), isNull);
    });

    test('accepts 12345-XXXXXXXX-6789', () {
      expect(OwnerInfoValidation.maskedId('12345-XXXXXXXX-6789'), isNull);
    });

    test('rejects a full 13-digit ID number', () {
      expect(
        OwnerInfoValidation.maskedId('1234512345670'),
        'masked_id_insufficient_masking',
      );
    });

    test('rejects an unmasked ID with hyphens', () {
      expect(
        OwnerInfoValidation.maskedId('12345-1234567-0'),
        'masked_id_insufficient_masking',
      );
    });

    test('rejects more than 9 visible digits', () {
      expect(
        OwnerInfoValidation.maskedId('1234567890-XXXXXX'),
        'masked_id_too_many_digits',
      );
    });

    test('rejects fewer than 6 consecutive X characters', () {
      expect(
        OwnerInfoValidation.maskedId('12345-XXXXX-6789'),
        'masked_id_insufficient_masking',
      );
    });

    test('rejects invalid characters', () {
      expect(
        OwnerInfoValidation.maskedId('12345-XXXXXX-ABCD'),
        'masked_id_invalid_characters',
      );
    });

    test('accepts lowercase x through case-insensitive validation', () {
      expect(OwnerInfoValidation.maskedId('12345-xxxxxx-6789'), isNull);
    });
  });

  group('OwnerInfoValidation.normalizeMaskedId', () {
    test('trims whitespace and converts lowercase x to uppercase X', () {
      expect(
        OwnerInfoValidation.normalizeMaskedId(' 12345-xxxxxxx-6789 '),
        '12345-XXXXXXX-6789',
      );
    });
  });

  group('OwnerInfoValidation.name', () {
    test('accepts an empty optional name', () {
      expect(OwnerInfoValidation.name(''), isNull);
    });

    test('rejects names longer than 80 characters', () {
      expect(OwnerInfoValidation.name('A' * 81), 'name_too_long');
    });
  });

  group('OwnerInfoValidation.notes', () {
    test('accepts empty optional notes', () {
      expect(OwnerInfoValidation.notes(''), isNull);
    });

    test('rejects notes longer than 500 characters', () {
      expect(OwnerInfoValidation.notes('A' * 501), 'notes_too_long');
    });
  });
}
