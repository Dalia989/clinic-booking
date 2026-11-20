import '../core/clinic.dart';

/// Which consultation the patient is booked for. The two types are charged at
/// different rates, which is why the fee calculation needs to know.
enum ServiceType {
  general('General consultation', Clinic.generalFeePerSlot),
  specialist('Specialist consultation', Clinic.specialistFeePerSlot);

  const ServiceType(this.label, this.feePerSlot);

  final String label;
  final double feePerSlot;
}

/// Raised when the figures handed to the calculator cannot produce a bill.
///
/// The brief asks the Calculate button to show error messages, so the message
/// carried here is written for the receptionist to read on screen rather than
/// for a developer to read in a console.
class FeeException implements Exception {
  const FeeException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The result of one calculation, kept together so the screen can show the
/// working rather than only the final figure.
class FeeBreakdown {
  const FeeBreakdown({
    required this.slots,
    required this.minutes,
    required this.serviceType,
    required this.subtotal,
    required this.discount,
    required this.total,
  });

  final int slots;
  final int minutes;
  final ServiceType serviceType;
  final double subtotal;
  final double discount;
  final double total;

  bool get hasDiscount => discount > 0;
}

/// Works out what a visit costs.
///
/// The rule the clinic uses is deliberately simple, the same shape as the car
/// park example in the brief: the bill is the number of quarter-hour slots
/// multiplied by the rate for that consultation type, less the insurance share
/// when the patient holds a card.
///
///   total = (slots x rate) - insurance discount
///
/// Keeping this out of the screen class is what makes it testable: the unit
/// tests call it directly with no widget tree and no database.
class FeeCalculator {
  const FeeCalculator();

  /// Reads the text typed into the slots field and turns it into a number.
  ///
  /// Returning the parsed value instead of validating inside [calculate] means
  /// the screen can report a typing mistake differently from a range mistake.
  int parseSlots(String raw) {
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) {
      throw const FeeException('Enter how many 15 minute slots the visit needs.');
    }
    final int? slots = int.tryParse(trimmed);
    if (slots == null) {
      throw const FeeException('Slots must be a whole number, for example 2.');
    }
    return slots;
  }

  FeeBreakdown calculate({
    required int slots,
    required ServiceType serviceType,
    required bool insured,
  }) {
    if (slots < 1) {
      throw const FeeException('A visit needs at least one slot.');
    }
    if (slots > Clinic.maxSlotsPerVisit) {
      throw FeeException(
        'A single visit cannot exceed ${Clinic.maxSlotsPerVisit} slots '
        '(${Clinic.maxSlotsPerVisit * Clinic.minutesPerSlot ~/ 60} hours).',
      );
    }

    final double subtotal = slots * serviceType.feePerSlot;
    final double discount =
        insured ? subtotal * Clinic.insuranceDiscountRate : 0;

    return FeeBreakdown(
      slots: slots,
      minutes: slots * Clinic.minutesPerSlot,
      serviceType: serviceType,
      subtotal: _round(subtotal),
      discount: _round(discount),
      total: _round(subtotal - discount),
    );
  }

  /// Money is shown to three decimals in Oman, so the arithmetic is rounded to
  /// baisa before it reaches the screen.
  double _round(double value) => (value * 1000).round() / 1000;
}
