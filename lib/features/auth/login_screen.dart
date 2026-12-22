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

/// Login screen.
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
    // Release the controllers with the screen.
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    setState(() => _failure = null);

    // Run every validator on this form.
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

  // The screen title and the line under it.
  Widget _title() {
    return Text(
      'Appointment booking',
      style: Theme.of(context).textTheme.headlineSmall,
    );
  }

  Widget _tagline() {
    return Text(
      Clinic.tagline,
      style: Theme.of(context).textTheme.bodyMedium,
    );
  }

  Widget _emailField() {
    return TextFormField(
      controller: _emailController,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      decoration: const InputDecoration(
        labelText: 'Email',
        hintText: 'name@example.com',
        prefixIcon: Icon(Icons.mail_outline),
      ),
      validator: Validators.email,
    );
  }

  // The eye button on the right flips _hidePassword, nothing else.
  Widget _passwordField() {
    return TextFormField(
      controller: _passwordController,
      obscureText: _hidePassword,
      decoration: InputDecoration(
        labelText: 'Password',
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          tooltip: _hidePassword ? 'Show password' : 'Hide password',
          icon: Icon(
            _hidePassword
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
          ),
          onPressed: () => setState(() => _hidePassword = !_hidePassword),
        ),
      ),
      validator: (String? value) =>
          (value ?? '').isEmpty ? 'Password is required.' : null,
      onFieldSubmitted: (_) => _signIn(),
    );
  }

  // While a sign in is in flight the button shows a spinner and refuses taps.
  Widget _signInButton() {
    return ElevatedButton(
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
    );
  }

  Widget _registerButton() {
    return OutlinedButton(
      onPressed: _busy ? null : _openRegisterScreen,
      child: const Text('Create an account'),
    );
  }

  void _openRegisterScreen() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => RegisterScreen(
          authService: widget.authService,
          appointmentRepository: widget.appointmentRepository,
        ),
      ),
    );
  }

  // Names the store the app is really running on, so a misconfigured
  // Firebase cannot pass unnoticed during a demonstration.
  Widget _storeLabel() {
    return Text(
      'Data store: ${widget.appointmentRepository.backendLabel}',
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 11, color: Color(0xFF6B7C7A)),
    );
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
                        _title(),
                        const SizedBox(height: 4),
                        _tagline(),
                        const SizedBox(height: ClinicTheme.gapLarge),
                        _emailField(),
                        const SizedBox(height: ClinicTheme.gap),
                        _passwordField(),
                        if (_failure != null) ...<Widget>[
                          const SizedBox(height: ClinicTheme.gap),
                          FailureBanner(message: _failure!),
                        ],
                        const SizedBox(height: ClinicTheme.gapLarge),
                        _signInButton(),
                        const SizedBox(height: ClinicTheme.gapSmall),
                        _registerButton(),
                        const SizedBox(height: ClinicTheme.gap),
                        _storeLabel(),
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
