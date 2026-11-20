import 'package:flutter/material.dart';

import '../../core/app_header.dart';
import '../../core/failure_banner.dart';
import '../../core/theme.dart';
import '../../data/appointment_repository.dart';
import '../../data/auth_service.dart';
import '../../domain/validators.dart';
import '../home/home_screen.dart';

/// Register UI (brief, page 2).
///
/// Five fields, each with its own rule. The rules live in Validators so the
/// same message appears here and on every other form, and so each rule can be
/// unit tested without opening a screen.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({
    required this.authService,
    required this.appointmentRepository,
    super.key,
  });

  final AuthService authService;
  final AppointmentRepository appointmentRepository;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();

  bool _busy = false;
  bool _acceptedTerms = false;
  String? _failure;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    setState(() => _failure = null);

    if (!_formKey.currentState!.validate()) {
      return;
    }

    // The consent tick is not a TextFormField, so the Form cannot validate it.
    // It is checked here instead of being quietly ignored.
    if (!_acceptedTerms) {
      setState(() => _failure =
          'Please confirm that the clinic may store these details.');
      return;
    }

    setState(() => _busy = true);
    try {
      final ClinicUser user = await widget.authService.register(
        name: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
      );
      if (!mounted) {
        return;
      }
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (BuildContext context) => HomeScreen(
            user: user,
            authService: widget.authService,
            appointmentRepository: widget.appointmentRepository,
          ),
        ),
        (Route<dynamic> route) => false,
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
      appBar: const ClinicAppBar(screenTitle: 'Create an account'),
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
                          'New patient registration',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: ClinicTheme.gapLarge),
                        TextFormField(
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Full name',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          validator: Validators.name,
                        ),
                        const SizedBox(height: ClinicTheme.gap),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            prefixIcon: Icon(Icons.mail_outline),
                          ),
                          validator: Validators.email,
                        ),
                        const SizedBox(height: ClinicTheme.gap),
                        TextFormField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Mobile number',
                            hintText: '9xxxxxxx',
                            prefixIcon: Icon(Icons.phone_outlined),
                          ),
                          validator: Validators.phone,
                        ),
                        const SizedBox(height: ClinicTheme.gap),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: true,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Password',
                            helperText: 'At least 8 characters, letters and numbers',
                            prefixIcon: Icon(Icons.lock_outline),
                          ),
                          validator: Validators.password,
                        ),
                        const SizedBox(height: ClinicTheme.gap),
                        TextFormField(
                          controller: _confirmController,
                          obscureText: true,
                          decoration: const InputDecoration(
                            labelText: 'Confirm password',
                            prefixIcon: Icon(Icons.lock_reset_outlined),
                          ),
                          validator: (String? value) =>
                              Validators.confirmPassword(
                            value,
                            _passwordController.text,
                          ),
                        ),
                        const SizedBox(height: ClinicTheme.gapSmall),
                        CheckboxListTile(
                          value: _acceptedTerms,
                          onChanged: (bool? value) =>
                              setState(() => _acceptedTerms = value ?? false),
                          controlAffinity: ListTileControlAffinity.leading,
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'The clinic may store my contact details for '
                            'appointment reminders.',
                            style: TextStyle(fontSize: 13),
                          ),
                        ),
                        if (_failure != null) ...<Widget>[
                          const SizedBox(height: ClinicTheme.gapSmall),
                          FailureBanner(message: _failure!),
                        ],
                        const SizedBox(height: ClinicTheme.gapLarge),
                        ElevatedButton(
                          onPressed: _busy ? null : _register,
                          child: _busy
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Register'),
                        ),
                        const SizedBox(height: ClinicTheme.gapSmall),
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => Navigator.of(context).pop(),
                          child: const Text('I already have an account'),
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
