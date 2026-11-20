import 'package:flutter/material.dart';

import '../../core/app_header.dart';
import '../../core/clinic.dart';
import '../../core/close_action.dart';
import '../../core/theme.dart';
import '../../data/appointment_repository.dart';
import '../../data/auth_service.dart';
import '../admin/admin_screen.dart';
import '../auth/login_screen.dart';
import '../report/report_view_screen.dart';
import '../transaction/transaction_screen.dart';

/// Where a signed-in user lands.
///
/// The screen exists so that authorisation is visible rather than implied:
/// a patient sees booking and their own report, while the record management
/// card is built only for a staff account. Unit 4 put it plainly, and the
/// report repeats it, that hiding a button is presentation and not protection.
/// The Firestore security rules are what actually stop a patient writing
/// someone else's record.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    required this.user,
    required this.authService,
    required this.appointmentRepository,
    super.key,
  });

  final ClinicUser user;
  final AuthService authService;
  final AppointmentRepository appointmentRepository;

  Future<void> _signOut(BuildContext context) async {
    await authService.signOut();
    if (!context.mounted) {
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => LoginScreen(
          authService: authService,
          appointmentRepository: appointmentRepository,
        ),
      ),
      (Route<dynamic> route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final String greetingName =
        user.displayName.isEmpty ? user.email : user.displayName;

    return Scaffold(
      appBar: ClinicAppBar(
        screenTitle: user.isAdmin ? 'Reception desk' : 'Patient home',
        actions: <Widget>[
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: () => _signOut(context),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(ClinicTheme.gapLarge),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    'Welcome, $greetingName',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user.isAdmin
                        ? 'Signed in as clinic staff.'
                        : 'Signed in as a patient.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: ClinicTheme.gapLarge),

                  // LayoutBuilder is how Unit 3 read the space a parent is
                  // offering: one column on a phone, two side by side once
                  // there is room for them.
                  LayoutBuilder(
                    builder: (BuildContext context, BoxConstraints constraints) {
                      final bool wide = constraints.maxWidth > 520;
                      final List<Widget> cards = <Widget>[
                        _ActionCard(
                          icon: Icons.event_available_outlined,
                          title: 'Book an appointment',
                          description:
                              'Transaction screen: enter the visit, calculate '
                              'the fee and save the record.',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (BuildContext context) =>
                                  TransactionScreen(
                                user: user,
                                repository: appointmentRepository,
                              ),
                            ),
                          ),
                        ),
                        _ActionCard(
                          icon: Icons.table_rows_outlined,
                          title: 'Report view',
                          description:
                              'Display every appointment stored in the '
                              'database.',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (BuildContext context) =>
                                  ReportViewScreen(
                                repository: appointmentRepository,
                              ),
                            ),
                          ),
                        ),
                        if (user.isAdmin)
                          _ActionCard(
                            icon: Icons.manage_accounts_outlined,
                            title: 'Manage records',
                            description:
                                'Admin screen: update or delete a stored '
                                'appointment.',
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (BuildContext context) => AdminScreen(
                                  user: user,
                                  repository: appointmentRepository,
                                ),
                              ),
                            ),
                          ),
                      ];

                      if (!wide) {
                        return Column(
                          children: <Widget>[
                            for (final Widget card in cards)
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: ClinicTheme.gap,
                                ),
                                child: card,
                              ),
                          ],
                        );
                      }

                      return Wrap(
                        spacing: ClinicTheme.gap,
                        runSpacing: ClinicTheme.gap,
                        children: <Widget>[
                          for (final Widget card in cards)
                            SizedBox(width: 290, child: card),
                        ],
                      );
                    },
                  ),

                  const SizedBox(height: ClinicTheme.gapLarge),
                  OutlinedButton.icon(
                    onPressed: () => CloseAppAction.run(
                      context,
                      onWeb: () => _signOut(context),
                    ),
                    icon: const Icon(Icons.power_settings_new),
                    label: const Text('Close'),
                  ),
                  const SizedBox(height: ClinicTheme.gap),
                  Text(
                    '${Clinic.name} · data store: '
                    '${appointmentRepository.backendLabel} · sign-in: '
                    '${authService.backendLabel}',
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
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(ClinicTheme.gap),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(icon, color: ClinicTheme.teal, size: 28),
              const SizedBox(height: ClinicTheme.gapSmall),
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(description, style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
        ),
      ),
    );
  }
}
