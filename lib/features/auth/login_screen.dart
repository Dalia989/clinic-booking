import 'package:flutter/material.dart';

import '../../core/app_header.dart';
import '../../core/clinic.dart';
import '../../core/failure_banner.dart';
import '../../core/theme.dart';
import '../../data/appointment_repository.dart';
import '../../data/auth_service.dart';
import '../../domain/validators.dart';
import '../home/home_screen.dart';
import 'register_screen.dart';

/// Login UI (brief, page 2).
///
/// Two fields, both validated before anything is sent to Firebase
/// Authentication. The sign-in button is disabled while the request is in
/// flight, which Unit 3 listed as the submitting state: it stops a second tap
/// creating a second request.
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    required this.authService,
    required this.appointmentRepository,
    super.key,
  });

  final AuthService authService;
  final AppointmentRepository appointmentRepository;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _hidePassword = true;
  bool _busy = false;
  String? _failure;

  @override
  void dispose() {
    // Controllers hold on to listeners, so they are released with the screen.
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    setState(() => _failure = null);

    // validate() runs every validator attached to this Form and returns false
    // if any of them produced a message.
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _busy = true);
    try {
      final ClinicUser user = await widget.authService.signIn(
        email: _emailController.text,
        password: _passwordController.text,
      );
      if (!mounted) {
        return;
      }
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (BuildContext context) => HomeScreen(
            user: user,
            authService: widget.authService,
            appointmentRepository: widget.appointmentRepository,
          ),
        ),
      );
    } on AuthFailure catch (failure) {
      setState(() => _failure = failure.message);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const ClinicAppBar(screenTitle: 'Sign in'),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(ClinicTheme.gapLarge),
            child: ConstrainedBox(
              constraints:
                  const BoxConstraints(maxWidth: ClinicTheme.formMaxWidth),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(ClinicTheme.gapLarge),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Text(
                          'Appointment booking',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          Clinic.tagline,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: ClinicTheme.gapLarge),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            hintText: 'name@example.com',
                            prefixIcon: Icon(Icons.mail_outline),
                          ),
                          validator: Validators.email,
                        ),
                        const SizedBox(height: ClinicTheme.gap),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _hidePassword,
                          decoration: InputDecoration(
                            labelText: 'Password',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              tooltip: _hidePassword
                                  ? 'Show password'
                                  : 'Hide password',
                              icon: Icon(
                                _hidePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () => setState(
                                () => _hidePassword = !_hidePassword,
                              ),
                            ),
                          ),
                          validator: (String? value) =>
                              (value ?? '').isEmpty
                                  ? 'Password is required.'
                                  : null,
                          onFieldSubmitted: (_) => _signIn(),
                        ),
                        if (_failure != null) ...<Widget>[
                          const SizedBox(height: ClinicTheme.gap),
                          FailureBanner(message: _failure!),
                        ],
                        const SizedBox(height: ClinicTheme.gapLarge),
                        ElevatedButton(
                          onPressed: _busy ? null : _signIn,
                          child: _busy
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Sign in'),
                        ),
                        const SizedBox(height: ClinicTheme.gapSmall),
                        OutlinedButton(
                          onPressed: _busy
                              ? null
                              : () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (BuildContext context) =>
                                          RegisterScreen(
                                        authService: widget.authService,
                                        appointmentRepository:
                                            widget.appointmentRepository,
                                      ),
                                    ),
                                  ),
                          child: const Text('Create an account'),
                        ),
                        const SizedBox(height: ClinicTheme.gap),
                        Text(
                          'Data store: ${widget.appointmentRepository.backendLabel}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF6B7C7A),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
