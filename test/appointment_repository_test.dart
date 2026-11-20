import 'package:clinic_booking/data/appointment_repository.dart';
import 'package:clinic_booking/data/local_appointment_repository.dart';
import 'package:clinic_booking/domain/appointment.dart';
import 'package:clinic_booking/domain/fee_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

/// Tests for the four record operations behind INSERT, UPDATE, DELETE and
/// REPORT VIEW.
///
/// They run against the in-memory repository, which implements the same
/// contract as the Firestore one. That is the point of declaring the contract
/// as an abstract class: the behaviour the screens depend on can be checked
/// without a network, and the Firestore implementation is then verified by
/// running the application against the emulator.
void main() {
  Appointment sample({String name = 'Maryam Al Hinai', int slots = 2}) {
    return Appointment(
      id: '',
      patientName: name,
      fileNumber: 'AN1042',
      phone: '91234567',
      department: 'General Medicine',
      date: DateTime(2026, 12, 15),
      slots: slots,
      serviceType: ServiceType.general,
      insured: false,
      totalFee: slots * 5.0,
      createdBy: 'reception@alnoorclinic.om',
      createdAt: DateTime(2026, 11, 20, 9),
    );
  }

  test('TC-41 INSERT stores the record and returns a database id', () async {
    final AppointmentRepository repository = LocalAppointmentRepository();

    final Appointment saved = await repository.insert(sample());

    expect(saved.id, isNotEmpty);
    expect(await repository.fetchAll(), hasLength(1));
  });

  test('TC-42 REPORT VIEW returns every stored record', () async {
    final AppointmentRepository repository = LocalAppointmentRepository();

    await repository.insert(sample(name: 'Maryam Al Hinai'));
    await repository.insert(sample(name: 'Yousuf Al Balushi'));
    await repository.insert(sample(name: 'Noor Al Zadjali'));

    final List<Appointment> records = await repository.fetchAll();

    expect(records, hasLength(3));
    expect(
      records.map((Appointment item) => item.patientName),
      containsAll(<String>[
        'Maryam Al Hinai',
        'Yousuf Al Balushi',
        'Noor Al Zadjali',
      ]),
    );
  });

  test('TC-43 UPDATE changes the stored record and keeps the id', () async {
    final AppointmentRepository repository = LocalAppointmentRepository();
    final Appointment saved = await repository.insert(sample());

    await repository.update(
      saved.copyWith(slots: 4, totalFee: 20.000, department: 'Dentistry'),
    );

    final List<Appointment> records = await repository.fetchAll();
    expect(records, hasLength(1));
    expect(records.single.id, saved.id);
    expect(records.single.slots, 4);
    expect(records.single.totalFee, 20.000);
    expect(records.single.department, 'Dentistry');
  });

  test('TC-44 UPDATE on a record that is not stored fails loudly', () async {
    final AppointmentRepository repository = LocalAppointmentRepository();

    expect(
      () => repository.update(sample().copyWith(id: 'local-999')),
      throwsA(isA<StateError>()),
    );
  });

  test('TC-45 DELETE removes only the record asked for', () async {
    final AppointmentRepository repository = LocalAppointmentRepository();
    final Appointment first = await repository.insert(sample(name: 'Maryam Al Hinai'));
    await repository.insert(sample(name: 'Yousuf Al Balushi'));

    await repository.delete(first.id);

    final List<Appointment> records = await repository.fetchAll();
    expect(records, hasLength(1));
    expect(records.single.patientName, 'Yousuf Al Balushi');
  });

  test('TC-46 a record survives a round trip through the database map',
      () async {
    final Appointment original = sample(slots: 3);

    final Appointment restored = Appointment.fromMap(
      'doc-1',
      original.toMap(),
    );

    expect(restored.id, 'doc-1');
    expect(restored.patientName, original.patientName);
    expect(restored.fileNumber, original.fileNumber);
    expect(restored.slots, original.slots);
    expect(restored.serviceType, original.serviceType);
    expect(restored.totalFee, original.totalFee);
    expect(restored.date, original.date);
  });

  test('TC-47 a document with missing fields does not crash the report view',
      () {
    // A record written by an earlier version of the app would have no
    // insurance flag. Unit 4 warned that decoded data has to be checked, so
    // the model falls back instead of throwing.
    final Appointment restored = Appointment.fromMap(
      'doc-2',
      <String, dynamic>{'patientName': 'Older Record'},
    );

    expect(restored.patientName, 'Older Record');
    expect(restored.slots, 1);
    expect(restored.insured, isFalse);
    expect(restored.serviceType, ServiceType.general);
    expect(restored.totalFee, 0);
  });
}
