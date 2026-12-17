enum ActivePortal {
  portalChooser,
  studentPortal,
  adminPortalChooser,
  hodPortal,
  professorPortal,
}

class Professor {
  Professor({
    required this.id,
    required this.name,
    required this.email,
    required this.department,
    required this.assignedSection,
    required this.assignedSubject,
    this.isLoggedIn = false,
    this.lastLoginTime,
    this.isSessionActive = false,
  });

  final String id;
  String name;
  String email;
  String department;
  String assignedSection;
  String assignedSubject;
  bool isLoggedIn;
  String? lastLoginTime;
  bool isSessionActive;

  factory Professor.fromJson(Map<String, dynamic> json) {
    return Professor(
      id: json['id'] as String? ?? 'prof_${DateTime.now().millisecondsSinceEpoch}',
      name: json['name'] as String? ?? 'Professor',
      email: json['email'] as String? ?? '',
      department: json['department'] as String? ?? 'Computer Science & Engineering',
      assignedSection: json['assignedSection'] as String? ?? 'CSE A',
      assignedSubject: json['assignedSubject'] as String? ?? 'Computer Networks (CS302)',
      isLoggedIn: json['isLoggedIn'] as bool? ?? false,
      lastLoginTime: json['lastLoginTime'] as String?,
      isSessionActive: json['isSessionActive'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'department': department,
      'assignedSection': assignedSection,
      'assignedSubject': assignedSubject,
      'isLoggedIn': isLoggedIn,
      'lastLoginTime': lastLoginTime,
      'isSessionActive': isSessionActive,
    };
  }

  Professor copyWith({
    String? name,
    String? email,
    String? department,
    String? assignedSection,
    String? assignedSubject,
    bool? isLoggedIn,
    String? lastLoginTime,
    bool? isSessionActive,
  }) {
    return Professor(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      department: department ?? this.department,
      assignedSection: assignedSection ?? this.assignedSection,
      assignedSubject: assignedSubject ?? this.assignedSubject,
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
      lastLoginTime: lastLoginTime ?? this.lastLoginTime,
      isSessionActive: isSessionActive ?? this.isSessionActive,
    );
  }
}

class ProfessorLoginRecord {
  ProfessorLoginRecord({
    required this.id,
    required this.professorId,
    required this.professorName,
    required this.section,
    required this.subject,
    required this.loginTime,
    required this.timestamp,
    this.status = 'Active Session',
  });

  final String id;
  final String professorId;
  final String professorName;
  final String section;
  final String subject;
  final String loginTime;
  final String timestamp;
  String status;

  factory ProfessorLoginRecord.fromJson(Map<String, dynamic> json) {
    return ProfessorLoginRecord(
      id: json['id'] as String? ?? DateTime.now().millisecondsSinceEpoch.toString(),
      professorId: json['professorId'] as String? ?? '',
      professorName: json['professorName'] as String? ?? '',
      section: json['section'] as String? ?? '',
      subject: json['subject'] as String? ?? '',
      loginTime: json['loginTime'] as String? ?? '',
      timestamp: json['timestamp'] as String? ?? DateTime.now().toIso8601String(),
      status: json['status'] as String? ?? 'Active Session',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'professorId': professorId,
      'professorName': professorName,
      'section': section,
      'subject': subject,
      'loginTime': loginTime,
      'timestamp': timestamp,
      'status': status,
    };
  }
}

class TimetableSlot {
  TimetableSlot({
    required this.id,
    required this.day,
    required this.time,
    required this.section,
    required this.subject,
    required this.professorName,
    required this.room,
  });

  final String id;
  String day;
  String time;
  String section;
  String subject;
  String professorName;
  String room;

  factory TimetableSlot.fromJson(Map<String, dynamic> json) {
    return TimetableSlot(
      id: json['id'] as String? ?? DateTime.now().millisecondsSinceEpoch.toString(),
      day: json['day'] as String? ?? 'Monday',
      time: json['time'] as String? ?? '09:00 AM - 10:00 AM',
      section: json['section'] as String? ?? 'CSE A',
      subject: json['subject'] as String? ?? 'Subject',
      professorName: json['professorName'] as String? ?? 'Professor',
      room: json['room'] as String? ?? 'Classroom',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'day': day,
      'time': time,
      'section': section,
      'subject': subject,
      'professorName': professorName,
      'room': room,
    };
  }
}

class EnrolledStudentSummary {
  EnrolledStudentSummary({
    required this.name,
    required this.usn,
    required this.section,
    required this.email,
    this.enrolledFaceImage,
    this.attendanceRate = '100.0%',
    this.hasMarkedToday = false,
    this.markedTimestamp,
    this.allocatedProfessor,
  });

  String name;
  String usn;
  String section;
  String email;
  String? enrolledFaceImage;
  String attendanceRate;
  bool hasMarkedToday;
  String? markedTimestamp;
  String? allocatedProfessor;

  factory EnrolledStudentSummary.fromJson(Map<String, dynamic> json) {
    return EnrolledStudentSummary(
      name: json['name'] as String? ?? 'Unknown Student',
      usn: json['usn'] as String? ?? '4MC22CS000',
      section: json['section'] as String? ?? 'CSE A',
      email: json['email'] as String? ?? '',
      enrolledFaceImage: json['enrolledFaceImage'] as String?,
      attendanceRate: json['attendanceRate'] as String? ?? '100.0%',
      hasMarkedToday: json['hasMarkedToday'] as bool? ?? false,
      markedTimestamp: json['markedTimestamp'] as String?,
      allocatedProfessor: json['allocatedProfessor'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'usn': usn,
      'section': section,
      'email': email,
      'enrolledFaceImage': enrolledFaceImage,
      'attendanceRate': attendanceRate,
      'hasMarkedToday': hasMarkedToday,
      'markedTimestamp': markedTimestamp,
      'allocatedProfessor': allocatedProfessor,
    };
  }
}

class DuplicateApprovalItem {
  DuplicateApprovalItem({
    required this.id,
    required this.candidateUsn,
    required this.candidateName,
    required this.candidateSection,
    required this.conflictType,
    required this.similarityScore,
    required this.matchedStudentUsn,
    required this.matchedStudentName,
    this.candidateImage,
    this.status = 'PENDING',
    this.adminNotes,
    required this.submittedAt,
  });

  final String id;
  final String candidateUsn;
  final String candidateName;
  final String candidateSection;
  final String conflictType;
  final String similarityScore;
  final String matchedStudentUsn;
  final String matchedStudentName;
  final String? candidateImage;
  String status;
  String? adminNotes;
  final String submittedAt;

  factory DuplicateApprovalItem.fromJson(Map<String, dynamic> json) {
    return DuplicateApprovalItem(
      id: json['id'] as String? ?? '',
      candidateUsn: json['candidateUsn'] as String? ?? '',
      candidateName: json['candidateName'] as String? ?? '',
      candidateSection: json['candidateSection'] as String? ?? 'CSE A',
      conflictType: json['conflictType'] as String? ?? 'DUPLICATE_FACE',
      similarityScore: json['similarityScore'] as String? ?? '98.0%',
      matchedStudentUsn: json['matchedStudentUsn'] as String? ?? '',
      matchedStudentName: json['matchedStudentName'] as String? ?? '',
      candidateImage: json['candidateImage'] as String?,
      status: json['status'] as String? ?? 'PENDING',
      adminNotes: json['adminNotes'] as String?,
      submittedAt: json['submittedAt'] as String? ?? DateTime.now().toIso8601String(),
    );
  }
}

class SecurityAuditLogEntry {
  SecurityAuditLogEntry({
    required this.id,
    required this.timestamp,
    required this.eventType,
    required this.usn,
    this.name = '',
    required this.status,
    this.confidence,
    this.spoofRisk = 'LOW',
    this.ipAddress = '127.0.0.1',
    this.details = '',
  });

  final String id;
  final String timestamp;
  final String eventType;
  final String usn;
  final String name;
  final String status;
  final String? confidence;
  final String spoofRisk;
  final String ipAddress;
  final String details;

  factory SecurityAuditLogEntry.fromJson(Map<String, dynamic> json) {
    return SecurityAuditLogEntry(
      id: json['id'] as String? ?? '',
      timestamp: json['timestamp'] as String? ?? '',
      eventType: json['eventType'] as String? ?? 'LOG',
      usn: json['usn'] as String? ?? 'N/A',
      name: json['name'] as String? ?? '',
      status: json['status'] as String? ?? 'INFO',
      confidence: json['confidence'] as String?,
      spoofRisk: json['spoofRisk'] as String? ?? 'LOW',
      ipAddress: json['ipAddress'] as String? ?? '127.0.0.1',
      details: json['details'] as String? ?? '',
    );
  }
}
