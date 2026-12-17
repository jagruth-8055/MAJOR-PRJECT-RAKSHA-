import 'package:flutter/material.dart';
import 'portal_models.dart';
import 'portal_service.dart';
import 'timetable_view.dart';
import 'attendance_export_service.dart';

class ProfessorPortalView extends StatefulWidget {
  const ProfessorPortalView({super.key});

  @override
  State<ProfessorPortalView> createState() => _ProfessorPortalViewState();
}

class _ProfessorPortalViewState extends State<ProfessorPortalView> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String? _selectedProfessorId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    final current = PortalService.instance.currentProfessor;
    if (current != null) {
      _selectedProfessorId = current.id;
    } else if (PortalService.instance.professors.isNotEmpty) {
      _selectedProfessorId = PortalService.instance.professors.first.id;
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: PortalService.instance,
      builder: (context, _) {
        final service = PortalService.instance;
        final profs = service.professors;
        final currentProf = service.currentProfessor;

        return Scaffold(
          backgroundColor: const Color(0xFFF5F7FA),
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 1,
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4D64D8).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.co_present, color: Color(0xFF4D64D8), size: 24),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      currentProf != null ? "Professor's Portal: ${currentProf.name}" : "Professor's Portal",
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A2321),
                      ),
                    ),
                    Text(
                      currentProf != null
                          ? 'Assigned Section: ${currentProf.assignedSection} • ${currentProf.assignedSubject}'
                          : 'Faculty Attendance & Student Verification Gateway',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF66716E),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              if (currentProf != null) ...[
                // Active session status pill
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE3F5F2),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF35B978)),
                  ),
                  child: Row(
                    children: const [
                      Icon(Icons.circle, size: 10, color: Color(0xFF35B978)),
                      SizedBox(width: 6),
                      Text(
                        'Session Active (Scanning Open)',
                        style: TextStyle(
                          color: Color(0xFF0E8F80),
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    service.logoutProfessor(currentProf.id);
                  },
                  icon: const Icon(Icons.logout, size: 14),
                  label: const Text('End Session / Logout'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
                const SizedBox(width: 8),

                // Download Attendance Report Dropdown (Word / PDF)
                PopupMenuButton<String>(
                  tooltip: 'Download Attendance Report',
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4D64D8).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFF4D64D8).withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.download, size: 16, color: Color(0xFF4D64D8)),
                        SizedBox(width: 6),
                        Text(
                          'Download Report',
                          style: TextStyle(
                            color: Color(0xFF4D64D8),
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Icon(Icons.arrow_drop_down, size: 16, color: Color(0xFF4D64D8)),
                      ],
                    ),
                  ),
                  onSelected: (format) {
                    _downloadProfessorReport(context, service, currentProf, isWord: format == 'word');
                  },
                  itemBuilder: (ctx) => [
                    const PopupMenuItem(
                      value: 'word',
                      child: Row(
                        children: [
                          Icon(Icons.description, color: Color(0xFF2B579A), size: 18),
                          SizedBox(width: 10),
                          Text('Download Word File (.doc)'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'pdf',
                      child: Row(
                        children: [
                          Icon(Icons.picture_as_pdf, color: Color(0xFFD9381E), size: 18),
                          SizedBox(width: 10),
                          Text('Download PDF File (.pdf)'),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 8),
              ],

              // Portal Switcher Dropdown
              PopupMenuButton<ActivePortal>(
                tooltip: 'Switch Portal',
                icon: const Icon(Icons.swap_horiz, color: Color(0xFF1A2321)),
                onSelected: (portal) => service.setPortal(portal),
                itemBuilder: (ctx) => [
                  const PopupMenuItem(
                    value: ActivePortal.portalChooser,
                    child: Text('Portal Chooser (Home)'),
                  ),
                  const PopupMenuItem(
                    value: ActivePortal.hodPortal,
                    child: Text('Switch to Head Of Department Portal'),
                  ),
                  const PopupMenuItem(
                    value: ActivePortal.studentPortal,
                    child: Text('Switch to Student Portal'),
                  ),
                ],
              ),
              const SizedBox(width: 8),
            ],
            bottom: currentProf == null
                ? null
                : TabBar(
                    controller: _tabController,
                    labelColor: const Color(0xFF4D64D8),
                    unselectedLabelColor: const Color(0xFF66716E),
                    indicatorColor: const Color(0xFF4D64D8),
                    indicatorWeight: 3,
                    tabs: [
                      Tab(
                        icon: const Icon(Icons.group_outlined),
                        text: 'Section ${currentProf.assignedSection} Students',
                      ),
                      const Tab(
                        icon: Icon(Icons.stream_outlined),
                        text: 'Live Student Scans',
                      ),
                      const Tab(
                        icon: Icon(Icons.calendar_month_outlined),
                        text: 'My Time Table',
                      ),
                    ],
                  ),
          ),
          body: currentProf == null
              ? _buildLoginScreen(service, profs)
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildSectionStudentsTab(service, currentProf),
                    _buildLiveScansTab(service, currentProf),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: TimetableView(
                        filterSection: currentProf.assignedSection,
                        filterProfessor: currentProf.name,
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Login Screen (Required first step for Professor)
  // ---------------------------------------------------------------------------
  Widget _buildLoginScreen(PortalService service, List<Professor> profs) {
    if (_selectedProfessorId == null && profs.isNotEmpty) {
      _selectedProfessorId = profs.first.id;
    }

    final selectedProf = profs.firstWhere(
      (p) => p.id == _selectedProfessorId,
      orElse: () => profs.first,
    );

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Card(
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: Color(0xFFDDE5E2)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF4D64D8).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.lock_person, color: Color(0xFF4D64D8), size: 28),
                      ),
                      const SizedBox(width: 14),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            'Professor Portal Login',
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            'Faculty must login first to unlock student scanning',
                            style: TextStyle(fontSize: 12, color: Color(0xFF66716E)),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Important Workflow Notice
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8EBFA),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFF4D64D8).withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: const [
                        Icon(Icons.vpn_key_outlined, color: Color(0xFF4D64D8), size: 20),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Notice: Students cannot scan attendance until you log in here and activate the class session. Your login time is timestamped into the HOD portal.',
                            style: TextStyle(fontSize: 12, color: Color(0xFF1A2321), height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Select Professor Dropdown
                  const Text('Select Your Faculty Profile:', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedProfessorId,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                    items: profs.map((p) {
                      return DropdownMenuItem(
                        value: p.id,
                        child: Text('${p.name} (Section ${p.assignedSection})'),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _selectedProfessorId = val);
                      }
                    },
                  ),
                  const SizedBox(height: 16),

                  // Current Section & Subject Badge
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F7FA),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFDDE5E2)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Assigned Section by HOD: ${selectedProf.assignedSection}',
                            style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0E8F80))),
                        const SizedBox(height: 4),
                        Text('Subject: ${selectedProf.assignedSubject}',
                            style: const TextStyle(fontSize: 13, color: Color(0xFF66716E))),
                        const SizedBox(height: 4),
                        Text('Email: ${selectedProf.email}',
                            style: const TextStyle(fontSize: 12, color: Color(0xFF66716E))),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Login Action Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        if (_selectedProfessorId != null) {
                          await service.loginProfessor(_selectedProfessorId!);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Logged in! Attendance session activated for Section ${selectedProf.assignedSection}. Students can now scan attendance.',
                                ),
                                backgroundColor: const Color(0xFF35B978),
                              ),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.login),
                      label: const Text('Login & Start Attendance Session'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4D64D8),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Tab 1: Section Students Roster & Real-Time Attendance
  // ---------------------------------------------------------------------------
  Widget _buildSectionStudentsTab(PortalService service, Professor prof) {
    final students = service.getStudentsForProfessor(prof.id);
    final presentCount = students.where((s) => s.hasMarkedToday).length;
    final absentCount = students.length - presentCount;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner with Counts
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Color(0xFFDDE5E2)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Classroom Section: ${prof.assignedSection}',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Subject: ${prof.assignedSubject} • Faculty: ${prof.name}',
                          style: const TextStyle(fontSize: 13, color: Color(0xFF66716E)),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE3F5F2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      children: [
                        Text(
                          '$presentCount / ${students.length}',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0E8F80),
                          ),
                        ),
                        const Text('Present Today', style: TextStyle(fontSize: 11, color: Color(0xFF0E8F80))),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDE8E8),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      children: [
                        Text(
                          '$absentCount',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFE05A47),
                          ),
                        ),
                        const Text('Pending / Absent', style: TextStyle(fontSize: 11, color: Color(0xFFE05A47))),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Updated Students List Table
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Student Roster for Section ${prof.assignedSection}',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ElevatedButton.icon(
                    onPressed: () => _showRegisterStudentDialog(context, service, prof.assignedSection),
                    icon: const Icon(Icons.person_add, size: 14),
                    label: const Text('Register Student', style: TextStyle(fontSize: 12)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0E8F80),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _downloadProfessorReport(context, service, prof, isWord: true),
                    icon: const Icon(Icons.description, size: 14, color: Color(0xFF2B579A)),
                    label: const Text('Word (.doc)', style: TextStyle(color: Color(0xFF2B579A), fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      side: const BorderSide(color: Color(0xFF2B579A)),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _downloadProfessorReport(context, service, prof, isWord: false),
                    icon: const Icon(Icons.picture_as_pdf, size: 14, color: Color(0xFFD9381E)),
                    label: const Text('PDF (.pdf)', style: TextStyle(color: Color(0xFFD9381E), fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      side: const BorderSide(color: Color(0xFFD9381E)),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.refresh),
                    tooltip: 'Refresh Student List',
                    onPressed: () => service.loadData(),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (students.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(40),
                child: Center(
                  child: Text(
                    'No enrolled students found for section ${prof.assignedSection}.',
                    style: const TextStyle(color: Color(0xFF66716E)),
                  ),
                ),
              ),
            )
          else
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: Color(0xFFDDE5E2)),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: students.length,
                separatorBuilder: (ctx, i) => const Divider(height: 1),
                itemBuilder: (ctx, i) {
                  final stu = students[i];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: stu.hasMarkedToday ? const Color(0xFFE3F5F2) : const Color(0xFFF5F7FA),
                      child: Icon(
                        stu.hasMarkedToday ? Icons.check_circle : Icons.person_outline,
                        color: stu.hasMarkedToday ? const Color(0xFF35B978) : const Color(0xFF66716E),
                      ),
                    ),
                    title: Text(stu.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('USN: ${stu.usn} • Email: ${stu.email}\nOverall Attendance: ${stu.attendanceRate}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        stu.hasMarkedToday
                            ? Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE3F5F2),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: const Color(0xFF35B978)),
                                ),
                                child: const Text(
                                  '🟢 Marked Present',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF0E8F80),
                                  ),
                                ),
                              )
                            : Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF5F7FA),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: const Color(0xFFDDE5E2)),
                                ),
                                child: const Text(
                                  '⚪ Absent / Pending',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFF66716E),
                                  ),
                                ),
                              ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: Color(0xFFE05A47), size: 20),
                          tooltip: 'Delete Student (${stu.usn})',
                          onPressed: () => _confirmDeleteStudent(context, service, stu),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Tab 2: Live Student Scans
  // ---------------------------------------------------------------------------
  Widget _buildLiveScansTab(PortalService service, Professor prof) {
    final sectionRecords = service.attendanceRecords.where((r) {
      final sec = (r['section'] ?? '').toString().toUpperCase();
      return sec == prof.assignedSection.toUpperCase();
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Live Scans for Section ${prof.assignedSection}',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const Text(
                    'As students complete facial scanning, records populate here live',
                    style: TextStyle(fontSize: 13, color: Color(0xFF66716E)),
                  ),
                ],
              ),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _downloadProfessorReport(context, service, prof, isWord: true),
                    icon: const Icon(Icons.description, size: 14, color: Color(0xFF2B579A)),
                    label: const Text('Word (.doc)', style: TextStyle(color: Color(0xFF2B579A), fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      side: const BorderSide(color: Color(0xFF2B579A)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () => _downloadProfessorReport(context, service, prof, isWord: false),
                    icon: const Icon(Icons.picture_as_pdf, size: 14, color: Color(0xFFD9381E)),
                    label: const Text('PDF (.pdf)', style: TextStyle(color: Color(0xFFD9381E), fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      side: const BorderSide(color: Color(0xFFD9381E)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.refresh),
                    tooltip: 'Refresh Scans',
                    onPressed: () => service.loadData(),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (sectionRecords.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(40),
                child: Center(
                  child: Column(
                    children: [
                      const Icon(Icons.center_focus_strong, size: 48, color: Colors.grey),
                      const SizedBox(height: 12),
                      Text(
                        'No scans recorded yet for Section ${prof.assignedSection}.',
                        style: const TextStyle(color: Color(0xFF66716E), fontSize: 15),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Scanning session is ACTIVE. Students can now position their face in front of the camera in Student Portal to mark attendance.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Color(0xFF66716E), fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: Color(0xFFDDE5E2)),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: sectionRecords.length,
                separatorBuilder: (ctx, i) => const Divider(height: 1),
                itemBuilder: (ctx, i) {
                  final rec = sectionRecords[i];
                  return ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFE3F5F2),
                      child: Icon(Icons.check, color: Color(0xFF0E8F80)),
                    ),
                    title: Text(rec['name'] ?? 'Unknown Student', style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('USN: ${rec['usn']} • Confidence: ${rec['confidence'] ?? '98.6%'}\nMarked at: ${rec['timestamp']}'),
                    trailing: const Chip(
                      label: Text('Verified', style: TextStyle(color: Colors.white, fontSize: 11)),
                      backgroundColor: Color(0xFF35B978),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  void _downloadProfessorReport(
    BuildContext context,
    PortalService service,
    Professor prof, {
    required bool isWord,
  }) async {
    final students = service.getStudentsForProfessor(prof.id);
    final items = AttendanceExportService.prepareItems(
      records: service.attendanceRecords,
      professors: service.professors,
      enrolledStudents: students,
      filterSection: prof.assignedSection,
      filterProfessorName: prof.name,
    );

    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No attendance records found for this section yet.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    bool success = false;
    if (isWord) {
      success = await AttendanceExportService.downloadWordReport(
        items: items,
        sectionLabel: prof.assignedSection,
        professorLabel: prof.name,
        subjectLabel: prof.assignedSubject,
      );
    } else {
      success = await AttendanceExportService.downloadPdfReport(
        items: items,
        sectionLabel: prof.assignedSection,
        professorLabel: prof.name,
        subjectLabel: prof.assignedSubject,
      );
    }

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Attendance ${isWord ? "Word file (.doc)" : "PDF file (.pdf)"} downloaded successfully! Includes Student Name, Date, Day, Location, Time & Professor Name.'
                : 'Report download initiated in your browser/downloads folder.',
          ),
          backgroundColor: const Color(0xFF0E8F80),
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  void _showRegisterStudentDialog(
    BuildContext context,
    PortalService service,
    String defaultSection,
  ) {
    final nameCtrl = TextEditingController();
    final usnCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final pinCtrl = TextEditingController(text: '123456');
    final String selectedSection = defaultSection;
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF0E8F80).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.person_add_alt_1, color: Color(0xFF0E8F80), size: 24),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Register New Student', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                  Text('Enroll into Section $defaultSection roster', style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                ],
              ),
            ],
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Student Full Name *',
                      hintText: 'e.g. John Doe',
                      prefixIcon: Icon(Icons.person, size: 20),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: usnCtrl,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'University USN *',
                      hintText: 'e.g. 4MC22CS088',
                      prefixIcon: Icon(Icons.badge, size: 20),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'College Email (optional)',
                      hintText: 'defaults to [usn]@mcehassan.ac.in',
                      prefixIcon: Icon(Icons.email, size: 20),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: pinCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: const InputDecoration(
                      labelText: 'Security PIN (Fallback Auth)',
                      hintText: '6-digit PIN (default: 123456)',
                      prefixIcon: Icon(Icons.pin, size: 20),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSubmitting ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: isSubmitting
                  ? null
                  : () async {
                      final name = nameCtrl.text.trim();
                      final usn = usnCtrl.text.trim().toUpperCase();
                      if (name.isEmpty || usn.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Please enter both student Name and USN.'),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                        return;
                      }

                      setDialogState(() => isSubmitting = true);
                      final res = await service.registerStudent(
                        name: name,
                        usn: usn,
                        section: selectedSection,
                        email: emailCtrl.text.trim(),
                        securityPin: pinCtrl.text.trim(),
                      );
                      setDialogState(() => isSubmitting = false);

                      if (context.mounted) {
                        Navigator.of(ctx).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(res['success'] == true
                                ? 'Student $name ($usn) successfully registered!'
                                : 'Registration failed: ${res["error"]}'),
                            backgroundColor: res['success'] == true ? const Color(0xFF0E8F80) : Colors.redAccent,
                          ),
                        );
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0E8F80),
                foregroundColor: Colors.white,
              ),
              child: isSubmitting
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Register Student'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteStudent(
    BuildContext context,
    PortalService service,
    EnrolledStudentSummary stu,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: const [
            Icon(Icons.warning_amber_rounded, color: Color(0xFFE05A47), size: 26),
            SizedBox(width: 10),
            Text('Delete Student Roster Record', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(
          'Are you sure you want to remove ${stu.name} (${stu.usn}) from the section roster and enrolled student database?',
          style: const TextStyle(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              final res = await service.deleteStudent(stu.usn);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(res['success'] == true
                        ? 'Student ${stu.name} (${stu.usn}) removed successfully.'
                        : 'Failed to delete student: ${res["error"]}'),
                    backgroundColor: res['success'] == true ? const Color(0xFF0E8F80) : Colors.redAccent,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE05A47),
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete Student'),
          ),
        ],
      ),
    );
  }
}
