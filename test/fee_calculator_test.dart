import 'package:clinic_booking/core/clinic.dart';
import 'package:clinic_booking/domain/fee_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

/// Unit tests for the Calculate button's arithmetic.
///
/// Unit 5 described a unit test as arrange, act, assert, with the invalid and
/// boundary values included rather than only the happy path. The calculator is
/// tested directly here: no widgets are built and no database is touched.
void main() {
  const FeeCalculator calculator = FeeCalculator();

  group('FeeCalculator.calculate', () {
    test('TC-01 one general slot costs the single slot rate', () {
      final FeeBreakdown result = calculator.calculate(
        slots: 1,
        serviceType: ServiceType.general,
        insured: false,
      );

      expect(result.total, 5.000);
      expect(result.minutes, 15);
      expect(result.hasDiscount, isFalse);
    });

    test('TC-02 four general slots are charged four times the rate', () {
      final FeeBreakdown result = calculator.calculate(
        slots: 4,
        serviceType: ServiceType.general,
        insured: false,
      );

      expect(result.subtotal, 20.000);
      expect(result.total, 20.000);
      expect(result.minutes, 60);
    });

    test('TC-03 a specialist visit uses the higher rate', () {
      final FeeBreakdown result = calculator.calculate(
        slots: 2,
        serviceType: ServiceType.specialist,
        insured: false,
      );

      expect(result.total, 16.000);
    });

    test('TC-04 the insurance card takes twenty per cent off', () {
      final FeeBreakdown result = calculator.calculate(
        slots: 2,
        serviceType: ServiceType.general,
        insured: true,
      );

      expect(result.subtotal, 10.000);
      expect(result.discount, 2.000);
      expect(result.total, 8.000);
      expect(result.hasDiscount, isTrue);
    });

    test('TC-05 eight slots is accepted as the upper boundary', () {
      final FeeBreakdown result = calculator.calculate(
        slots: Clinic.maxSlotsPerVisit,
        serviceType: ServiceType.general,
        insured: false,
      );

      expect(result.slots, 8);
      expect(result.total, 40.000);
    });

    test('TC-06 nine slots is rejected with a readable message', () {
      expect(
        () => calculator.calculate(
          slots: 9,
          serviceType: ServiceType.general,
          insured: false,
        ),
        throwsA(
          isA<FeeException>().having(
            (FeeException error) => error.message,
            'message',
            contains('cannot exceed 8 slots'),
          ),
        ),
      );
    });

    test('TC-07 zero slots is rejected', () {
      expect(
        () => calculator.calculate(
          slots: 0,
          serviceType: ServiceType.general,
          insured: false,
        ),
        throwsA(isA<FeeException>()),
      );
    });

    test('TC-08 a negative duration is rejected', () {
      expect(
        () => calculator.calculate(
          slots: -3,
          serviceType: ServiceType.general,
          insured: false,
        ),
        throwsA(isA<FeeException>()),
      );
    });

    test('TC-09 the discounted total is rounded to three decimals', () {
      // Three specialist slots is 24.000, and the discount is 4.800, which is
      // the case that would expose a floating point remainder.
      final FeeBreakdown result = calculator.calculate(
        slots: 3,
        serviceType: ServiceType.specialist,
        insured: true,
      );

      expect(result.discount, 4.800);
      expect(result.total, 19.200);
    });
  });

  group('FeeCalculator.parseSlots', () {
    test('TC-10 a plain number is read', () {
      expect(calculator.parseSlots('3'), 3);
    });

    test('TC-11 surrounding spaces are ignored', () {
      expect(calculator.parseSlots('  2 '), 2);
    });

    test('TC-12 an empty field asks for a value', () {
      expect(
        () => calculator.parseSlots('   '),
        throwsA(
          isA<FeeException>().having(
            (FeeException error) => error.message,
            'message',
            contains('Enter how many'),
          ),
        ),
      );
    });

    test('TC-13 text is refused instead of being treated as zero', () {
      expect(
        () => calculator.parseSlots('two'),
        throwsA(
          isA<FeeException>().having(
            (FeeException error) => error.message,
            'message',
            contains('whole number'),
          ),
        ),
      );
    });

    test('TC-14 a decimal is refused', () {
      expect(() => calculator.parseSlots('1.5'), throwsA(isA<FeeException>()));
    });
  });
}
