import 'fee_calculator.dart';

class Appointment {
  const Appointment({
    required this.id,
    required this.patientName,
    required this.fileNumber,
    required this.phone,
    required this.department,
    required this.date,
    required this.slots,
    required this.serviceType,
    required this.insured,
    required this.totalFee,
    this.createdBy = '',
    this.createdByUid = '',
    this.createdAt,
  });

  /// Empty until the database assigns one.
  final String id;
  final String patientName;
  final String fileNumber;
  final String phone;
  final String department;
  final DateTime date;
  final int slots;
  final ServiceType serviceType;
  final bool insured;
  final double totalFee;
  final String createdBy;

  /// The account identifier issued by Firebase Authentication.
  final String createdByUid;

  final DateTime? createdAt;

  int get minutes => slots * 15;

  Appointment copyWith({
    String? id,
    String? patientName,
    String? fileNumber,
    String? phone,
    String? department,
    DateTime? date,
    int? slots,
    ServiceType? serviceType,
    bool? insured,
    double? totalFee,
    String? createdBy,
    String? createdByUid,
    DateTime? createdAt,
  }) {
    return Appointment(
      id: id ?? this.id,
      patientName: patientName ?? this.patientName,
      fileNumber: fileNumber ?? this.fileNumber,
      phone: phone ?? this.phone,
      department: department ?? this.department,
      date: date ?? this.date,
      slots: slots ?? this.slots,
      serviceType: serviceType ?? this.serviceType,
      insured: insured ?? this.insured,
      totalFee: totalFee ?? this.totalFee,
      createdBy: createdBy ?? this.createdBy,
      createdByUid: createdByUid ?? this.createdByUid,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Shape written to Cloud Firestore.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'patientName': patientName,
      'fileNumber': fileNumber,
      'phone': phone,
      'department': department,
      'date': date.toIso8601String(),
      'slots': slots,
      'serviceType': serviceType.name,
      'insured': insured,
      'totalFee': totalFee,
      'createdBy': createdBy,
      'createdByUid': createdByUid,
      'createdAt': (createdAt ?? DateTime.now()).toIso8601String(),
    };
  }

  /// Reads a document back.
  static Appointment fromMap(String id, Map<String, dynamic> map) {
    return Appointment(
      id: id,
      patientName: (map['patientName'] ?? '') as String,
      fileNumber: (map['fileNumber'] ?? '') as String,
      phone: (map['phone'] ?? '') as String,
      department: (map['department'] ?? '') as String,
      date: DateTime.tryParse((map['date'] ?? '') as String) ?? DateTime.now(),
      slots: (map['slots'] as num?)?.toInt() ?? 1,
      serviceType: ServiceType.values.firstWhere(
        (ServiceType type) => type.name == map['serviceType'],
        orElse: () => ServiceType.general,
      ),
      insured: (map['insured'] ?? false) as bool,
      totalFee: (map['totalFee'] as num?)?.toDouble() ?? 0,
      createdBy: (map['createdBy'] ?? '') as String,
      createdByUid: (map['createdByUid'] ?? '') as String,
      createdAt: DateTime.tryParse((map['createdAt'] ?? '') as String),
    );
  }
}
