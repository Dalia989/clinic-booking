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
import '../../domain/fee_calculator.dart';
import '../../domain/validators.dart';
import '../report/report_view_screen.dart';

/// Transaction UI (brief, page 2), and the screen that carries four of the
/// seven buttons the brief lists: Calculate, INSERT, Reset and Close.
///
/// The order is deliberate. The fee is calculated and shown first, the
/// receptionist reads the amount to the patient, and only then is the record
/// written to the database. INSERT therefore refuses to save a booking whose
/// fee has not been calculated, and says why.
class TransactionScreen extends StatefulWidget {
  const TransactionScreen({
    required this.user,
    required this.repository,
    super.key,
  });

  final ClinicUser user;
  final AppointmentRepository repository;

  @override
  State<TransactionScreen> createState() => _TransactionScreenState();
}

class _TransactionScreenState extends State<TransactionScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final FeeCalculator _calculator = const FeeCalculator();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _fileController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _slotsController =
      TextEditingController(text: '1');

  String _department = Clinic.departments.first;
  ServiceType _serviceType = ServiceType.general;
  bool _insured = false;
  DateTime? _date;

  FeeBreakdown? _breakdown;
  bool _saving = false;
  String? _error;
  String? _success;

  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');

  @override
  void dispose() {
    _nameController.dispose();
    _fileController.dispose();
    _phoneController.dispose();
    _slotsController.dispose();
    super.dispose();
  }

  /// Any edit invalidates a fee that was already worked out, otherwise the
  /// screen could save an amount that no longer matches the fields.
  void _invalidateFee() {
    if (_breakdown != null || _success != null) {
      setState(() {
        _breakdown = null;
        _success = null;
      });
    }
  }

  // ---------------------------------------------------------------- Calculate
  void _calculate() {
    setState(() {
      _error = null;
      _success = null;
    });

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final String? dateProblem = Validators.appointmentDate(_date);
    if (dateProblem != null) {
      setState(() => _error = dateProblem);
      return;
    }

    try {
      final int slots = _calculator.parseSlots(_slotsController.text);
      final FeeBreakdown breakdown = _calculator.calculate(
        slots: slots,
        serviceType: _serviceType,
        insured: _insured,
      );
      setState(() => _breakdown = breakdown);
    } on FeeException catch (failure) {
      setState(() {
        _breakdown = null;
        _error = failure.message;
      });
    }
  }

  // ------------------------------------------------------------------- INSERT
  Future<void> _insert() async {
    setState(() {
      _error = null;
      _success = null;
    });

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final String? dateProblem = Validators.appointmentDate(_date);
    if (dateProblem != null) {
      setState(() => _error = dateProblem);
      return;
    }

    final FeeBreakdown? breakdown = _breakdown;
    if (breakdown == null) {
      setState(() => _error =
          'Calculate the fee before saving, so the amount on the record is '
          'the amount quoted to the patient.');
      return;
    }

    setState(() => _saving = true);
    try {
      final Appointment saved = await widget.repository.insert(
        Appointment(
          id: '',
          patientName: _nameController.text.trim(),
          fileNumber: _fileController.text.trim().toUpperCase(),
          phone: _phoneController.text.trim(),
          department: _department,
          date: _date!,
          slots: breakdown.slots,
          serviceType: breakdown.serviceType,
          insured: _insured,
          totalFee: breakdown.total,
          createdBy: widget.user.email,
          createdByUid: widget.user.uid,
          createdAt: DateTime.now(),
        ),
      );
      if (!mounted) {
        return;
      }
      setState(() => _success =
          'Appointment saved to ${widget.repository.backendLabel}. '
          'Record id ${saved.id}.');
    } catch (error) {
      setState(() => _error = 'The record could not be saved: $error');
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  // -------------------------------------------------------------------- Reset
  void _reset() {
    _formKey.currentState?.reset();
    _nameController.clear();
    _fileController.clear();
    _phoneController.clear();
    _slotsController.text = '1';
    setState(() {
      _department = Clinic.departments.first;
      _serviceType = ServiceType.general;
      _insured = false;
      _date = null;
      _breakdown = null;
      _error = null;
      _success = null;
    });
  }

  Future<void> _pickDate() async {
    final DateTime today = DateTime.now();
    final DateTime? chosen = await showDatePicker(
      context: context,
      initialDate: _date ?? today,
      firstDate: DateTime(today.year, today.month, today.day),
      lastDate: today.add(const Duration(days: 180)),
    );
    if (chosen != null) {
      setState(() {
        _date = chosen;
        _breakdown = null;
        _success = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const ClinicAppBar(screenTitle: 'New appointment'),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(ClinicTheme.gapLarge),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(ClinicTheme.gapLarge),
                  child: Form(
                    key: _formKey,
                    onChanged: _invalidateFee,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Text(
                          'Appointment details',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: ClinicTheme.gapLarge),
                        TextFormField(
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Patient name',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          validator: Validators.name,
                        ),
                        const SizedBox(height: ClinicTheme.gap),
                        TextFormField(
                          controller: _fileController,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(
                            labelText: 'Clinic file number',
                            hintText: 'AN1042',
                            prefixIcon: Icon(Icons.badge_outlined),
                          ),
                          validator: Validators.fileNumber,
                        ),
                        const SizedBox(height: ClinicTheme.gap),
                        TextFormField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Mobile number',
                            hintText: '9xxxxxxx',
                            prefixIcon: Icon(Icons.phone_outlined),
                          ),
                          validator: Validators.phone,
                        ),
                        const SizedBox(height: ClinicTheme.gap),
                        DropdownButtonFormField<String>(
                          initialValue: _department,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Department',
                            prefixIcon: Icon(Icons.medical_services_outlined),
                          ),
                          items: <DropdownMenuItem<String>>[
                            for (final String department in Clinic.departments)
                              DropdownMenuItem<String>(
                                value: department,
                                child: Text(department),
                              ),
                          ],
                          onChanged: (String? value) => setState(() {
                            _department = value ?? Clinic.departments.first;
                            _breakdown = null;
                          }),
                        ),
                        const SizedBox(height: ClinicTheme.gap),
                        InkWell(
                          onTap: _pickDate,
                          borderRadius: BorderRadius.circular(10),
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Appointment date',
                              prefixIcon: Icon(Icons.calendar_today_outlined),
                            ),
                            child: Text(
                              _date == null
                                  ? 'Choose a date'
                                  : _dateFormat.format(_date!),
                            ),
                          ),
                        ),
                        const SizedBox(height: ClinicTheme.gap),
                        TextFormField(
                          controller: _slotsController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Number of 15-minute slots',
                            helperText: 'Between 1 and 8',
                            prefixIcon: Icon(Icons.timelapse_outlined),
                          ),
                          validator: (String? value) => Validators.slots(
                            value,
                            maxSlots: Clinic.maxSlotsPerVisit,
                          ),
                        ),
                        const SizedBox(height: ClinicTheme.gap),
                        DropdownButtonFormField<ServiceType>(
                          initialValue: _serviceType,
                          // Without isExpanded the menu sizes itself to the
                          // widest label and pushes past the form width.
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'Consultation type',
                            helperText:
                                '${_serviceType.feePerSlot.toStringAsFixed(3)} '
                                '${Clinic.currency} per slot',
                            prefixIcon: const Icon(Icons.healing_outlined),
                          ),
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
                          onChanged: (ServiceType? value) => setState(() {
                            _serviceType = value ?? ServiceType.general;
                            _breakdown = null;
                          }),
                        ),
                        SwitchListTile(
                          value: _insured,
                          onChanged: (bool value) => setState(() {
                            _insured = value;
                            _breakdown = null;
                          }),
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Patient holds a clinic insurance card',
                            style: TextStyle(fontSize: 14),
                          ),
                          subtitle: Text(
                            'Applies a '
                            '${(Clinic.insuranceDiscountRate * 100).round()}% '
                            'discount',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),

                        if (_breakdown != null) ...<Widget>[
                          const SizedBox(height: ClinicTheme.gapSmall),
                          _FeeSummary(breakdown: _breakdown!),
                        ],
                        if (_error != null) ...<Widget>[
                          const SizedBox(height: ClinicTheme.gap),
                          FailureBanner(message: _error!),
                        ],
                        if (_success != null) ...<Widget>[
                          const SizedBox(height: ClinicTheme.gap),
                          SuccessBanner(message: _success!),
                        ],

                        const SizedBox(height: ClinicTheme.gapLarge),
                        const Divider(),
                        const SizedBox(height: ClinicTheme.gapSmall),

                        // The four buttons this screen owns. Each one is a
                        // separate callback, which is what the brief means by
                        // adding trigger events for the different buttons.
                        Wrap(
                          spacing: ClinicTheme.gapSmall,
                          runSpacing: ClinicTheme.gapSmall,
                          children: <Widget>[
                            ElevatedButton.icon(
                              onPressed: _saving ? null : _calculate,
                              icon: const Icon(Icons.calculate_outlined),
                              label: const Text('Calculate'),
                            ),
                            ElevatedButton.icon(
                              onPressed: _saving ? null : _insert,
                              icon: _saving
                                  ? const SizedBox(
                                      height: 16,
                                      width: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.save_outlined),
                              label: const Text('INSERT'),
                            ),
                            OutlinedButton.icon(
                              onPressed: _saving ? null : _reset,
                              icon: const Icon(Icons.restart_alt),
                              label: const Text('Reset'),
                            ),
                            OutlinedButton.icon(
                              onPressed: _saving
                                  ? null
                                  : () => Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (BuildContext context) =>
                                              ReportViewScreen(
                                            repository: widget.repository,
                                          ),
                                        ),
                                      ),
                              icon: const Icon(Icons.table_rows_outlined),
                              label: const Text('REPORT VIEW'),
                            ),
                            OutlinedButton.icon(
                              onPressed: _saving
                                  ? null
                                  : () => CloseAppAction.run(
                                        context,
                                        onWeb: () =>
                                            Navigator.of(context).pop(),
                                      ),
                              icon: const Icon(Icons.power_settings_new),
                              label: const Text('Close'),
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
}

/// Shows the working, not only the total, so the receptionist can explain the
/// amount at the desk.
class _FeeSummary extends StatelessWidget {
  const _FeeSummary({required this.breakdown});

  final FeeBreakdown breakdown;

  @override
  Widget build(BuildContext context) {
    String money(double value) =>
        '${value.toStringAsFixed(3)} ${Clinic.currency}';

    return Container(
      padding: const EdgeInsets.all(ClinicTheme.gap),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8EA),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFEBD9B4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Fee calculation',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: ClinicTheme.gapSmall),
          _row(
            'Duration',
            '${Clinic.slotLabel(breakdown.slots)} '
            '(${Clinic.minuteLabel(breakdown.minutes)})',
          ),
          _row('Rate',
              '${money(breakdown.serviceType.feePerSlot)} per slot'),
          _row('Subtotal', money(breakdown.subtotal)),
          if (breakdown.hasDiscount)
            _row('Insurance discount', '- ${money(breakdown.discount)}'),
          const Divider(height: 18),
          _row('Total payable', money(breakdown.total), bold: true),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(label, style: const TextStyle(fontSize: 13)),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}
