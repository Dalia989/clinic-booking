import '../domain/appointment.dart';
import 'appointment_repository.dart';

/// In memory store, used by the tests.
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
