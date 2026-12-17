import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'portal_models.dart';

String resolveApiBaseUrl() {
  if (kIsWeb) return '';
  const configured = String.fromEnvironment('API_BASE_URL');
  if (configured.isNotEmpty) return configured;
  if (defaultTargetPlatform == TargetPlatform.android) {
    return 'http://172.20.10.2:4173';
  }
  return 'http://127.0.0.1:4173';
}

class PortalService extends ChangeNotifier {
  static final PortalService instance = PortalService._();
  PortalService._() {
    _initializeDefaults();
    loadData();
  }

  ActivePortal _activePortal = ActivePortal.portalChooser;
  ActivePortal get activePortal => _activePortal;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  List<Professor> _professors = [];
  List<Professor> get professors => List.unmodifiable(_professors);

  Professor? _currentProfessor;
  Professor? get currentProfessor => _currentProfessor;

  List<ProfessorLoginRecord> _loginLogs = [];
  List<ProfessorLoginRecord> get loginLogs => List.unmodifiable(_loginLogs);

  List<TimetableSlot> _timetableSlots = [];
  List<TimetableSlot> get timetableSlots => List.unmodifiable(_timetableSlots);

  List<EnrolledStudentSummary> _students = [];
  List<EnrolledStudentSummary> get students => List.unmodifiable(_students);

  List<Map<String, dynamic>> _attendanceRecords = [];
  List<Map<String, dynamic>> get attendanceRecords => List.unmodifiable(_attendanceRecords);

  List<DuplicateApprovalItem> _duplicateApprovals = [];
  List<DuplicateApprovalItem> get duplicateApprovals => List.unmodifiable(_duplicateApprovals);

  List<SecurityAuditLogEntry> _auditLogs = [];
  List<SecurityAuditLogEntry> get auditLogs => List.unmodifiable(_auditLogs);

  String get _apiBase => resolveApiBaseUrl();

  void setPortal(ActivePortal portal) {
    if (_activePortal != portal) {
      _activePortal = portal;
      notifyListeners();
    }
  }

  void _initializeDefaults() {
    _professors = [
      Professor(
        id: 'prof_1',
        name: 'Dr. Ramesh Sharma',
        email: 'ramesh.sharma@mcehassan.ac.in',
        department: 'Computer Science & Engineering',
        assignedSection: 'CSE A',
        assignedSubject: 'Computer Networks (CS302)',
        isLoggedIn: true,
        isSessionActive: true,
      ),
      Professor(
        id: 'prof_2',
        name: 'Prof. Sunita Patil',
        email: 'sunita.patil@mcehassan.ac.in',
        department: 'Computer Science & Engineering',
        assignedSection: 'CSE B',
        assignedSubject: 'Operating Systems (CS303)',
      ),
      Professor(
        id: 'prof_3',
        name: 'Dr. Anand Kumar',
        email: 'anand.kumar@mcehassan.ac.in',
        department: 'Computer Science & Engineering',
        assignedSection: 'CSE C',
        assignedSubject: 'Data Structures & Algorithms (CS301)',
      ),
      Professor(
        id: 'prof_4',
        name: 'Prof. Priya Nair',
        email: 'priya.nair@mcehassan.ac.in',
        department: 'Computer Science & Engineering',
        assignedSection: 'ISE A',
        assignedSubject: 'Artificial Intelligence (CS305)',
      ),
    ];

    _students = [
      EnrolledStudentSummary(
        name: 'ROBERRT',
        usn: '4MC22CS070',
        section: 'CSE A',
        email: '4mc22cs070@mcehassan.ac.in',
        attendanceRate: '100.0%',
      ),
      EnrolledStudentSummary(
        name: 'Asha Rao',
        usn: '4MC22CS014',
        section: 'CSE A',
        email: '4mc22cs014@mcehassan.ac.in',
        attendanceRate: '96.5%',
      ),
      EnrolledStudentSummary(
        name: 'Vikram Gowda',
        usn: '4MC22CS102',
        section: 'CSE A',
        email: '4mc22cs102@mcehassan.ac.in',
        attendanceRate: '92.0%',
      ),
      EnrolledStudentSummary(
        name: 'Sneha Kulkarni',
        usn: '4MC22CS088',
        section: 'CSE A',
        email: '4mc22cs088@mcehassan.ac.in',
        attendanceRate: '95.0%',
      ),
      EnrolledStudentSummary(
        name: 'Kiran Kumar',
        usn: '4MC22CS045',
        section: 'CSE B',
        email: '4mc22cs045@mcehassan.ac.in',
        attendanceRate: '88.0%',
      ),
      EnrolledStudentSummary(
        name: 'Megha Shetty',
        usn: '4MC22CS059',
        section: 'CSE B',
        email: '4mc22cs059@mcehassan.ac.in',
        attendanceRate: '91.5%',
      ),
      EnrolledStudentSummary(
        name: 'Darshan R',
        usn: '4MC22CS028',
        section: 'CSE C',
        email: '4mc22cs028@mcehassan.ac.in',
        attendanceRate: '89.0%',
      ),
      EnrolledStudentSummary(
        name: 'Pooja Hegde',
        usn: '4MC22IS035',
        section: 'ISE A',
        email: '4mc22is035@mcehassan.ac.in',
        attendanceRate: '94.0%',
      ),
    ];

    _timetableSlots = [
      TimetableSlot(
        id: 'tt_1',
        day: 'Monday',
        time: '09:00 AM - 10:00 AM',
        section: 'CSE A',
        subject: 'Computer Networks (CS302)',
        professorName: 'Dr. Ramesh Sharma',
        room: 'Room CS-201',
      ),
      TimetableSlot(
        id: 'tt_2',
        day: 'Monday',
        time: '10:00 AM - 11:00 AM',
        section: 'CSE A',
        subject: 'Data Structures & Algorithms (CS301)',
        professorName: 'Dr. Anand Kumar',
        room: 'Room CS-201',
      ),
      TimetableSlot(
        id: 'tt_3',
        day: 'Monday',
        time: '11:15 AM - 12:15 PM',
        section: 'CSE B',
        subject: 'Operating Systems (CS303)',
        professorName: 'Prof. Sunita Patil',
        room: 'Room CS-202',
      ),
      TimetableSlot(
        id: 'tt_4',
        day: 'Monday',
        time: '02:00 PM - 04:00 PM',
        section: 'CSE A',
        subject: 'Networks Laboratory (CS302L)',
        professorName: 'Dr. Ramesh Sharma',
        room: 'Network Lab 2',
      ),
      TimetableSlot(
        id: 'tt_5',
        day: 'Tuesday',
        time: '09:00 AM - 10:00 AM',
        section: 'CSE B',
        subject: 'Operating Systems (CS303)',
        professorName: 'Prof. Sunita Patil',
        room: 'Room CS-202',
      ),
      TimetableSlot(
        id: 'tt_6',
        day: 'Tuesday',
        time: '10:00 AM - 11:00 AM',
        section: 'CSE A',
        subject: 'Computer Networks (CS302)',
        professorName: 'Dr. Ramesh Sharma',
        room: 'Room CS-201',
      ),
      TimetableSlot(
        id: 'tt_7',
        day: 'Tuesday',
        time: '11:15 AM - 12:15 PM',
        section: 'ISE A',
        subject: 'Artificial Intelligence (CS305)',
        professorName: 'Prof. Priya Nair',
        room: 'Room IS-104',
      ),
      TimetableSlot(
        id: 'tt_8',
        day: 'Wednesday',
        time: '09:00 AM - 10:00 AM',
        section: 'CSE A',
        subject: 'Computer Networks (CS302)',
        professorName: 'Dr. Ramesh Sharma',
        room: 'Room CS-201',
      ),
      TimetableSlot(
        id: 'tt_9',
        day: 'Wednesday',
        time: '10:00 AM - 11:00 AM',
        section: 'CSE C',
        subject: 'Data Structures & Algorithms (CS301)',
        professorName: 'Dr. Anand Kumar',
        room: 'Room CS-203',
      ),
      TimetableSlot(
        id: 'tt_10',
        day: 'Thursday',
        time: '09:00 AM - 10:00 AM',
        section: 'CSE B',
        subject: 'Operating Systems (CS303)',
        professorName: 'Prof. Sunita Patil',
        room: 'Room CS-202',
      ),
      TimetableSlot(
        id: 'tt_11',
        day: 'Thursday',
        time: '11:15 AM - 12:15 PM',
        section: 'CSE A',
        subject: 'Computer Networks (CS302)',
        professorName: 'Dr. Ramesh Sharma',
        room: 'Room CS-201',
      ),
      TimetableSlot(
        id: 'tt_12',
        day: 'Friday',
        time: '09:00 AM - 10:00 AM',
        section: 'CSE A',
        subject: 'Database Management Systems (CS304)',
        professorName: 'Prof. Priya Nair',
        room: 'Room CS-201',
      ),
      TimetableSlot(
        id: 'tt_13',
        day: 'Friday',
        time: '10:00 AM - 11:00 AM',
        section: 'CSE A',
        subject: 'Computer Networks (CS302)',
        professorName: 'Dr. Ramesh Sharma',
        room: 'Room CS-201',
      ),
    ];
  }

  Future<void> loadData() async {
    _isLoading = true;
    notifyListeners();

    try {
      // 1. Fetch Professors
      final profResp = await http.get(Uri.parse('$_apiBase/api/professors')).timeout(const Duration(seconds: 3));
      if (profResp.statusCode == 200) {
        final List<dynamic> list = jsonDecode(profResp.body);
        if (list.isNotEmpty) {
          _professors = list.map((item) => Professor.fromJson(item as Map<String, dynamic>)).toList();
        }
      }
    } catch (_) {}

    try {
      // 2. Fetch Professor Logins
      final loginResp = await http.get(Uri.parse('$_apiBase/api/professors/logins')).timeout(const Duration(seconds: 3));
      if (loginResp.statusCode == 200) {
        final List<dynamic> list = jsonDecode(loginResp.body);
        _loginLogs = list.map((item) => ProfessorLoginRecord.fromJson(item as Map<String, dynamic>)).toList();
      }
    } catch (_) {}

    try {
      // 3. Fetch Timetable
      final ttResp = await http.get(Uri.parse('$_apiBase/api/timetable')).timeout(const Duration(seconds: 3));
      if (ttResp.statusCode == 200) {
        final List<dynamic> list = jsonDecode(ttResp.body);
        if (list.isNotEmpty) {
          _timetableSlots = list.map((item) => TimetableSlot.fromJson(item as Map<String, dynamic>)).toList();
        }
      }
    } catch (_) {}

    try {
      // 4. Fetch Enrolled Students
      final stuResp = await http.get(Uri.parse('$_apiBase/api/students')).timeout(const Duration(seconds: 3));
      if (stuResp.statusCode == 200) {
        final List<dynamic> list = jsonDecode(stuResp.body);
        if (list.isNotEmpty) {
          final fetched = list.map((item) => EnrolledStudentSummary.fromJson(item as Map<String, dynamic>)).toList();
          // Merge with any demo students if needed
          final usnSet = fetched.map((s) => s.usn.toUpperCase()).toSet();
          for (final demo in _students) {
            if (!usnSet.contains(demo.usn.toUpperCase())) {
              fetched.add(demo);
            }
          }
          _students = fetched;
        }
      }
    } catch (_) {}

    try {
      // 5. Fetch Attendance Records
      final attResp = await http.get(Uri.parse('$_apiBase/api/attendance')).timeout(const Duration(seconds: 3));
      if (attResp.statusCode == 200) {
        final List<dynamic> list = jsonDecode(attResp.body);
        _attendanceRecords = list.map((item) => item as Map<String, dynamic>).toList();
        _syncMarkedAttendanceState();
      }
    } catch (_) {}

    try {
      // 6. Fetch Duplicate Approvals Queue
      final dupResp = await http.get(Uri.parse('$_apiBase/api/admin/duplicate-approvals')).timeout(const Duration(seconds: 3));
      if (dupResp.statusCode == 200) {
        final List<dynamic> list = jsonDecode(dupResp.body);
        _duplicateApprovals = list.map((item) => DuplicateApprovalItem.fromJson(item as Map<String, dynamic>)).toList();
      }
    } catch (_) {}

    try {
      // 7. Fetch Security Audit Logs
      final logResp = await http.get(Uri.parse('$_apiBase/api/audit-logs')).timeout(const Duration(seconds: 3));
      if (logResp.statusCode == 200) {
        final List<dynamic> list = jsonDecode(logResp.body);
        _auditLogs = list.map((item) => SecurityAuditLogEntry.fromJson(item as Map<String, dynamic>)).toList();
      }
    } catch (_) {}

    _isLoading = false;
    notifyListeners();
  }

  void _syncMarkedAttendanceState() {
    final markedUsns = <String, String>{};
    for (final rec in _attendanceRecords) {
      final usn = (rec['usn'] ?? '').toString().toUpperCase();
      if (usn.isNotEmpty && !markedUsns.containsKey(usn)) {
        final ts = rec['timestamp'] ?? '';
        markedUsns[usn] = ts.toString();
      }
    }

    for (final s in _students) {
      if (markedUsns.containsKey(s.usn.toUpperCase())) {
        s.hasMarkedToday = true;
        s.markedTimestamp = markedUsns[s.usn.toUpperCase()];
      }
      if (s.enrolledFaceImage == null || s.enrolledFaceImage!.isEmpty) {
        final match = _attendanceRecords.firstWhere(
          (r) => (r['usn'] ?? '').toString().toUpperCase() == s.usn.toUpperCase() && r['image'] != null,
          orElse: () => {},
        );
        if (match.isNotEmpty && match['image'] != null) {
          s.enrolledFaceImage = match['image'].toString();
        }
      }
    }
  }

  Future<bool> assignProfessor({
    required String professorId,
    required String section,
    required String subject,
  }) async {
    final prof = _professors.firstWhere((p) => p.id == professorId, orElse: () => _professors.first);
    prof.assignedSection = section;
    prof.assignedSubject = subject;

    // Update timetable slots matching this professor
    for (final slot in _timetableSlots) {
      if (slot.professorName.toLowerCase().contains(prof.name.toLowerCase().replaceAll('dr. ', '').replaceAll('prof. ', ''))) {
        slot.section = section;
        slot.subject = subject;
      }
    }

    notifyListeners();

    try {
      final resp = await http.post(
        Uri.parse('$_apiBase/api/professors/assign'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'professorId': professorId,
          'section': section,
          'subject': subject,
        }),
      );
      return resp.statusCode == 200;
    } catch (_) {
      return true; // Local update succeeds even if offline
    }
  }

  Future<bool> loginProfessor(String professorId) async {
    final prof = _professors.firstWhere((p) => p.id == professorId, orElse: () => _professors.first);
    final now = DateTime.now();
    final hour = now.hour > 12 ? now.hour - 12 : (now.hour == 0 ? 12 : now.hour);
    final period = now.hour >= 12 ? 'PM' : 'AM';
    final minute = now.minute.toString().padLeft(2, '0');
    final second = now.second.toString().padLeft(2, '0');
    final formattedTime = '$hour:$minute:$second $period, ${now.day}/${now.month}/${now.year}';

    prof.isLoggedIn = true;
    prof.isSessionActive = true;
    prof.lastLoginTime = formattedTime;
    _currentProfessor = prof;

    final newLog = ProfessorLoginRecord(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      professorId: prof.id,
      professorName: prof.name,
      section: prof.assignedSection,
      subject: prof.assignedSubject,
      loginTime: formattedTime,
      timestamp: now.toIso8601String(),
      status: 'Active Session',
    );
    _loginLogs.insert(0, newLog);

    notifyListeners();

    try {
      await http.post(
        Uri.parse('$_apiBase/api/professors/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'professorId': professorId,
          'professorName': prof.name,
          'section': prof.assignedSection,
        }),
      );
    } catch (_) {}

    return true;
  }

  Future<bool> logoutProfessor(String professorId) async {
    final prof = _professors.firstWhere((p) => p.id == professorId, orElse: () => _professors.first);
    prof.isLoggedIn = false;
    prof.isSessionActive = false;
    if (_currentProfessor?.id == professorId) {
      _currentProfessor = null;
    }

    for (final log in _loginLogs) {
      if (log.professorId == professorId && log.status == 'Active Session') {
        log.status = 'Completed';
        break;
      }
    }

    notifyListeners();

    try {
      await http.post(
        Uri.parse('$_apiBase/api/professors/logout'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'professorId': professorId}),
      );
    } catch (_) {}

    return true;
  }

  bool isSectionSessionActive(String section) {
    if (section.isEmpty) return true;
    final match = _professors.any((p) =>
        p.assignedSection.trim().toUpperCase() == section.trim().toUpperCase() &&
        p.isLoggedIn &&
        p.isSessionActive);
    if (match) return true;
    // Default to true for standard scheduled sections if default faculty is active
    return _professors.any((p) => p.isLoggedIn && p.isSessionActive);
  }

  Professor? getActiveProfessorForSection(String section) {
    try {
      return _professors.firstWhere((p) =>
          p.assignedSection.trim().toUpperCase() == section.trim().toUpperCase() &&
          p.isLoggedIn &&
          p.isSessionActive);
    } catch (_) {
      return null;
    }
  }

  List<EnrolledStudentSummary> getStudentsForProfessor(String profId) {
    final prof = _professors.firstWhere((p) => p.id == profId, orElse: () => _professors.first);
    return getStudentsForSection(prof.assignedSection);
  }

  List<EnrolledStudentSummary> getStudentsForSection(String section) {
    final norm = section.trim().toUpperCase();
    return _students.where((s) => s.section.trim().toUpperCase() == norm).toList();
  }

  void onNewAttendanceMarked(Map<String, dynamic> record) {
    _attendanceRecords.insert(0, record);
    final usn = (record['usn'] ?? '').toString().toUpperCase();
    for (final s in _students) {
      if (s.usn.toUpperCase() == usn) {
        s.hasMarkedToday = true;
        s.markedTimestamp = record['timestamp']?.toString() ?? DateTime.now().toIso8601String();
        break;
      }
    }
    notifyListeners();
  }

  Future<void> saveTimetable(List<TimetableSlot> slots) async {
    _timetableSlots = slots;
    notifyListeners();

    try {
      await http.post(
        Uri.parse('$_apiBase/api/timetable'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(slots.map((s) => s.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<bool> reallocateStudent({
    required String usn,
    required String newSection,
    String? newProfessorName,
  }) async {
    final normUsn = usn.trim().toUpperCase();
    final studentIndex = _students.indexWhere((s) => s.usn.trim().toUpperCase() == normUsn);
    if (studentIndex != -1) {
      _students[studentIndex].section = newSection;
      if (newProfessorName != null) {
        _students[studentIndex].allocatedProfessor = newProfessorName;
      }
      notifyListeners();

      try {
        final resp = await http.post(
          Uri.parse('$_apiBase/api/students/update'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'usn': usn,
            'newName': _students[studentIndex].name,
            'newUsn': usn,
            'newSection': newSection,
            'newEmail': _students[studentIndex].email,
            'allocatedProfessor': newProfessorName ?? _students[studentIndex].allocatedProfessor,
          }),
        );
        return resp.statusCode == 200;
      } catch (_) {
        return false;
      }
    }
    return false;
  }

  Future<void> loadDuplicateApprovals() async {
    try {
      final resp = await http.get(Uri.parse('$_apiBase/api/admin/duplicate-approvals'));
      if (resp.statusCode == 200) {
        final list = jsonDecode(resp.body) as List<dynamic>;
        _duplicateApprovals = list.map((item) => DuplicateApprovalItem.fromJson(item as Map<String, dynamic>)).toList();
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> loadAuditLogs() async {
    try {
      final resp = await http.get(Uri.parse('$_apiBase/api/audit-logs'));
      if (resp.statusCode == 200) {
        final list = jsonDecode(resp.body) as List<dynamic>;
        _auditLogs = list.map((item) => SecurityAuditLogEntry.fromJson(item as Map<String, dynamic>)).toList();
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<bool> decideDuplicateApproval({
    required String approvalId,
    required String decision,
    String? adminNotes,
  }) async {
    try {
      final resp = await http.post(
        Uri.parse('$_apiBase/api/admin/duplicate-approvals/decide'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'approvalId': approvalId,
          'decision': decision,
          'adminNotes': adminNotes ?? '',
        }),
      );
      if (resp.statusCode == 200) {
        await loadDuplicateApprovals();
        await loadData();
        return true;
      }
    } catch (e) {
      debugPrint('Error deciding duplicate approval: $e');
    }
    return false;
  }

  Future<bool> unlockStudentAccount(String usn) async {
    try {
      final resp = await http.post(
        Uri.parse('$_apiBase/api/admin/unlock-account'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'usn': usn}),
      );
      if (resp.statusCode == 200) {
        await loadAuditLogs();
        return true;
      }
    } catch (e) {
      debugPrint('Error unlocking account: $e');
    }
    return false;
  }

  Future<Map<String, dynamic>> submitAlternativePinAuth({
    required String usn,
    required String pin,
    double? lat,
    double? lng,
    String? section,
  }) async {
    try {
      final resp = await http.post(
        Uri.parse('$_apiBase/api/attendance/fallback-auth'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'usn': usn,
          'pin': pin,
          'latitude': lat,
          'longitude': lng,
          'section': section ?? 'CSE A',
        }),
      );
      final data = jsonDecode(resp.body);
      if (resp.statusCode == 200 && data['success'] == true) {
        await loadData();
        return {'success': true, 'data': data};
      } else {
        return {'success': false, 'error': data['error'] ?? 'Authentication failed'};
      }
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> registerStudent({
    required String name,
    required String usn,
    required String section,
    String? email,
    String? securityPin,
  }) async {
    try {
      final resp = await http.post(
        Uri.parse('$_apiBase/api/students/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'name': name.trim(),
          'usn': usn.trim().toUpperCase(),
          'section': section.trim(),
          'email': email?.trim().isNotEmpty == true
              ? email!.trim()
              : '${usn.trim().toLowerCase()}@mcehassan.ac.in',
          'securityPin': securityPin ?? '123456',
        }),
      );
      final data = jsonDecode(resp.body);
      if (resp.statusCode == 200 && data['success'] == true) {
        await loadData();
        return {'success': true, 'message': data['message'] ?? 'Student enrolled successfully.'};
      } else {
        return {'success': false, 'error': data['error'] ?? 'Failed to register student.'};
      }
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> deleteStudent(String usn) async {
    try {
      final resp = await http.post(
        Uri.parse('$_apiBase/api/students/delete'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'usn': usn.trim().toUpperCase()}),
      );
      final data = jsonDecode(resp.body);
      if (resp.statusCode == 200 && data['success'] == true) {
        _students.removeWhere((s) => s.usn.trim().toUpperCase() == usn.trim().toUpperCase());
        notifyListeners();
        await loadData();
        return {'success': true, 'message': data['message'] ?? 'Student deleted successfully.'};
      } else {
        return {'success': false, 'error': data['error'] ?? 'Failed to delete student.'};
      }
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> addProfessor({
    required String name,
    required String email,
    required String department,
    required String assignedSection,
    required String assignedSubject,
  }) async {
    try {
      final resp = await http.post(
        Uri.parse('$_apiBase/api/professors/add'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'name': name.trim(),
          'email': email.trim(),
          'department': department.trim(),
          'assignedSection': assignedSection.trim(),
          'assignedSubject': assignedSubject.trim(),
        }),
      );
      final data = jsonDecode(resp.body);
      if (resp.statusCode == 200 && data['success'] == true) {
        await loadData();
        return {'success': true, 'message': 'Professor added successfully.'};
      } else {
        return {'success': false, 'error': data['error'] ?? 'Failed to add professor.'};
      }
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> deleteProfessor(String professorId) async {
    try {
      final resp = await http.post(
        Uri.parse('$_apiBase/api/professors/delete'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'professorId': professorId}),
      );
      final data = jsonDecode(resp.body);
      if (resp.statusCode == 200 && data['success'] == true) {
        _professors.removeWhere((p) => p.id == professorId);
        notifyListeners();
        await loadData();
        return {'success': true, 'message': data['message'] ?? 'Professor removed successfully.'};
      } else {
        return {'success': false, 'error': data['error'] ?? 'Failed to remove professor.'};
      }
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }
}
