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

/// Home screen, by role.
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

  void _openTransaction(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => TransactionScreen(
          user: user,
          repository: appointmentRepository,
          authService: authService,
        ),
      ),
    );
  }

  void _openReportView(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) =>
            ReportViewScreen(repository: appointmentRepository),
      ),
    );
  }

  void _openAdmin(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => AdminScreen(
          user: user,
          repository: appointmentRepository,
          authService: authService,
        ),
      ),
    );
  }

  Widget _welcome(BuildContext context) {
    final String greetingName =
        user.displayName.isEmpty ? user.email : user.displayName;
    return Text(
      'Welcome, $greetingName',
      style: Theme.of(context).textTheme.headlineSmall,
    );
  }

  Widget _roleLine(BuildContext context) {
    return Text(
      user.isAdmin
          ? 'Signed in as clinic staff.'
          : 'Signed in as a patient.',
      style: Theme.of(context).textTheme.bodyMedium,
    );
  }

  // The third card only exists for staff. That is the visible half of the
  // role rule; firestore.rules is the half that actually refuses the write.
  List<Widget> _cards(BuildContext context) {
    return <Widget>[
      _ActionCard(
        icon: Icons.event_available_outlined,
        title: 'Book an appointment',
        description: 'Transaction screen: enter the visit, calculate '
            'the fee and save the record.',
        onTap: () => _openTransaction(context),
      ),
      _ActionCard(
        icon: Icons.table_rows_outlined,
        title: 'Report view',
        description: 'Display every appointment stored in the database.',
        onTap: () => _openReportView(context),
      ),
      if (user.isAdmin)
        _ActionCard(
          icon: Icons.manage_accounts_outlined,
          title: 'Manage records',
          description: 'Admin screen: update or delete a stored appointment.',
          onTap: () => _openAdmin(context),
        ),
    ];
  }

  // Narrow screens stack the cards, wide ones lay them side by side.
  Widget _cardArea() {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final List<Widget> cards = _cards(context);
        if (constraints.maxWidth > 520) {
          return Wrap(
            spacing: ClinicTheme.gap,
            runSpacing: ClinicTheme.gap,
            children: <Widget>[
              for (final Widget card in cards)
                SizedBox(width: 290, child: card),
            ],
          );
        }
        return Column(
          children: <Widget>[
            for (final Widget card in cards)
              Padding(
                padding: const EdgeInsets.only(bottom: ClinicTheme.gap),
                child: card,
              ),
          ],
        );
      },
    );
  }

  Widget _closeButton(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () =>
          CloseAppAction.run(context, onWeb: () => _signOut(context)),
      icon: const Icon(Icons.power_settings_new),
      label: const Text('Close'),
    );
  }

  Widget _footer() {
    return Text(
      '${Clinic.name} · data store: '
      '${appointmentRepository.backendLabel} · sign-in: '
      '${authService.backendLabel}',
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 11, color: Color(0xFF6B7C7A)),
    );
  }

  @override
  Widget build(BuildContext context) {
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
                  _welcome(context),
                  const SizedBox(height: 4),
                  _roleLine(context),
                  const SizedBox(height: ClinicTheme.gapLarge),
                  _cardArea(),
                  const SizedBox(height: ClinicTheme.gapLarge),
                  _closeButton(context),
                  const SizedBox(height: ClinicTheme.gap),
                  _footer(),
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
