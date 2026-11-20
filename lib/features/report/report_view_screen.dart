import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/app_header.dart';
import '../../core/clinic.dart';
import '../../core/failure_banner.dart';
import '../../core/theme.dart';
import '../../data/appointment_repository.dart';
import '../../domain/appointment.dart';

/// REPORT VIEW (brief, page 3): display all the data.
///
/// The screen shows the four states Unit 4 asked for and nothing is left
/// implicit: loading while the request is open, an error with a way to retry,
/// an empty message when the collection has no documents yet, and the table
/// once records arrive.
class ReportViewScreen extends StatefulWidget {
  const ReportViewScreen({required this.repository, super.key});

  final AppointmentRepository repository;

  @override
  State<ReportViewScreen> createState() => _ReportViewScreenState();
}

class _ReportViewScreenState extends State<ReportViewScreen> {
  late Future<List<Appointment>> _pending;
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');

  @override
  void initState() {
    super.initState();
    _pending = widget.repository.fetchAll();
  }

  void _reload() {
    setState(() => _pending = widget.repository.fetchAll());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ClinicAppBar(
        screenTitle: 'Report view',
        actions: <Widget>[
          IconButton(
            tooltip: 'Reload',
            icon: const Icon(Icons.refresh),
            onPressed: _reload,
          ),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder<List<Appointment>>(
          future: _pending,
          builder: (
            BuildContext context,
            AsyncSnapshot<List<Appointment>> snapshot,
          ) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(ClinicTheme.gapLarge),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      FailureBanner(
                        message:
                            'The appointment list could not be read from '
                            '${widget.repository.backendLabel}. '
                            '${snapshot.error}',
                      ),
                      const SizedBox(height: ClinicTheme.gap),
                      ElevatedButton(
                        onPressed: _reload,
                        child: const Text('Try again'),
                      ),
                    ],
                  ),
                ),
              );
            }

            final List<Appointment> records =
                snapshot.data ?? const <Appointment>[];

            if (records.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(ClinicTheme.gapLarge),
                  child: Text(
                    'No appointments have been booked yet.\n'
                    'Save one on the appointment screen and reload this view.',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }

            final double totalBilled = records.fold<double>(
              0,
              (double sum, Appointment item) => sum + item.totalFee,
            );

            return Column(
              children: <Widget>[
                Container(
                  width: double.infinity,
                  color: const Color(0xFFEAF4F2),
                  padding: const EdgeInsets.symmetric(
                    horizontal: ClinicTheme.gap,
                    vertical: 10,
                  ),
                  child: Text(
                    '${records.length} appointments · '
                    'total billed ${totalBilled.toStringAsFixed(3)} '
                    '${Clinic.currency} · read from '
                    '${widget.repository.backendLabel}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                Expanded(
                  // ListView.builder creates rows as they scroll into view,
                  // which Unit 5 gave as the way to keep a long list cheap.
                  child: ListView.builder(
                    padding: const EdgeInsets.all(ClinicTheme.gap),
                    itemCount: records.length,
                    itemBuilder: (BuildContext context, int index) {
                      final Appointment record = records[index];
                      return Padding(
                        padding: const EdgeInsets.only(
                          bottom: ClinicTheme.gapSmall,
                        ),
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(ClinicTheme.gap),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: Text(
                                        record.patientName,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                    ),
                                    Text(
                                      '${record.totalFee.toStringAsFixed(3)} '
                                      '${Clinic.currency}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: ClinicTheme.tealDark,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'File ${record.fileNumber} · '
                                  '${record.phone}',
                                  style: const TextStyle(fontSize: 12.5),
                                ),
                                Text(
                                  '${record.department} · '
                                  '${_dateFormat.format(record.date)} · '
                                  '${Clinic.slotLabel(record.slots)} '
                                  '(${record.minutes} min)',
                                  style: const TextStyle(fontSize: 12.5),
                                ),
                                Text(
                                  '${record.serviceType.label}'
                                  '${record.insured ? ' · insured' : ''}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: Color(0xFF6B7C7A),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
