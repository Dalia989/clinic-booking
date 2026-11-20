import '../domain/appointment.dart';

/// What the screens are allowed to ask of the data layer.
///
/// Four of the seven buttons in the brief map onto one method each, which is
/// the reason the contract is written this way: INSERT calls [insert], DELETE
/// calls [delete], UPDATE calls [update] and REPORT VIEW calls [fetchAll].
///
/// Declaring it as an abstract class, rather than calling Firestore from the
/// screens, has one practical payoff for this project: the widget tests run
/// against the in-memory implementation and need no network, no emulator and
/// no Firebase project.
abstract class AppointmentRepository {
  /// Stores a new appointment and returns it with the id the database gave it.
  Future<Appointment> insert(Appointment appointment);

  /// Overwrites the stored record that shares this id.
  Future<void> update(Appointment appointment);

  /// Removes the record with this id.
  Future<void> delete(String id);

  /// Every appointment, newest first, for the REPORT VIEW screen.
  Future<List<Appointment>> fetchAll();

  /// A short label naming where the data actually went, shown on the admin
  /// screen so a demonstration never has to guess which store is live.
  String get backendLabel;
}
