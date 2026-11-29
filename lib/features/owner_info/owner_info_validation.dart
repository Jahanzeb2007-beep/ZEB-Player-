class OwnerInfoValidation {
  OwnerInfoValidation._();

  static String? name(String? value) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) return null;

    if (text.length > 80) {
      return 'name_too_long';
    }

    return null;
  }

  static String? phone(String? value) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) return null;

    if (!RegExp(r'^\+?[0-9 -]+$').hasMatch(text)) {
      return 'phone_invalid_characters';
    }

    final digitCount = RegExp(r'[0-9]').allMatches(text).length;

    if (digitCount < 7 || digitCount > 16) {
      return 'phone_invalid_length';
    }

    return null;
  }

  static String? dateOfBirth(String? value) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) return null;

    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(text)) {
      return 'date_invalid_format';
    }

    final parts = text.split('-');

    final year = int.parse(parts[0]);
    final month = int.parse(parts[1]);
    final day = int.parse(parts[2]);

    if (year < 1 || month < 1 || month > 12 || day < 1 || day > 31) {
      return 'date_invalid';
    }

    final date = DateTime(year, month, day);

    if (date.year != year ||
        date.month != month ||
        date.day != day) {
      return 'date_invalid';
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    if (date.isAfter(today)) {
      return 'date_in_future';
    }

    return null;
  }

  static String? maskedId(String? value) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) return null;

    if (!RegExp(r'^[0-9Xx-]+$').hasMatch(text)) {
      return 'masked_id_invalid_characters';
    }

    if (!RegExp(r'X{6,}').hasMatch(text.toUpperCase())) {
      return 'masked_id_insufficient_masking';
    }

    final digitCount = RegExp(r'[0-9]').allMatches(text).length;

    if (digitCount > 9) {
      return 'masked_id_too_many_digits';
    }

    return null;
  }

  static String? notes(String? value) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) return null;

    if (text.length > 500) {
      return 'notes_too_long';
    }

    return null;
  }

  static String normalizeMaskedId(String s) {
    return s.trim().replaceAll('x', 'X');
  }
}
