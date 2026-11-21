import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'core/clinic.dart';
import 'core/theme.dart';
import 'data/appointment_repository.dart';
import 'data/auth_service.dart';
import 'data/firestore_appointment_repository.dart';
import 'data/local_appointment_repository.dart';
import 'features/auth/login_screen.dart';
import 'firebase_options.dart';

/// Appointment booking for Al Noor Family Clinic.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  AuthService authService;
  AppointmentRepository appointmentRepository;

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    // Local emulator when USE_EMULATOR is true.
    if (_useEmulator) {
      await _connectToEmulators();
    }

    authService = FirebaseAuthService();
    appointmentRepository = FirestoreAppointmentRepository();
  } catch (error, stackTrace) {
    debugPrint('Firebase did not start, using the local store: $error');
    debugPrintStack(stackTrace: stackTrace);
    authService = LocalAuthService();
    appointmentRepository = LocalAppointmentRepository();
  }

  runApp(
    ClinicBookingApp(
      authService: authService,
      appointmentRepository: appointmentRepository,
    ),
  );
}

const bool _useEmulator =
    bool.fromEnvironment('USE_EMULATOR', defaultValue: false);

const String _emulatorHost =
    String.fromEnvironment('EMULATOR_HOST', defaultValue: 'localhost');

Future<void> _connectToEmulators() async {
  FirebaseFirestore.instance.useFirestoreEmulator(_emulatorHost, 8080);
  await FirebaseAuth.instance.useAuthEmulator(_emulatorHost, 9099);
}

class ClinicBookingApp extends StatelessWidget {
  const ClinicBookingApp({
    required this.authService,
    required this.appointmentRepository,
    super.key,
  });

  final AuthService authService;
  final AppointmentRepository appointmentRepository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '${Clinic.name} Appointments',
      debugShowCheckedModeBanner: false,
      theme: ClinicTheme.build(),
      home: LoginScreen(
        authService: authService,
        appointmentRepository: appointmentRepository,
      ),
    );
  }
}
