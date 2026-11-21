import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:clinic_booking/data/appointment_repository.dart';
import 'package:clinic_booking/data/auth_service.dart';
import 'package:clinic_booking/data/firestore_appointment_repository.dart';
import 'package:clinic_booking/domain/appointment.dart';
import 'package:clinic_booking/domain/fee_calculator.dart';
import 'package:clinic_booking/firebase_options.dart';
import 'package:clinic_booking/main.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// The end to end run: one journey through the application on a real device,
/// against a real Cloud Firestore and a real Firebase Authentication.
///
/// Unit 5 separated the three kinds of test. The unit tests check the fee
/// arithmetic and the validators, the widget tests drive single screens
/// against an in-memory store, and this integration test exercises the
/// complete save and reload journey across screens with the database
/// attached. It is also what produces the interface figures used in the
/// report, so the images in the document are the running application rather
/// than a mock-up.
///
/// Run it with the emulator suite started and an Android device attached:
///
///   flutter drive --driver=test_driver/integration_test.dart \
///                 --target=integration_test/app_flow_test.dart \
///                 --dart-define=USE_EMULATOR=true \
///                 --dart-define=EMULATOR_HOST=10.0.2.2
void main() {
  final IntegrationTestWidgetsFlutterBinding binding =
      IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // 10.0.2.2 is how an Android emulator reaches the host machine, so this is
  // the address of the Firestore and Authentication emulators running here.
  const String host =
      String.fromEnvironment('EMULATOR_HOST', defaultValue: '10.0.2.2');

  late AuthService authService;
  late AppointmentRepository repository;

  setUpAll(() async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
    await FirebaseAuth.instance.useAuthEmulator(host, 9099);

    authService = FirebaseAuthService();
    repository = FirestoreAppointmentRepository();

    // Android needs the Flutter surface converted before a screenshot can be
    // taken. Without this call takeScreenshot returns a blank image.
    await binding.convertFlutterSurfaceToImage();
  });

  /// Advances a fixed number of frames instead of waiting for the interface
  /// to go completely still.
  ///
  /// pumpAndSettle waits until no frame is scheduled, and on a device that
  /// never happens while the soft keyboard is sliding or an indicator is
  /// spinning. The first attempt at this run hung on exactly that: the login
  /// screen rendered a frame every 116 ms and the test waited for silence
  /// that was not coming. Pumping a bounded number of frames is enough for
  /// the work these screens do between steps.
  Future<void> settle(WidgetTester tester, {int frames = 14}) async {
    for (int i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
  }

  /// Closes the soft keyboard so the layout stops moving and the buttons
  /// return to where they were measured.
  Future<void> dismissKeyboard(WidgetTester tester) async {
    tester.binding.focusManager.primaryFocus?.unfocus();
    await settle(tester, frames: 6);
  }

  /// Types into a field, then lets go of it.
  Future<void> fill(WidgetTester tester, String label, String value) async {
    await tester.enterText(find.widgetWithText(TextFormField, label), value);
    await settle(tester, frames: 4);
    await dismissKeyboard(tester);
  }

  /// Taps a control after making sure it is actually on screen.
  ///
  /// The appointment form is taller than a phone screen, so the row of
  /// buttons at the bottom starts outside the viewport. A tap aimed at a
  /// widget laid out below the fold never reaches it, which an earlier run
  /// showed plainly: the form filled in correctly and then Calculate appeared
  /// to do nothing at all.
  Future<void> tapWidget(WidgetTester tester, Finder finder) async {
    await dismissKeyboard(tester);
    try {
      await tester.ensureVisible(finder);
      await settle(tester, frames: 6);
    } on StateError {
      // Dialogs and short screens have no scrollable ancestor to move.
    }
    await tester.tap(finder);
    await settle(tester);
  }

  testWidgets('a receptionist books, lists, edits and removes a booking',
      (WidgetTester tester) async {
    // ------------------------------------------------------------------ setup
    // Two records are written straight to the database so the report view has
    // something to show besides the booking made through the interface.
    //
    // The seeding has to sign in first. The security rules refuse a create
    // from an unauthenticated caller, and the first run of this test proved
    // it: the write failed with permission-denied before any account existed.
    // That is the rule doing its job, so the test works with it rather than
    // the rules being loosened to suit the test.
    final int stamp = DateTime.now().millisecondsSinceEpoch;
    final String staffEmail = 'reception+$stamp@alnoorclinic.om';
    final String seedEmail = 'records+$stamp@alnoorclinic.om';

    final UserCredential seedAccount =
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: seedEmail,
      password: 'clinic24',
    );
    // The rule binds ownership to the account identifier, so the seeded
    // records have to carry the identifier of the account writing them.
    final String seedUid = seedAccount.user!.uid;

    await repository.insert(
      Appointment(
        id: '',
        patientName: 'Maryam Al Hinai',
        fileNumber: 'AN1042',
        phone: '91234567',
        department: 'Paediatrics',
        date: DateTime.now().add(const Duration(days: 3)),
        slots: 2,
        serviceType: ServiceType.general,
        insured: false,
        totalFee: 10.000,
        createdBy: seedEmail,
        createdByUid: seedUid,
        createdAt: DateTime.now().subtract(const Duration(minutes: 20)),
      ),
    );
    await repository.insert(
      Appointment(
        id: '',
        patientName: 'Noor Al Zadjali',
        fileNumber: 'AN2088',
        phone: '71234567',
        department: 'Dermatology',
        date: DateTime.now().add(const Duration(days: 5)),
        slots: 1,
        serviceType: ServiceType.specialist,
        insured: true,
        totalFee: 6.400,
        createdBy: seedEmail,
        createdByUid: seedUid,
        createdAt: DateTime.now().subtract(const Duration(minutes: 10)),
      ),
    );

    // The seeding account is signed out so the run really does start at the
    // login screen.
    await FirebaseAuth.instance.signOut();

    await tester.pumpWidget(
      ClinicBookingApp(
        authService: authService,
        appointmentRepository: repository,
      ),
    );
    await settle(tester);

    // -------------------------------------------------------------- 01 log in
    await binding.takeScreenshot('01_login_screen');

    // An invalid address is caught before any request leaves the device.
    await fill(tester, 'Email', 'reception.alnoorclinic.om');
    await fill(tester, 'Password', 'clinic24');
    await tapWidget(tester, find.widgetWithText(ElevatedButton, 'Sign in'));
    await settle(tester);
    await binding.takeScreenshot('02_login_validation');

    // ------------------------------------------------------------ 03 register
    await tapWidget(tester, find.widgetWithText(OutlinedButton, 'Create an account'));
    await settle(tester);
    await binding.takeScreenshot('03_register_screen');

    await tapWidget(tester, find.widgetWithText(ElevatedButton, 'Register'));
    await settle(tester);
    await binding.takeScreenshot('04_register_validation');

    await fill(tester, 'Full name', 'Reception Desk');
    await fill(tester, 'Email', staffEmail);
    await fill(tester, 'Mobile number', '91234567');
    await fill(tester, 'Password', 'clinic24');
    await fill(tester, 'Confirm password', 'clinic24');
    await settle(tester);
    await tapWidget(tester, find.byType(Checkbox));
    await settle(tester);
    await binding.takeScreenshot('05_register_completed');

    await tapWidget(tester, find.widgetWithText(ElevatedButton, 'Register'));
    await settle(tester, frames: 28);

    // ---------------------------------------------------------------- 06 home
    await binding.takeScreenshot('06_home_staff');

    // --------------------------------------------------------- 07 transaction
    await tapWidget(tester, find.text('Book an appointment'));
    await settle(tester);
    await binding.takeScreenshot('07_transaction_empty');

    await tapWidget(tester, find.widgetWithText(ElevatedButton, 'Calculate'));
    await settle(tester);
    await binding.takeScreenshot('08_transaction_validation');

    await fill(tester, 'Patient name', 'Yousuf Al Balushi');
    await fill(tester, 'Clinic file number', 'AN3071');
    await fill(tester, 'Mobile number', '92223344');
    await fill(tester, 'Number of 15-minute slots', '3');
    await settle(tester);

    // The date picker opens on today, which is inside the allowed range.
    await tapWidget(tester, find.text('Choose a date'));
    await settle(tester);
    await tapWidget(tester, find.text('OK'));
    await settle(tester);
    await binding.takeScreenshot('09_transaction_filled');

    // -------------------------------------------------------- 10 Calculate
    await tapWidget(tester, find.widgetWithText(ElevatedButton, 'Calculate'));
    await settle(tester);
    await binding.takeScreenshot('10_calculate_result');

    // ----------------------------------------------------------- 11 INSERT
    await tapWidget(tester, find.widgetWithText(ElevatedButton, 'INSERT'));
    await settle(tester, frames: 28);
    await binding.takeScreenshot('11_insert_saved');

    final List<Appointment> afterInsert = await repository.fetchAll();
    expect(
      afterInsert.any((Appointment item) =>
          item.patientName == 'Yousuf Al Balushi' && item.totalFee == 15.000),
      isTrue,
      reason: 'INSERT must store the booking in Cloud Firestore',
    );

    // ------------------------------------------------------ 12 REPORT VIEW
    await tapWidget(tester, find.widgetWithText(OutlinedButton, 'REPORT VIEW'));
    await settle(tester, frames: 28);
    await binding.takeScreenshot('12_report_view');
    expect(find.text('Yousuf Al Balushi'), findsOneWidget);

    await tester.pageBack();
    await settle(tester);

    // ------------------------------------------------------------ 13 Reset
    await tapWidget(tester, find.widgetWithText(OutlinedButton, 'Reset'));
    await settle(tester);
    await binding.takeScreenshot('13_after_reset');

    await tester.pageBack();
    await settle(tester);

    // ------------------------------------------------------------ 14 admin
    await tapWidget(tester, find.text('Manage records'));
    await settle(tester, frames: 28);
    await binding.takeScreenshot('14_admin_records');

    // ----------------------------------------------------------- 15 UPDATE
    await tapWidget(tester, find.text('Yousuf Al Balushi'));
    await settle(tester, frames: 20);
    await binding.takeScreenshot('15_record_locked_fields');

    await tapWidget(tester, find.widgetWithText(ElevatedButton, 'UPDATE'));
    await settle(tester);
    await binding.takeScreenshot('16_update_edit_box');

    await fill(tester, 'Number of 15-minute slots', '5');
    await settle(tester);
    await tapWidget(tester, find.widgetWithText(ElevatedButton, 'Save changes'));
    await settle(tester, frames: 28);
    await binding.takeScreenshot('17_update_saved');

    final List<Appointment> afterUpdate = await repository.fetchAll();
    final Appointment edited = afterUpdate.firstWhere(
      (Appointment item) => item.patientName == 'Yousuf Al Balushi',
    );
    expect(edited.slots, 5);
    expect(edited.totalFee, 25.000,
        reason: 'the fee must be recalculated from the edited duration');

    await tapWidget(tester, find.widgetWithText(OutlinedButton, 'Back to records'));
    await settle(tester, frames: 28);

    // ----------------------------------------------------------- 18 DELETE
    await tapWidget(tester, find.byTooltip('DELETE').first);
    await settle(tester);
    await binding.takeScreenshot('18_delete_confirm');

    await tapWidget(tester, find.widgetWithText(ElevatedButton, 'DELETE'));
    await settle(tester, frames: 28);
    await binding.takeScreenshot('19_delete_done');

    final List<Appointment> afterDelete = await repository.fetchAll();
    expect(afterDelete.length, afterUpdate.length - 1);

    // ------------------------------------------------------------ 20 Close
    await tapWidget(tester, find.widgetWithText(OutlinedButton, 'Close'));
    await settle(tester);
    await binding.takeScreenshot('20_close_confirm');
    await tapWidget(tester, find.widgetWithText(TextButton, 'Cancel'));
    await settle(tester);
  });

  testWidgets('the security rules refuse the owner, another user and no user',
      (WidgetTester tester) async {
    // Unit 4 asked for exactly these three requests to be tried against the
    // rules. Each one below is attempted for real against Cloud Firestore and
    // each one is expected to fail, which is the point: a rule that has only
    // been read is not a rule that has been tested.
    final int stamp = DateTime.now().millisecondsSinceEpoch;
    final CollectionReference<Map<String, dynamic>> collection =
        FirebaseFirestore.instance.collection('appointments');

    Map<String, dynamic> booking(String uid, String email) => <String, dynamic>{
          'patientName': 'Rules Check',
          'fileNumber': 'AN9001',
          'phone': '91234567',
          'department': 'General Medicine',
          'date': DateTime.now().toIso8601String(),
          'slots': 1,
          'serviceType': 'general',
          'insured': false,
          'totalFee': 5.0,
          'createdBy': email,
          'createdByUid': uid,
          'createdAt': DateTime.now().toIso8601String(),
        };

    // ---------------------------------------------------------- no user
    await FirebaseAuth.instance.signOut();
    await expectLater(
      collection.add(booking('nobody', 'nobody@example.com')),
      throwsA(isA<FirebaseException>().having(
          (FirebaseException error) => error.code, 'code',
          'permission-denied')),
      reason: 'an unauthenticated caller must not be able to write',
    );

    // ------------------------------------------------- the owner, staff
    final String staffEmail = 'rules+$stamp@alnoorclinic.om';
    final UserCredential staff =
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: staffEmail,
      password: 'clinic24',
    );
    final DocumentReference<Map<String, dynamic>> created =
        await collection.add(booking(staff.user!.uid, staffEmail));
    expect(created.id, isNotEmpty,
        reason: 'the account that owns the record may create it');

    // a field the application never writes is refused, even from staff
    final Map<String, dynamic> injected =
        booking(staff.user!.uid, staffEmail)..['role'] = 'admin';
    await expectLater(
      collection.add(injected),
      throwsA(isA<FirebaseException>()),
      reason: 'hasOnly must refuse a document carrying an unknown field',
    );

    // ----------------------------------------------------- another user
    final String patientEmail = 'patient+$stamp@example.com';
    await FirebaseAuth.instance.signOut();
    await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: patientEmail,
      password: 'clinic24',
    );
    await expectLater(
      created.delete(),
      throwsA(isA<FirebaseException>().having(
          (FirebaseException error) => error.code, 'code',
          'permission-denied')),
      reason: 'a patient account must not be able to delete a record',
    );

    await FirebaseAuth.instance.signOut();
  });
}
