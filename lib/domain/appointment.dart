import 'fee_calculator.dart';

/// One booked appointment: the record the seven buttons in the brief insert,
/// update, delete and display.
///
/// The class carries no Firestore types. That keeps the screens and the tests
/// independent of where the data is stored, and it is why the same model works
/// against the in-memory repository used while developing.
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

  /// Empty until the database assigns one, which is how the UPDATE screen
  /// tells a new booking apart from an existing record.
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
  ///
  /// The email is kept for display, but ownership is bound to this instead.
  /// An address can be changed; an identifier cannot, which is why the
  /// security rule checks this field rather than the email.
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

  /// Shape written to Cloud Firestore. The document id is not repeated inside
  /// the document, because Firestore already holds it on the document itself.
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
  ///
  /// Unit 4 made the point that decoded data arrives as dynamic values that
  /// have to be checked, so every field is read defensively here: a record
  /// saved by an older version of the app must not crash the report screen.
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
