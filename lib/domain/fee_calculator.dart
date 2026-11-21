import '../core/clinic.dart';

/// Consultation type and its rate.
enum ServiceType {
  general('General consultation', Clinic.generalFeePerSlot),
  specialist('Specialist consultation', Clinic.specialistFeePerSlot);

  const ServiceType(this.label, this.feePerSlot);

  final String label;
  final double feePerSlot;
}

/// Raised when the figures cannot produce a bill.
class FeeException implements Exception {
  const FeeException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// One calculation and its parts.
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
class FeeCalculator {
  const FeeCalculator();

  /// Reads the slots field as a number.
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

  /// Omani currency is quoted in baisa.
  double _round(double value) => (value * 1000).round() / 1000;
}
