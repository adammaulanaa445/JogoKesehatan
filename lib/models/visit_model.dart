class VisitModel {
  final int id;
  final int doctorId;
  final String complaint;
  final String status;
  final String? queueNumber;
  final String? polyclinicName;
  final String? doctorName;

  VisitModel({
    required this.id,
    required this.doctorId,
    required this.complaint,
    required this.status,
    this.queueNumber,
    this.polyclinicName,
    this.doctorName,
  });

  factory VisitModel.fromJson(Map<String, dynamic> json) {
    return VisitModel(
      id: json['id'] ?? 0,
      doctorId: json['doctor_id'] ?? 0,
      complaint: json['complaint'] ?? '',
      status: json['queue']?['status'] ?? json['status'] ?? 'menunggu',
      queueNumber: json['queue']?['queue_number']?.toString(),
      polyclinicName: json['polyclinic']?['name'],
      doctorName: json['doctor']?['user']?['name'],
    );
  }
}