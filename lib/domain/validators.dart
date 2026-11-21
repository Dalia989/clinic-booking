/// Field rules for every form.
library;

class Validators {
  const Validators._();

  /// Names: no digits, at least three characters.
  static String? name(String? value) {
    final String text = (value ?? '').trim();
    if (text.isEmpty) {
      return 'Name is required.';
    }
    if (text.length < 3) {
      return 'Name must be at least 3 characters.';
    }
    if (RegExp(r'[0-9]').hasMatch(text)) {
      return 'Name cannot contain numbers.';
    }
    return null;
  }

  /// Omani mobile numbers are eight digits and begin with 7 or 9.
  static String? phone(String? value) {
    final String text = (value ?? '').replaceAll(' ', '');
    if (text.isEmpty) {
      return 'Phone number is required.';
    }
    if (!RegExp(r'^[79][0-9]{7}$').hasMatch(text)) {
      return 'Enter an 8-digit number starting with 7 or 9.';
    }
    return null;
  }

  /// Catches a missing at sign or domain.
  static String? email(String? value) {
    final String text = (value ?? '').trim();
    if (text.isEmpty) {
      return 'Email is required.';
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[A-Za-z]{2,}$').hasMatch(text)) {
      return 'Enter a valid email, for example name@example.com';
    }
    return null;
  }

  /// At least eight characters, letters and numbers.
  static String? password(String? value) {
    final String text = value ?? '';
    if (text.isEmpty) {
      return 'Password is required.';
    }
    if (text.length < 8) {
      return 'Password must be at least 8 characters.';
    }
    if (!RegExp(r'[A-Za-z]').hasMatch(text) ||
        !RegExp(r'[0-9]').hasMatch(text)) {
      return 'Password must mix letters and numbers.';
    }
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    if ((value ?? '').isEmpty) {
      return 'Confirm the password.';
    }
    if (value != original) {
      return 'The two passwords do not match.';
    }
    return null;
  }

  /// The file number on the patient card: two letters then four digits.
  static String? fileNumber(String? value) {
    final String text = (value ?? '').trim().toUpperCase();
    if (text.isEmpty) {
      return 'File number is required.';
    }
    if (!RegExp(r'^[A-Z]{2}[0-9]{4}$').hasMatch(text)) {
      return 'File number looks like AN1042: two letters then four digits.';
    }
    return null;
  }

  /// Checked here and again in FeeCalculator.
  static String? slots(String? value, {required int maxSlots}) {
    final String text = (value ?? '').trim();
    if (text.isEmpty) {
      return 'Number of slots is required.';
    }
    final int? parsed = int.tryParse(text);
    if (parsed == null) {
      return 'Enter a whole number of slots.';
    }
    if (parsed < 1) {
      return 'A visit needs at least one slot.';
    }
    if (parsed > maxSlots) {
      return 'Maximum $maxSlots slots in one visit.';
    }
    return null;
  }

  /// No booking in the past.
  static String? appointmentDate(DateTime? value) {
    if (value == null) {
      return 'Choose the appointment date.';
    }
    final DateTime today = DateTime.now();
    final DateTime startOfToday = DateTime(today.year, today.month, today.day);
    final DateTime chosen = DateTime(value.year, value.month, value.day);
    if (chosen.isBefore(startOfToday)) {
      return 'The date has already passed.';
    }
    return null;
  }
}
