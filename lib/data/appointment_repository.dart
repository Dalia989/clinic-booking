import '../domain/appointment.dart';

/// What the screens may ask of the data layer.
abstract class AppointmentRepository {
  /// INSERT: stores a booking and returns its id.
  Future<Appointment> insert(Appointment appointment);

  /// UPDATE: overwrites the stored record.
  Future<void> update(Appointment appointment);

  /// DELETE: removes the record.
  Future<void> delete(String id);

  /// REPORT VIEW: every appointment, newest first.
  Future<List<Appointment>> fetchAll();

  /// Name of the live data store.
  String get backendLabel;
}
