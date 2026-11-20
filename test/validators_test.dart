import 'package:clinic_booking/domain/validators.dart';
import 'package:flutter_test/flutter_test.dart';

/// Unit tests for the input validation the brief asks for.
///
/// A validator is correct when it accepts what it should and rejects what it
/// should, so each rule is tested from both sides.
void main() {
  group('name', () {
    test('TC-15 a normal name is accepted', () {
      expect(Validators.name('Dalya Al Riyami'), isNull);
    });

    test('TC-16 an empty name is refused', () {
      expect(Validators.name('   '), 'Name is required.');
    });

    test('TC-17 two letters is too short', () {
      expect(Validators.name('Al'), contains('at least 3'));
    });

    test('TC-18 digits in a name are refused', () {
      expect(Validators.name('Patient 12'), contains('cannot contain numbers'));
    });
  });

  group('phone', () {
    test('TC-19 an Omani mobile starting with 9 is accepted', () {
      expect(Validators.phone('91234567'), isNull);
    });

    test('TC-20 an Omani mobile starting with 7 is accepted', () {
      expect(Validators.phone('71234567'), isNull);
    });

    test('TC-21 seven digits is refused', () {
      expect(Validators.phone('9123456'), contains('8 digit'));
    });

    test('TC-22 a number starting with 5 is refused', () {
      expect(Validators.phone('51234567'), contains('7 or 9'));
    });

    test('TC-23 spaces inside the number are tolerated', () {
      expect(Validators.phone('9123 4567'), isNull);
    });
  });

  group('email', () {
    test('TC-24 a normal address is accepted', () {
      expect(Validators.email('dalya@example.com'), isNull);
    });

    test('TC-25 a missing at sign is refused', () {
      expect(Validators.email('dalya.example.com'), contains('valid email'));
    });

    test('TC-26 a missing domain is refused', () {
      expect(Validators.email('dalya@example'), contains('valid email'));
    });
  });

  group('password', () {
    test('TC-27 eight characters mixing letters and digits is accepted', () {
      expect(Validators.password('clinic24'), isNull);
    });

    test('TC-28 a short password is refused', () {
      expect(Validators.password('clin24'), contains('at least 8'));
    });

    test('TC-29 letters only is refused', () {
      expect(Validators.password('clinicpass'), contains('letters and numbers'));
    });

    test('TC-30 a mismatched confirmation is caught', () {
      expect(
        Validators.confirmPassword('clinic24', 'clinic25'),
        contains('do not match'),
      );
    });
  });

  group('file number', () {
    test('TC-31 the printed card format is accepted', () {
      expect(Validators.fileNumber('AN1042'), isNull);
    });

    test('TC-32 lower case is accepted and normalised', () {
      expect(Validators.fileNumber('an1042'), isNull);
    });

    test('TC-33 three letters is refused', () {
      expect(Validators.fileNumber('ANB104'), contains('AN1042'));
    });
  });

  group('slots', () {
    test('TC-34 a value inside the range is accepted', () {
      expect(Validators.slots('3', maxSlots: 8), isNull);
    });

    test('TC-35 above the maximum is refused', () {
      expect(Validators.slots('9', maxSlots: 8), contains('Maximum 8'));
    });

    test('TC-36 text is refused', () {
      expect(Validators.slots('abc', maxSlots: 8), contains('whole number'));
    });
  });

  group('appointment date', () {
    test('TC-37 today is allowed', () {
      expect(Validators.appointmentDate(DateTime.now()), isNull);
    });

    test('TC-38 tomorrow is allowed', () {
      expect(
        Validators.appointmentDate(
          DateTime.now().add(const Duration(days: 1)),
        ),
        isNull,
      );
    });

    test('TC-39 yesterday is refused', () {
      expect(
        Validators.appointmentDate(
          DateTime.now().subtract(const Duration(days: 1)),
        ),
        contains('already passed'),
      );
    });

    test('TC-40 no date chosen is refused', () {
      expect(Validators.appointmentDate(null), contains('Choose'));
    });
  });
}
