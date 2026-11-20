import '../domain/appointment.dart';
import 'appointment_repository.dart';

/// A stand-in store that keeps appointments in a list for the lifetime of the
/// process.
///
/// It exists for two honest reasons and no others:
///
///   1. the widget tests need a repository that answers instantly and leaves
///      nothing behind, and
///   2. the screens can be opened and demonstrated before the Firebase
///      project has been created.
///
/// It is not the web service the brief asks for, and the admin screen says so
/// on the face of it by printing [backendLabel]. Nothing is persisted: close
/// the app and the list is gone.
class LocalAppointmentRepository implements AppointmentRepository {
  LocalAppointmentRepository({List<Appointment>? seed})
      : _records = <Appointment>[...?seed];

  final List<Appointment> _records;
  int _nextId = 1;

  @override
  String get backendLabel => 'In-memory (development only)';

  @override
  Future<Appointment> insert(Appointment appointment) async {
    final Appointment stored = appointment.copyWith(
      id: 'local-${_nextId++}',
      createdAt: appointment.createdAt ?? DateTime.now(),
    );
    _records.add(stored);
    return stored;
  }

  @override
  Future<void> update(Appointment appointment) async {
    final int index =
        _records.indexWhere((Appointment item) => item.id == appointment.id);
    if (index == -1) {
      throw StateError('No appointment with id ${appointment.id}.');
    }
    _records[index] = appointment;
  }

  @override
  Future<void> delete(String id) async {
    _records.removeWhere((Appointment item) => item.id == id);
  }

  @override
  Future<List<Appointment>> fetchAll() async {
    final List<Appointment> sorted = <Appointment>[..._records];
    sorted.sort((Appointment a, Appointment b) =>
        (b.createdAt ?? b.date).compareTo(a.createdAt ?? a.date));
    return sorted;
  }
}
