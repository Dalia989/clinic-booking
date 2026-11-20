import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/app_header.dart';
import '../../core/clinic.dart';
import '../../core/close_action.dart';
import '../../core/failure_banner.dart';
import '../../core/theme.dart';
import '../../data/appointment_repository.dart';
import '../../data/auth_service.dart';
import '../../domain/appointment.dart';
import '../report/report_view_screen.dart';
import 'appointment_detail_screen.dart';

/// Admin UI (brief, page 2): the screen clinic staff use to manage stored
/// records. It carries DELETE, and it is the way into the record screen that
/// carries UPDATE.
///
/// A deletion is confirmed first and names the patient in the question, because
/// the row and the button are small and the action cannot be undone.
class AdminScreen extends StatefulWidget {
  const AdminScreen({
    required this.user,
    required this.repository,
    super.key,
  });

  final ClinicUser user;
  final AppointmentRepository repository;

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');

  List<Appointment> _records = const <Appointment>[];
  bool _loading = true;
  String? _error;
  String? _message;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final List<Appointment> records = await widget.repository.fetchAll();
      if (!mounted) {
        return;
      }
      setState(() => _records = records);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _error = 'The records could not be read: $error');
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  // ------------------------------------------------------------------- DELETE
  Future<void> _delete(Appointment record) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Delete this appointment?'),
        content: Text(
          '${record.patientName}, file ${record.fileNumber}, '
          '${_dateFormat.format(record.date)}.\n\n'
          'The record will be removed from the database and cannot be '
          'recovered.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: ClinicTheme.danger,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('DELETE'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    try {
      await widget.repository.delete(record.id);
      if (!mounted) {
        return;
      }
      setState(() => _message =
          'Deleted the appointment for ${record.patientName}.');
      await _load();
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _error = 'The record could not be deleted: $error');
    }
  }

  // ------------------------------------------------------------------- UPDATE
  Future<void> _openRecord(Appointment record) async {
    final bool? changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (BuildContext context) => AppointmentDetailScreen(
          appointment: record,
          repository: widget.repository,
        ),
      ),
    );

    if (changed == true) {
      setState(() => _message =
          'Updated the appointment for ${record.patientName}.');
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ClinicAppBar(
        screenTitle: 'Manage appointments',
        actions: <Widget>[
          IconButton(
            tooltip: 'Reload',
            icon: const Icon(Icons.refresh),
            onPressed: _load,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Container(
              width: double.infinity,
              color: const Color(0xFFEAF4F2),
              padding: const EdgeInsets.symmetric(
                horizontal: ClinicTheme.gap,
                vertical: 10,
              ),
              child: Text(
                'Signed in as ${widget.user.email} · '
                '${_records.length} records in '
                '${widget.repository.backendLabel}',
                style: const TextStyle(fontSize: 12),
              ),
            ),
            if (_error != null || _message != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  ClinicTheme.gap,
                  ClinicTheme.gap,
                  ClinicTheme.gap,
                  0,
                ),
                child: _error != null
                    ? FailureBanner(message: _error!)
                    : SuccessBanner(message: _message!),
              ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _records.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(ClinicTheme.gapLarge),
                            child: Text(
                              'There are no appointments to manage yet.',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(ClinicTheme.gap),
                          itemCount: _records.length,
                          itemBuilder: (BuildContext context, int index) {
                            final Appointment record = _records[index];
                            return Padding(
                              padding: const EdgeInsets.only(
                                bottom: ClinicTheme.gapSmall,
                              ),
                              child: Card(
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: ClinicTheme.gap,
                                    vertical: 6,
                                  ),
                                  title: Text(record.patientName),
                                  subtitle: Text(
                                    'File ${record.fileNumber} · '
                                    '${record.department} · '
                                    '${_dateFormat.format(record.date)} · '
                                    '${record.totalFee.toStringAsFixed(3)} '
                                    '${Clinic.currency}',
                                    style: const TextStyle(fontSize: 12.5),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      IconButton(
                                        tooltip: 'Open record',
                                        icon: const Icon(
                                          Icons.edit_note_outlined,
                                        ),
                                        onPressed: () => _openRecord(record),
                                      ),
                                      IconButton(
                                        tooltip: 'DELETE',
                                        color: ClinicTheme.danger,
                                        icon: const Icon(
                                          Icons.delete_outline,
                                        ),
                                        onPressed: () => _delete(record),
                                      ),
                                    ],
                                  ),
                                  onTap: () => _openRecord(record),
                                ),
                              ),
                            );
                          },
                        ),
            ),
            Padding(
              padding: const EdgeInsets.all(ClinicTheme.gap),
              child: Wrap(
                spacing: ClinicTheme.gapSmall,
                runSpacing: ClinicTheme.gapSmall,
                alignment: WrapAlignment.center,
                children: <Widget>[
                  ElevatedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (BuildContext context) => ReportViewScreen(
                          repository: widget.repository,
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.table_rows_outlined),
                    label: const Text('REPORT VIEW'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => CloseAppAction.run(
                      context,
                      onWeb: () => Navigator.of(context).pop(),
                    ),
                    icon: const Icon(Icons.power_settings_new),
                    label: const Text('Close'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
