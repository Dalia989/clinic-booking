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
import '../auth/login_screen.dart';
import '../report/report_view_screen.dart';

/// Transaction screen: Calculate, INSERT, Reset, REPORT VIEW and Close.
class TransactionScreen extends StatefulWidget {
  const TransactionScreen({
    required this.user,
    required this.repository,
    required this.authService,
    super.key,
  });

  final ClinicUser user;
  final AppointmentRepository repository;
  final AuthService authService;

  @override
  State<TransactionScreen> createState() => _TransactionScreenState();
}

class _TransactionScreenState extends State<TransactionScreen> {
  /// Close on the web signs the account out and returns to the login screen,
  /// which is what the dialog promises. The browser tab cannot be closed by
  /// the application itself.
  Future<void> _closeOnWeb() async {
    await widget.authService.signOut();
    if (!mounted) {
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => LoginScreen(
          authService: widget.authService,
          appointmentRepository: widget.repository,
        ),
      ),
      (Route<dynamic> route) => false,
    );
  }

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

  final DateFormat _dateFormat = DateFormat(Clinic.datePattern);

  @override
  void dispose() {
    _nameController.dispose();
    _fileController.dispose();
    _phoneController.dispose();
    _slotsController.dispose();
    super.dispose();
  }

  /// Any edit discards a fee that was already calculated.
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
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'Consultation type',
                            helperText:
                                '${Clinic.money(_serviceType.feePerSlot)} '
                                'per slot',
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

                        // The buttons this screen owns.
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
                                        onWeb: _closeOnWeb,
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

/// Shows the working, not only the total.
class _FeeSummary extends StatelessWidget {
  const _FeeSummary({required this.breakdown});

  final FeeBreakdown breakdown;

  @override
  Widget build(BuildContext context) {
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
              '${Clinic.money(breakdown.serviceType.feePerSlot)} per slot'),
          _row('Subtotal', Clinic.money(breakdown.subtotal)),
          if (breakdown.hasDiscount)
            _row('Insurance discount', '- ${Clinic.money(breakdown.discount)}'),
          const Divider(height: 18),
          _row('Total payable', Clinic.money(breakdown.total), bold: true),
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
