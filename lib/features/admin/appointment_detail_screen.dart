import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/app_header.dart';
import '../../core/clinic.dart';
import '../../core/failure_banner.dart';
import '../../core/theme.dart';
import '../../data/appointment_repository.dart';
import '../../domain/appointment.dart';
import '../../domain/fee_calculator.dart';
import '../../domain/validators.dart';

/// The UPDATE screen, built to the letter of the brief:
///
///   "Upon opening the UI, all fields should not be enabled to make any
///    changes and when updating a record, a UI or an input box can be used to
///    make the changes."
///
/// So the record opens read only. Every field is a real form field, disabled,
/// which is why it reads as a locked record rather than as plain text. The
/// UPDATE button opens a separate input dialog; nothing is written until that
/// dialog is saved, and the fee is recalculated from the edited values rather
/// than carried over.
class AppointmentDetailScreen extends StatefulWidget {
  const AppointmentDetailScreen({
    required this.appointment,
    required this.repository,
    super.key,
  });

  final Appointment appointment;
  final AppointmentRepository repository;

  @override
  State<AppointmentDetailScreen> createState() =>
      _AppointmentDetailScreenState();
}

class _AppointmentDetailScreenState extends State<AppointmentDetailScreen> {
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');

  late Appointment _record;
  bool _changed = false;
  bool _saving = false;
  String? _error;
  String? _message;

  @override
  void initState() {
    super.initState();
    _record = widget.appointment;
  }

  Future<void> _openEditDialog() async {
    final Appointment? edited = await showDialog<Appointment>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) =>
          _EditAppointmentDialog(record: _record),
    );

    if (edited == null) {
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
      _message = null;
    });

    try {
      await widget.repository.update(edited);
      if (!mounted) {
        return;
      }
      setState(() {
        _record = edited;
        _changed = true;
        _message = 'The record was updated in '
            '${widget.repository.backendLabel}.';
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _error = 'The record could not be updated: $error');
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Returning whether anything changed lets the admin list reload only when
    // there is a reason to.
    return PopScope<Object?>(
      canPop: true,
      onPopInvokedWithResult: (bool didPop, Object? result) {},
      child: Scaffold(
        appBar: const ClinicAppBar(screenTitle: 'Appointment record'),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(ClinicTheme.gapLarge),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(ClinicTheme.gapLarge),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                'Stored record',
                                style:
                                    Theme.of(context).textTheme.headlineSmall,
                              ),
                            ),
                            const Icon(
                              Icons.lock_outline,
                              size: 18,
                              color: Color(0xFF6B7C7A),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'The fields are locked. Use the UPDATE button to '
                          'open the edit box and change the booking.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF6B7C7A),
                          ),
                        ),
                        const SizedBox(height: ClinicTheme.gapLarge),

                        // Every field below is disabled on purpose.
                        _lockedField('Record id', _record.id),
                        _lockedField('Patient name', _record.patientName),
                        _lockedField('Clinic file number', _record.fileNumber),
                        _lockedField('Mobile number', _record.phone),
                        _lockedField('Department', _record.department),
                        _lockedField(
                          'Appointment date',
                          _dateFormat.format(_record.date),
                        ),
                        _lockedField(
                          'Duration',
                          '${Clinic.slotLabel(_record.slots)} '
                          '(${Clinic.minuteLabel(_record.minutes)})',
                        ),
                        _lockedField(
                          'Consultation type',
                          _record.serviceType.label,
                        ),
                        _lockedField(
                          'Insurance card',
                          _record.insured ? 'Yes' : 'No',
                        ),
                        _lockedField(
                          'Total fee',
                          '${_record.totalFee.toStringAsFixed(3)} '
                              '${Clinic.currency}',
                        ),

                        if (_error != null) ...<Widget>[
                          const SizedBox(height: ClinicTheme.gapSmall),
                          FailureBanner(message: _error!),
                        ],
                        if (_message != null) ...<Widget>[
                          const SizedBox(height: ClinicTheme.gapSmall),
                          SuccessBanner(message: _message!),
                        ],

                        const SizedBox(height: ClinicTheme.gapLarge),
                        Wrap(
                          spacing: ClinicTheme.gapSmall,
                          runSpacing: ClinicTheme.gapSmall,
                          children: <Widget>[
                            ElevatedButton.icon(
                              onPressed: _saving ? null : _openEditDialog,
                              icon: _saving
                                  ? const SizedBox(
                                      height: 16,
                                      width: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.edit_outlined),
                              label: const Text('UPDATE'),
                            ),
                            OutlinedButton.icon(
                              onPressed: _saving
                                  ? null
                                  : () =>
                                      Navigator.of(context).pop(_changed),
                              icon: const Icon(Icons.arrow_back),
                              label: const Text('Back to records'),
                            ),
                          ],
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

  Widget _lockedField(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: ClinicTheme.gap),
      child: TextFormField(
        // The controller is rebuilt from the record each time, so a successful
        // update is reflected here immediately.
        controller: TextEditingController(text: value),
        enabled: false,
        decoration: InputDecoration(labelText: label),
      ),
    );
  }
}

/// The input box the brief allows for making the change.
///
/// It is a dialog rather than a second full screen so the locked record stays
/// visible behind it, which makes the before and after obvious during a
/// demonstration.
class _EditAppointmentDialog extends StatefulWidget {
  const _EditAppointmentDialog({required this.record});

  final Appointment record;

  @override
  State<_EditAppointmentDialog> createState() =>
      _EditAppointmentDialogState();
}

class _EditAppointmentDialogState extends State<_EditAppointmentDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final FeeCalculator _calculator = const FeeCalculator();

  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _slotsController;
  late String _department;
  late ServiceType _serviceType;
  late bool _insured;
  late DateTime _date;

  String? _error;

  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.record.patientName);
    _phoneController = TextEditingController(text: widget.record.phone);
    _slotsController =
        TextEditingController(text: widget.record.slots.toString());
    _department = Clinic.departments.contains(widget.record.department)
        ? widget.record.department
        : Clinic.departments.first;
    _serviceType = widget.record.serviceType;
    _insured = widget.record.insured;
    _date = widget.record.date;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _slotsController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final DateTime today = DateTime.now();
    final DateTime first = DateTime(today.year, today.month, today.day);
    final DateTime? chosen = await showDatePicker(
      context: context,
      initialDate: _date.isBefore(first) ? first : _date,
      firstDate: first,
      lastDate: today.add(const Duration(days: 180)),
    );
    if (chosen != null) {
      setState(() => _date = chosen);
    }
  }

  void _save() {
    setState(() => _error = null);

    if (!_formKey.currentState!.validate()) {
      return;
    }

    try {
      final int slots = _calculator.parseSlots(_slotsController.text);
      final FeeBreakdown breakdown = _calculator.calculate(
        slots: slots,
        serviceType: _serviceType,
        insured: _insured,
      );

      // The fee is recalculated here. Saving an edited duration while keeping
      // the old total would leave the record disagreeing with itself.
      Navigator.of(context).pop(
        widget.record.copyWith(
          patientName: _nameController.text.trim(),
          phone: _phoneController.text.trim(),
          department: _department,
          date: _date,
          slots: breakdown.slots,
          serviceType: breakdown.serviceType,
          insured: _insured,
          totalFee: breakdown.total,
        ),
      );
    } on FeeException catch (failure) {
      setState(() => _error = failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit appointment'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Patient name'),
                  validator: Validators.name,
                ),
                const SizedBox(height: ClinicTheme.gap),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Mobile number'),
                  validator: Validators.phone,
                ),
                const SizedBox(height: ClinicTheme.gap),
                DropdownButtonFormField<String>(
                  initialValue: _department,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Department'),
                  items: <DropdownMenuItem<String>>[
                    for (final String department in Clinic.departments)
                      DropdownMenuItem<String>(
                        value: department,
                        child: Text(department),
                      ),
                  ],
                  onChanged: (String? value) => setState(
                    () => _department = value ?? Clinic.departments.first,
                  ),
                ),
                const SizedBox(height: ClinicTheme.gap),
                InkWell(
                  onTap: _pickDate,
                  child: InputDecorator(
                    decoration:
                        const InputDecoration(labelText: 'Appointment date'),
                    child: Text(_dateFormat.format(_date)),
                  ),
                ),
                const SizedBox(height: ClinicTheme.gap),
                TextFormField(
                  controller: _slotsController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Number of 15 minute slots',
                  ),
                  validator: (String? value) => Validators.slots(
                    value,
                    maxSlots: Clinic.maxSlotsPerVisit,
                  ),
                ),
                const SizedBox(height: ClinicTheme.gap),
                DropdownButtonFormField<ServiceType>(
                  initialValue: _serviceType,
                  isExpanded: true,
                  decoration:
                      const InputDecoration(labelText: 'Consultation type'),
                  items: <DropdownMenuItem<ServiceType>>[
                    for (final ServiceType type in ServiceType.values)
                      DropdownMenuItem<ServiceType>(
                        value: type,
                        child: Text(
                          type.label,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (ServiceType? value) => setState(
                    () => _serviceType = value ?? ServiceType.general,
                  ),
                ),
                SwitchListTile(
                  value: _insured,
                  onChanged: (bool value) => setState(() => _insured = value),
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Insurance card',
                    style: TextStyle(fontSize: 14),
                  ),
                ),
                if (_error != null) ...<Widget>[
                  const SizedBox(height: ClinicTheme.gapSmall),
                  FailureBanner(message: _error!),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _save,
          child: const Text('Save changes'),
        ),
      ],
    );
  }
}
