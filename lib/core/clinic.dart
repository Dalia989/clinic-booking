/// Everything about the clinic itself sits in one place.
///
/// The brief asks for the organisation name in the frame header of every
/// screen, so the name is read from here instead of being retyped. Changing
/// the clinic details later means editing this file only.
library;

class Clinic {
  const Clinic._();

  /// Shown in the AppBar of every screen (brief, page 5).
  static const String name = 'Al Noor Family Clinic';
  static const String shortName = 'Al Noor';
  static const String tagline = 'Family medicine and outpatient care, Muscat';

  /// Departments the receptionist can book into.
  static const List<String> departments = <String>[
    'General Medicine',
    'Paediatrics',
    'Dentistry',
    'Dermatology',
    'Physiotherapy',
  ];

  /// One appointment slot is a quarter of an hour.
  static const int minutesPerSlot = 15;

  /// The longest single visit the clinic allows: eight slots is two hours.
  static const int maxSlotsPerVisit = 8;

  /// Consultation charge for one slot, in Omani Rials.
  static const double generalFeePerSlot = 5.000;
  static const double specialistFeePerSlot = 8.000;

  /// Share of the bill covered when the patient holds a clinic insurance card.
  static const double insuranceDiscountRate = 0.20;

  static const String currency = 'OMR';

  /// Reads a duration without the "1 slots" slip that a plain interpolation
  /// produces. The booking screen, the report list and the record screen all
  /// show durations, so the wording is decided once here.
  static String slotLabel(int slots) =>
      slots == 1 ? '1 slot' : '$slots slots';

  static String minuteLabel(int minutes) =>
      minutes == 1 ? '1 minute' : '$minutes minutes';
}
