import 'package:clinic_booking/core/theme.dart';
import 'package:clinic_booking/data/appointment_repository.dart';
import 'package:clinic_booking/data/auth_service.dart';
import 'package:clinic_booking/data/local_appointment_repository.dart';
import 'package:clinic_booking/domain/appointment.dart';
import 'package:clinic_booking/domain/fee_calculator.dart';
import 'package:clinic_booking/features/admin/appointment_detail_screen.dart';
import 'package:clinic_booking/features/auth/login_screen.dart';
import 'package:clinic_booking/features/report/report_view_screen.dart';
import 'package:clinic_booking/features/transaction/transaction_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Widget tests: the screens driven the way a user drives them.
///
/// Unit 5 described the method used here. The screen is rendered with
/// pumpWidget, text is entered and buttons are tapped through WidgetTester,
/// the frame is advanced so the rebuilt interface appears, and the assertion
/// is made against what is visible rather than against a private field.
void main() {
  const ClinicUser receptionist = ClinicUser(
    uid: 'test-admin',
    email: 'reception@alnoorclinic.om',
    displayName: 'Reception',
    role: ClinicRole.admin,
  );

  /// The test window is widened so the whole form is laid out at once and no
  /// assertion fails merely because a button sits below the fold.
  Future<void> openScreen(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(1100, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(theme: ClinicTheme.build(), home: screen),
    );
    await tester.pumpAndSettle();
  }

  /// Fills the appointment form with values that pass every validator.
  Future<void> fillBookingForm(
    WidgetTester tester, {
    String name = 'Maryam Al Hinai',
    String file = 'AN1042',
    String phone = '91234567',
    String slots = '2',
  }) async {
    await tester.enterText(find.widgetWithText(TextFormField, 'Patient name'), name);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Clinic file number'),
      file,
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Mobile number'),
      phone,
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Number of 15-minute slots'),
      slots,
    );
    await tester.pumpAndSettle();
  }

  /// Opens the date picker and accepts the date it opens on, which is today.
  Future<void> chooseToday(WidgetTester tester) async {
    await tester.tap(find.text('Choose a date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
  }

  group('Transaction screen', () {
    testWidgets('TC-48 the clinic name is in the header', (tester) async {
      await openScreen(
        tester,
        TransactionScreen(
          user: receptionist,
          repository: LocalAppointmentRepository(),
        ),
      );

      expect(find.text('Al Noor Family Clinic'), findsOneWidget);
    });

    testWidgets('TC-49 Calculate on an empty form reports every field',
        (tester) async {
      await openScreen(
        tester,
        TransactionScreen(
          user: receptionist,
          repository: LocalAppointmentRepository(),
        ),
      );

      await tester.tap(find.widgetWithText(ElevatedButton, 'Calculate'));
      await tester.pumpAndSettle();

      expect(find.text('Name is required.'), findsOneWidget);
      expect(find.text('File number is required.'), findsOneWidget);
      expect(find.text('Phone number is required.'), findsOneWidget);
    });

    testWidgets('TC-50 a badly formed phone number is rejected',
        (tester) async {
      await openScreen(
        tester,
        TransactionScreen(
          user: receptionist,
          repository: LocalAppointmentRepository(),
        ),
      );

      await fillBookingForm(tester, phone: '51234567');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Calculate'));
      await tester.pumpAndSettle();

      expect(
        find.text('Enter an 8-digit number starting with 7 or 9.'),
        findsOneWidget,
      );
    });

    testWidgets('TC-51 Calculate without a date asks for one', (tester) async {
      await openScreen(
        tester,
        TransactionScreen(
          user: receptionist,
          repository: LocalAppointmentRepository(),
        ),
      );

      await fillBookingForm(tester);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Calculate'));
      await tester.pumpAndSettle();

      expect(find.text('Choose the appointment date.'), findsOneWidget);
    });

    testWidgets('TC-52 Calculate shows the working and the total',
        (tester) async {
      await openScreen(
        tester,
        TransactionScreen(
          user: receptionist,
          repository: LocalAppointmentRepository(),
        ),
      );

      await fillBookingForm(tester, slots: '3');
      await chooseToday(tester);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Calculate'));
      await tester.pumpAndSettle();

      expect(find.text('Fee calculation'), findsOneWidget);
      expect(find.text('3 slots (45 minutes)'), findsOneWidget);
      expect(find.text('15.000 OMR'), findsWidgets);
    });

    testWidgets('TC-53 INSERT refuses to save an uncalculated booking',
        (tester) async {
      final AppointmentRepository repository = LocalAppointmentRepository();
      await openScreen(
        tester,
        TransactionScreen(user: receptionist, repository: repository),
      );

      await fillBookingForm(tester);
      await chooseToday(tester);
      await tester.tap(find.widgetWithText(ElevatedButton, 'INSERT'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Calculate the fee before saving'),
        findsOneWidget,
      );
      expect(await repository.fetchAll(), isEmpty);
    });

    testWidgets('TC-54 INSERT stores the record after Calculate',
        (tester) async {
      final AppointmentRepository repository = LocalAppointmentRepository();
      await openScreen(
        tester,
        TransactionScreen(user: receptionist, repository: repository),
      );

      await fillBookingForm(tester, name: 'Yousuf Al Balushi', slots: '2');
      await chooseToday(tester);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Calculate'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'INSERT'));
      await tester.pumpAndSettle();

      final List<Appointment> stored = await repository.fetchAll();
      expect(stored, hasLength(1));
      expect(stored.single.patientName, 'Yousuf Al Balushi');
      expect(stored.single.slots, 2);
      expect(stored.single.totalFee, 10.000);
      expect(find.textContaining('Appointment saved'), findsOneWidget);
    });

    testWidgets('TC-55 editing a field invalidates the calculated fee',
        (tester) async {
      await openScreen(
        tester,
        TransactionScreen(
          user: receptionist,
          repository: LocalAppointmentRepository(),
        ),
      );

      await fillBookingForm(tester);
      await chooseToday(tester);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Calculate'));
      await tester.pumpAndSettle();
      expect(find.text('Fee calculation'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Number of 15-minute slots'),
        '5',
      );
      await tester.pumpAndSettle();

      expect(find.text('Fee calculation'), findsNothing);
    });

    testWidgets('TC-56 Reset clears the fields and the calculation',
        (tester) async {
      await openScreen(
        tester,
        TransactionScreen(
          user: receptionist,
          repository: LocalAppointmentRepository(),
        ),
      );

      await fillBookingForm(tester, name: 'Maryam Al Hinai');
      await chooseToday(tester);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Calculate'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(OutlinedButton, 'Reset'));
      await tester.pumpAndSettle();

      expect(find.text('Maryam Al Hinai'), findsNothing);
      expect(find.text('Fee calculation'), findsNothing);
      expect(find.text('Choose a date'), findsOneWidget);
    });

    testWidgets('TC-57 Close asks for confirmation before acting',
        (tester) async {
      await openScreen(
        tester,
        TransactionScreen(
          user: receptionist,
          repository: LocalAppointmentRepository(),
        ),
      );

      await tester.tap(find.widgetWithText(OutlinedButton, 'Close'));
      await tester.pumpAndSettle();

      expect(find.text('Close the application?'), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Cancel'), findsOneWidget);
    });
  });

  group('Report view', () {
    testWidgets('TC-58 an empty collection shows a message, not a blank page',
        (tester) async {
      await openScreen(
        tester,
        ReportViewScreen(repository: LocalAppointmentRepository()),
      );

      expect(
        find.textContaining('No appointments have been booked yet'),
        findsOneWidget,
      );
    });

    testWidgets('TC-59 every stored record is listed with its total',
        (tester) async {
      final AppointmentRepository repository = LocalAppointmentRepository();
      await repository.insert(
        Appointment(
          id: '',
          patientName: 'Maryam Al Hinai',
          fileNumber: 'AN1042',
          phone: '91234567',
          department: 'Paediatrics',
          date: DateTime(2026, 12, 15),
          slots: 2,
          serviceType: ServiceType.general,
          insured: false,
          totalFee: 10.000,
          createdAt: DateTime(2026, 11, 20, 9),
        ),
      );
      await repository.insert(
        Appointment(
          id: '',
          patientName: 'Noor Al Zadjali',
          fileNumber: 'AN2088',
          phone: '71234567',
          department: 'Dermatology',
          date: DateTime(2026, 12, 16),
          slots: 1,
          serviceType: ServiceType.specialist,
          insured: true,
          totalFee: 6.400,
          createdAt: DateTime(2026, 11, 20, 10),
        ),
      );

      await openScreen(tester, ReportViewScreen(repository: repository));

      expect(find.text('Maryam Al Hinai'), findsOneWidget);
      expect(find.text('Noor Al Zadjali'), findsOneWidget);
      expect(find.text('10.000 OMR'), findsOneWidget);
      expect(find.text('6.400 OMR'), findsOneWidget);
      expect(find.textContaining('2 appointments'), findsOneWidget);
      expect(find.textContaining('total billed 16.400 OMR'), findsOneWidget);
    });
  });

  group('Appointment record screen', () {
    Appointment stored() {
      return Appointment(
        id: 'local-1',
        patientName: 'Maryam Al Hinai',
        fileNumber: 'AN1042',
        phone: '91234567',
        department: 'General Medicine',
        date: DateTime(2026, 12, 15),
        slots: 2,
        serviceType: ServiceType.general,
        insured: false,
        totalFee: 10.000,
        createdAt: DateTime(2026, 11, 20, 9),
      );
    }

    testWidgets('TC-60 every field is disabled when the record opens',
        (tester) async {
      await openScreen(
        tester,
        AppointmentDetailScreen(
          appointment: stored(),
          repository: LocalAppointmentRepository(),
        ),
      );

      final Iterable<TextField> fields =
          tester.widgetList<TextField>(find.byType(TextField));

      expect(fields, isNotEmpty);
      for (final TextField field in fields) {
        expect(field.enabled, isFalse);
      }
      expect(find.textContaining('The fields are locked'), findsOneWidget);
    });

    testWidgets('TC-61 UPDATE opens the edit box over the locked record',
        (tester) async {
      await openScreen(
        tester,
        AppointmentDetailScreen(
          appointment: stored(),
          repository: LocalAppointmentRepository(),
        ),
      );

      await tester.tap(find.widgetWithText(ElevatedButton, 'UPDATE'));
      await tester.pumpAndSettle();

      expect(find.text('Edit appointment'), findsOneWidget);
      expect(find.widgetWithText(ElevatedButton, 'Save changes'), findsOneWidget);
    });

    testWidgets('TC-62 saving the edit box recalculates the fee and stores it',
        (tester) async {
      final AppointmentRepository repository = LocalAppointmentRepository();
      final Appointment saved = await repository.insert(stored());

      await openScreen(
        tester,
        AppointmentDetailScreen(
          appointment: saved,
          repository: repository,
        ),
      );

      await tester.tap(find.widgetWithText(ElevatedButton, 'UPDATE'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Number of 15-minute slots'),
        '4',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Save changes'));
      await tester.pumpAndSettle();

      final List<Appointment> records = await repository.fetchAll();
      expect(records.single.slots, 4);
      expect(records.single.totalFee, 20.000);
      expect(find.textContaining('was updated'), findsOneWidget);
    });

    testWidgets('TC-63 the edit box refuses an out of range duration',
        (tester) async {
      final AppointmentRepository repository = LocalAppointmentRepository();
      final Appointment saved = await repository.insert(stored());

      await openScreen(
        tester,
        AppointmentDetailScreen(appointment: saved, repository: repository),
      );

      await tester.tap(find.widgetWithText(ElevatedButton, 'UPDATE'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Number of 15-minute slots'),
        '12',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Save changes'));
      await tester.pumpAndSettle();

      expect(find.text('Maximum 8 slots in one visit.'), findsOneWidget);
      // The dialog stays open and nothing was written.
      expect(find.text('Edit appointment'), findsOneWidget);
      expect((await repository.fetchAll()).single.slots, 2);
    });
  });

  group('Login screen', () {
    testWidgets('TC-64 an invalid email is caught before any request',
        (tester) async {
      await openScreen(
        tester,
        LoginScreen(
          authService: LocalAuthService(),
          appointmentRepository: LocalAppointmentRepository(),
        ),
      );

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'dalya.example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'clinic24',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
      await tester.pumpAndSettle();

      expect(
        find.text('Enter a valid email, for example name@example.com'),
        findsOneWidget,
      );
    });

    testWidgets('TC-65 an empty password is caught', (tester) async {
      await openScreen(
        tester,
        LoginScreen(
          authService: LocalAuthService(),
          appointmentRepository: LocalAppointmentRepository(),
        ),
      );

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'dalya@example.com',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
      await tester.pumpAndSettle();

      expect(find.text('Password is required.'), findsOneWidget);
    });

    testWidgets('TC-66 a wrong password for a known account is refused',
        (tester) async {
      final LocalAuthService auth = LocalAuthService();
      await auth.register(
        name: 'Maryam Al Hinai',
        email: 'maryam@example.com',
        password: 'clinic24',
      );

      await openScreen(
        tester,
        LoginScreen(
          authService: auth,
          appointmentRepository: LocalAppointmentRepository(),
        ),
      );

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'maryam@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'wrongpass9',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
      await tester.pumpAndSettle();

      expect(find.text('Email or password is incorrect.'), findsOneWidget);
    });
  });
}
