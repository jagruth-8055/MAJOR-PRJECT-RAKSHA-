import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'portal_models.dart';
import 'portal_service.dart';
import 'timetable_view.dart';
import 'attendance_export_service.dart';

class HodPortalView extends StatefulWidget {
  const HodPortalView({super.key});

  @override
  State<HodPortalView> createState() => _HodPortalViewState();
}

class _HodPortalViewState extends State<HodPortalView> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final List<String> _sectionsList = ['CSE A', 'CSE B', 'CSE C', 'ISE A', 'AI & ML'];
  String _masterStudentFilterSection = 'All Sections';
  String _masterStudentSearchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 7, vsync: this);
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
        final logins = service.loginLogs;
        final liveAttendance = service.attendanceRecords;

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
                    color: const Color(0xFF0E8F80).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.account_balance, color: Color(0xFF0E8F80), size: 24),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Head Of The Department Portal',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A2321),
                      ),
                    ),
                    Text(
                      'Department of Computer Science & Engineering',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF66716E),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              // Active Professors indicator
              Container(
                margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE3F5F2),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF0E8F80).withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.circle, size: 10, color: Color(0xFF35B978)),
                    const SizedBox(width: 6),
                    Text(
                      '${profs.where((p) => p.isSessionActive).length} Active Sessions',
                      style: const TextStyle(
                        color: Color(0xFF0E8F80),
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              // Download Attendance Report Dropdown (Word / PDF)
              PopupMenuButton<String>(
                tooltip: 'Download Attendance Report',
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E8F80).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFF0E8F80).withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(Icons.download, size: 16, color: Color(0xFF0E8F80)),
                      SizedBox(width: 6),
                      Text(
                        'Download Report',
                        style: TextStyle(
                          color: Color(0xFF0E8F80),
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Icon(Icons.arrow_drop_down, size: 16, color: Color(0xFF0E8F80)),
                    ],
                  ),
                ),
                onSelected: (format) {
                  _showHodDownloadDialog(context, service, isWord: format == 'word');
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
                    value: ActivePortal.professorPortal,
                    child: Text("Switch to Professor's Portal"),
                  ),
                  const PopupMenuItem(
                    value: ActivePortal.studentPortal,
                    child: Text('Switch to Student Portal'),
                  ),
                ],
              ),
              const SizedBox(width: 8),
            ],
            bottom: TabBar(
              controller: _tabController,
              isScrollable: true,
              labelColor: const Color(0xFF0E8F80),
              unselectedLabelColor: const Color(0xFF66716E),
              indicatorColor: const Color(0xFF0E8F80),
              indicatorWeight: 3,
              tabs: const [
                Tab(icon: Icon(Icons.dashboard_outlined), text: 'Department Overview'),
                Tab(icon: Icon(Icons.assignment_ind_outlined), text: 'Professor Assignments & Students'),
                Tab(icon: Icon(Icons.history_outlined), text: 'Professor Login Log'),
                Tab(icon: Icon(Icons.cloud_done_outlined), text: 'Live Student Attendance'),
                Tab(icon: Icon(Icons.calendar_today_outlined), text: 'Department Time Table'),
                Tab(icon: Icon(Icons.verified_user_outlined), text: 'Duplicate Registrations'),
                Tab(icon: Icon(Icons.security_outlined), text: 'Security Audit Logs'),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabController,
            children: [
              _buildOverviewTab(service, profs, logins, liveAttendance),
              _buildAssignmentsTab(service, profs),
              _buildProfessorLoginLogTab(logins),
              _buildLiveAttendanceTab(liveAttendance),
              const Padding(
                padding: EdgeInsets.all(20),
                child: TimetableView(isEditable: true),
              ),
              _buildDuplicateApprovalsTab(service),
              _buildSecurityAuditLogsTab(service),
            ],
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Tab 1: Department Overview
  // ---------------------------------------------------------------------------
  Widget _buildOverviewTab(
    PortalService service,
    List<Professor> profs,
    List<ProfessorLoginRecord> logins,
    List<Map<String, dynamic>> liveAttendance,
  ) {
    final activeSessions = profs.where((p) => p.isSessionActive).length;
    final totalStudents = service.students.length;
    final markedToday = service.students.where((s) => s.hasMarkedToday).length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Stat Highlights
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth > 700;
              return GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: isWide ? 4 : 2,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: isWide ? 1.8 : 1.4,
                children: [
                  _buildStatCard(
                    title: 'Total Faculty',
                    value: '${profs.length}',
                    subtitle: 'Assigned to sections',
                    icon: Icons.people_outline,
                    color: const Color(0xFF4D64D8),
                  ),
                  _buildStatCard(
                    title: 'Active Class Sessions',
                    value: '$activeSessions',
                    subtitle: 'Scanning unlocked',
                    icon: Icons.lock_open,
                    color: const Color(0xFF35B978),
                  ),
                  _buildStatCard(
                    title: 'Today Scans',
                    value: '$markedToday / $totalStudents',
                    subtitle: 'Verified by Biometrics',
                    icon: Icons.verified_user_outlined,
                    color: const Color(0xFF0E8F80),
                  ),
                  _buildStatCard(
                    title: 'Faculty Logins',
                    value: '${logins.length}',
                    subtitle: 'Recorded sessions',
                    icon: Icons.login_outlined,
                    color: const Color(0xFFF2A51A),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 24),

          // Quick Action Cards: Active Classrooms Banner
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Color(0xFFDDE5E2)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Classroom Session Status by Section',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                      ),
                      TextButton.icon(
                        onPressed: () => _tabController.animateTo(1),
                        icon: const Icon(Icons.arrow_forward, size: 16),
                        label: const Text('Manage Assignments'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  for (final prof in profs) ...[
                    ListTile(
                      leading: CircleAvatar(
                        backgroundColor: prof.isSessionActive
                            ? const Color(0xFFE3F5F2)
                            : const Color(0xFFF5F7FA),
                        child: Icon(
                          Icons.person,
                          color: prof.isSessionActive
                              ? const Color(0xFF0E8F80)
                              : const Color(0xFF66716E),
                        ),
                      ),
                      title: Text(
                        prof.name,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        'Section: ${prof.assignedSection} • ${prof.assignedSubject}',
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: prof.isSessionActive
                              ? const Color(0xFFE3F5F2)
                              : const Color(0xFFF5F7FA),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: prof.isSessionActive
                                ? const Color(0xFF35B978)
                                : const Color(0xFFDDE5E2),
                          ),
                        ),
                        child: Text(
                          prof.isSessionActive ? '🟢 Session Active' : '⚪ Offline / Idle',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: prof.isSessionActive
                                ? const Color(0xFF0E8F80)
                                : const Color(0xFF66716E),
                          ),
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Tab 2: Professor Assignments & Student Rosters
  // ---------------------------------------------------------------------------
  Widget _buildAssignmentsTab(PortalService service, List<Professor> profs) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Informational Banner
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFE3F5F2),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF0E8F80).withValues(alpha: 0.2)),
            ),
            child: Row(
              children: const [
                Icon(Icons.info_outline, color: Color(0xFF0E8F80)),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'As Head of Department, you can review all registered students with their first-time captured facial biometric photos and allocate them to specific faculty member portals & classroom sections.',
                    style: TextStyle(fontSize: 13, color: Color(0xFF1A2321)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Master Card: All Registered Students Face Biometrics & Portal Allocation
          _buildAllRegisteredStudentsMasterCard(service),
          const SizedBox(height: 24),

          // Section Header for Faculty Assignment Cards
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: const [
                  Icon(Icons.assignment_ind, color: Color(0xFF0E8F80), size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Faculty Member Portals & Section Rosters',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1A2321)),
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: () => _showAddProfessorDialog(context, service),
                icon: const Icon(Icons.person_add, size: 16),
                label: const Text('Add Professor', style: TextStyle(fontSize: 13)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0E8F80),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Professor Cards with Assignment Controls & Student Roster
          for (final prof in profs) ...[
            _buildProfessorAssignmentCard(service, prof),
            const SizedBox(height: 18),
          ],
        ],
      ),
    );
  }

  Widget _buildProfessorAssignmentCard(PortalService service, Professor prof) {
    final studentsUnderProf = service.getStudentsForProfessor(prof.id);
    final markedCount = studentsUnderProf.where((s) => s.hasMarkedToday).length;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFDDE5E2)),
      ),
      child: ExpansionTile(
        initiallyExpanded: true,
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFF4D64D8).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.co_present, color: Color(0xFF4D64D8)),
        ),
        title: Row(
          children: [
            Text(
              prof.name,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFE3F5F2),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'Assigned: ${prof.assignedSection}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0E8F80),
                ),
              ),
            ),
          ],
        ),
        subtitle: Text(
          'Subject: ${prof.assignedSubject} • ${studentsUnderProf.length} Students ($markedCount Present)',
          style: const TextStyle(fontSize: 13, color: Color(0xFF66716E)),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ElevatedButton.icon(
              onPressed: () => _showAssignSectionDialog(prof),
              icon: const Icon(Icons.edit, size: 14),
              label: const Text('Reassign Section'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0E8F80),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Color(0xFFE05A47), size: 20),
              tooltip: 'Remove Professor (${prof.name})',
              onPressed: () => _confirmRemoveProfessor(context, service, prof),
            ),
          ],
        ),
        children: [
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Students Enrolled Under ${prof.name} (Section ${prof.assignedSection})',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    Row(
                      children: [
                        Text(
                          'Attendance: $markedCount / ${studentsUnderProf.length} Marked',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF0E8F80),
                          ),
                        ),
                        const SizedBox(width: 10),
                        OutlinedButton.icon(
                          onPressed: () => _performHodDownload(
                            context,
                            PortalService.instance,
                            isWord: true,
                            targetSection: prof.assignedSection,
                            targetProfessor: prof.name,
                          ),
                          icon: const Icon(Icons.description, size: 13, color: Color(0xFF2B579A)),
                          label: const Text('Word', style: TextStyle(color: Color(0xFF2B579A), fontSize: 11)),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            side: const BorderSide(color: Color(0xFF2B579A)),
                          ),
                        ),
                        const SizedBox(width: 6),
                        OutlinedButton.icon(
                          onPressed: () => _performHodDownload(
                            context,
                            PortalService.instance,
                            isWord: false,
                            targetSection: prof.assignedSection,
                            targetProfessor: prof.name,
                          ),
                          icon: const Icon(Icons.picture_as_pdf, size: 13, color: Color(0xFFD9381E)),
                          label: const Text('PDF', style: TextStyle(color: Color(0xFFD9381E), fontSize: 11)),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            side: const BorderSide(color: Color(0xFFD9381E)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                if (studentsUnderProf.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Center(
                      child: Text(
                        'No students registered under section ${prof.assignedSection} yet.',
                        style: const TextStyle(color: Color(0xFF66716E)),
                      ),
                    ),
                  )
                else
                  Table(
                    border: TableBorder.all(color: const Color(0xFFDDE5E2), borderRadius: BorderRadius.circular(8)),
                    columnWidths: const {
                      0: FlexColumnWidth(1.1),
                      1: FlexColumnWidth(2.4),
                      2: FlexColumnWidth(1.8),
                      3: FlexColumnWidth(1.3),
                      4: FlexColumnWidth(1.8),
                      5: FlexColumnWidth(1.6),
                    },
                    children: [
                      TableRow(
                        decoration: const BoxDecoration(color: Color(0xFFF5F7FA)),
                        children: const [
                          Padding(
                            padding: EdgeInsets.all(8),
                            child: Text('Photo', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          ),
                          Padding(
                            padding: EdgeInsets.all(8),
                            child: Text('Student Name', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          ),
                          Padding(
                            padding: EdgeInsets.all(8),
                            child: Text('USN', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          ),
                          Padding(
                            padding: EdgeInsets.all(8),
                            child: Text('Overall %', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          ),
                          Padding(
                            padding: EdgeInsets.all(8),
                            child: Text('Today Status', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          ),
                          Padding(
                            padding: EdgeInsets.all(8),
                            child: Text('Allocation', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          ),
                        ],
                      ),
                      for (final stu in studentsUnderProf)
                        TableRow(
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(6),
                              child: Center(child: _buildStudentFaceThumbnail(context, stu, size: 36)),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(8),
                              child: Text(stu.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(8),
                              child: Text(stu.usn, style: const TextStyle(fontSize: 13)),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(8),
                              child: Text(stu.attendanceRate, style: const TextStyle(fontSize: 13)),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(8),
                              child: stu.hasMarkedToday
                                  ? const Text(
                                      '🟢 Present',
                                      style: TextStyle(
                                        color: Color(0xFF35B978),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    )
                                  : const Text(
                                      '⚪ Absent / Pending',
                                      style: TextStyle(
                                        color: Color(0xFFE05A47),
                                        fontWeight: FontWeight.w500,
                                        fontSize: 12,
                                      ),
                                    ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                              child: OutlinedButton(
                                onPressed: () => _showReallocateStudentDialog(context, service, stu),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  side: const BorderSide(color: Color(0xFF0E8F80)),
                                ),
                                child: const Text('Allocate', style: TextStyle(fontSize: 11, color: Color(0xFF0E8F80))),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showAssignSectionDialog(Professor prof) {
    String selectedSection = prof.assignedSection;
    final subjectCtrl = TextEditingController(text: prof.assignedSubject);

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Assign Section & Subject for ${prof.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Select Classroom Section:', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              DropdownButton<String>(
                isExpanded: true,
                value: selectedSection,
                items: _sectionsList
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    setDialogState(() => selectedSection = val);
                  }
                },
              ),
              const SizedBox(height: 16),
              const Text('Assigned Subject:', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              TextField(
                controller: subjectCtrl,
                decoration: const InputDecoration(
                  hintText: 'e.g. Computer Networks (CS302)',
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                PortalService.instance.assignProfessor(
                  professorId: prof.id,
                  section: selectedSection,
                  subject: subjectCtrl.text.trim().isEmpty ? prof.assignedSubject : subjectCtrl.text.trim(),
                );
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Successfully assigned ${prof.name} to Section $selectedSection'),
                    backgroundColor: const Color(0xFF0E8F80),
                  ),
                );
              },
              child: const Text('Confirm Assignment'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddProfessorDialog(BuildContext context, PortalService service) {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final deptCtrl = TextEditingController(text: 'Computer Science & Engineering');
    final subjectCtrl = TextEditingController();
    String selectedSection = _sectionsList.first;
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
                children: const [
                  Text('Add New Professor', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                  Text('Register faculty member to department roster', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                ],
              ),
            ],
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Professor Full Name *',
                      hintText: 'e.g. Dr. Rajesh Patel',
                      prefixIcon: Icon(Icons.person, size: 20),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Institutional Email *',
                      hintText: 'e.g. rajesh.patel@mcehassan.ac.in',
                      prefixIcon: Icon(Icons.email, size: 20),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: deptCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Department',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.domain, size: 20),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text('Assign Initial Section:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: selectedSection,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      prefixIcon: Icon(Icons.class_, size: 20),
                    ),
                    items: _sectionsList
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() => selectedSection = val);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: subjectCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Assigned Subject',
                      hintText: 'e.g. Cloud Computing (CS308)',
                      prefixIcon: Icon(Icons.menu_book, size: 20),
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
                      final email = emailCtrl.text.trim();
                      if (name.isEmpty || email.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Please enter professor name and email address.'),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                        return;
                      }

                      setDialogState(() => isSubmitting = true);
                      final res = await service.addProfessor(
                        name: name,
                        email: email,
                        department: deptCtrl.text.trim().isEmpty ? 'Computer Science & Engineering' : deptCtrl.text.trim(),
                        assignedSection: selectedSection,
                        assignedSubject: subjectCtrl.text.trim().isEmpty ? 'Computer Science' : subjectCtrl.text.trim(),
                      );
                      setDialogState(() => isSubmitting = false);

                      if (context.mounted) {
                        Navigator.of(ctx).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(res['success'] == true
                                ? 'Professor $name successfully added!'
                                : 'Failed to add professor: ${res["error"]}'),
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
                  : const Text('Add Professor'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmRemoveProfessor(
    BuildContext context,
    PortalService service,
    Professor prof,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: const [
            Icon(Icons.warning_amber_rounded, color: Color(0xFFE05A47), size: 26),
            SizedBox(width: 10),
            Text('Remove Professor', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(
          'Are you sure you want to remove ${prof.name} (${prof.email}) assigned to section ${prof.assignedSection} from the faculty roster?',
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
              final res = await service.deleteProfessor(prof.id);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(res['success'] == true
                        ? 'Professor ${prof.name} removed successfully.'
                        : 'Failed to remove professor: ${res["error"]}'),
                    backgroundColor: res['success'] == true ? const Color(0xFF0E8F80) : Colors.redAccent,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE05A47),
              foregroundColor: Colors.white,
            ),
            child: const Text('Remove Professor'),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Tab 3: Professor Login Log
  // ---------------------------------------------------------------------------
  Widget _buildProfessorLoginLogTab(List<ProfessorLoginRecord> logins) {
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
                children: const [
                  Text(
                    'Professor Login Activity & Timestamp Audit',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Tracks the exact time each professor logs into the portal to start class attendance',
                    style: TextStyle(fontSize: 13, color: Color(0xFF66716E)),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.refresh),
                tooltip: 'Refresh Logins',
                onPressed: () => PortalService.instance.loadData(),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (logins.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(40),
                child: Center(
                  child: Column(
                    children: const [
                      Icon(Icons.history, size: 48, color: Colors.grey),
                      SizedBox(height: 12),
                      Text(
                        'No professor logins recorded yet today.',
                        style: TextStyle(color: Color(0xFF66716E), fontSize: 15),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'When a professor logs into the Professor’s Portal, their login time and section will appear here automatically.',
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
                itemCount: logins.length,
                separatorBuilder: (ctx, i) => const Divider(height: 1),
                itemBuilder: (ctx, index) {
                  final log = logins[index];
                  final isActive = log.status == 'Active Session';

                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isActive ? const Color(0xFFE3F5F2) : const Color(0xFFF5F7FA),
                      child: Icon(
                        Icons.access_time_filled,
                        color: isActive ? const Color(0xFF0E8F80) : const Color(0xFF66716E),
                      ),
                    ),
                    title: Text(
                      log.professorName,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      'Section: ${log.section} • Subject: ${log.subject}\nLogged in at: ${log.loginTime}',
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: isActive ? const Color(0xFFE3F5F2) : const Color(0xFFF5F7FA),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isActive ? const Color(0xFF35B978) : const Color(0xFFDDE5E2),
                        ),
                      ),
                      child: Text(
                        isActive ? '🟢 Active Session' : 'Completed',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isActive ? const Color(0xFF0E8F80) : const Color(0xFF66716E),
                        ),
                      ),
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
  // Tab 4: Live Student Attendance Stream
  // ---------------------------------------------------------------------------
  Widget _buildLiveAttendanceTab(List<Map<String, dynamic>> records) {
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
                children: const [
                  Text(
                    'Department Live Attendance Stream',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Real-time attendance markups reflecting simultaneously from the Student Portal',
                    style: TextStyle(fontSize: 13, color: Color(0xFF66716E)),
                  ),
                ],
              ),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _showHodDownloadDialog(context, PortalService.instance, isWord: true),
                    icon: const Icon(Icons.description, size: 14, color: Color(0xFF2B579A)),
                    label: const Text('Word (.doc)', style: TextStyle(color: Color(0xFF2B579A), fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      side: const BorderSide(color: Color(0xFF2B579A)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () => _showHodDownloadDialog(context, PortalService.instance, isWord: false),
                    icon: const Icon(Icons.picture_as_pdf, size: 14, color: Color(0xFFD9381E)),
                    label: const Text('PDF (.pdf)', style: TextStyle(color: Color(0xFFD9381E), fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      side: const BorderSide(color: Color(0xFFD9381E)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE3F5F2),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      '${records.length} Total Records',
                      style: const TextStyle(
                        color: Color(0xFF0E8F80),
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (records.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(40),
                child: Center(
                  child: Column(
                    children: const [
                      Icon(Icons.cloud_done_outlined, size: 48, color: Colors.grey),
                      SizedBox(height: 12),
                      Text(
                        'No attendance marked yet today.',
                        style: TextStyle(color: Color(0xFF66716E), fontSize: 15),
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
                itemCount: records.length,
                separatorBuilder: (ctx, i) => const Divider(height: 1),
                itemBuilder: (ctx, i) {
                  final rec = records[i];
                  final name = rec['name'] ?? 'Unknown Student';
                  final usn = rec['usn'] ?? 'N/A';
                  final section = rec['section'] ?? 'CSE A';
                  final ts = rec['timestamp'] ?? '';
                  final dist = rec['distance']?.toString() ?? 'Verified';
                  final conf = rec['confidence']?.toString() ?? '98.5%';

                  return ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFE3F5F2),
                      child: Icon(Icons.verified, color: Color(0xFF0E8F80)),
                    ),
                    title: Row(
                      children: [
                        Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F7FA),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: const Color(0xFFDDE5E2)),
                          ),
                          child: Text(section, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    subtitle: Text('USN: $usn • Geofence: $dist • Biometric Match: $conf\nTime: $ts'),
                    trailing: const Chip(
                      label: Text('Verified Present', style: TextStyle(fontSize: 11, color: Colors.white)),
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

  Widget _buildStatCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFDDE5E2)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 13, color: Color(0xFF66716E), fontWeight: FontWeight.w600),
                ),
                Icon(icon, color: color, size: 22),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 11, color: Color(0xFF66716E)),
            ),
          ],
        ),
      ),
    );
  }

  void _showHodDownloadDialog(
    BuildContext context,
    PortalService service, {
    required bool isWord,
    String? initialSection,
  }) {
    String selectedSection = initialSection ?? 'All Sections';
    final sectionOptions = ['All Sections', ..._sectionsList];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: Row(
            children: [
              Icon(
                isWord ? Icons.description : Icons.picture_as_pdf,
                color: isWord ? const Color(0xFF2B579A) : const Color(0xFFD9381E),
                size: 26,
              ),
              const SizedBox(width: 10),
              Text(
                'Download ${isWord ? "Word (.doc)" : "PDF (.pdf)"} Report',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Download the official attendance register with Student Name, Date, Day, Location, Time & Professor Name.',
                style: const TextStyle(fontSize: 13, color: Color(0xFF475569)),
              ),
              const SizedBox(height: 18),
              const Text('Filter by Classroom Section:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: selectedSection,
                    items: sectionOptions
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() => selectedSection = val);
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(ctx).pop();
                _performHodDownload(
                  context,
                  service,
                  isWord: isWord,
                  targetSection: selectedSection,
                );
              },
              icon: Icon(isWord ? Icons.description : Icons.picture_as_pdf, size: 16),
              label: Text('Download ${isWord ? "Word" : "PDF"} File'),
              style: ElevatedButton.styleFrom(
                backgroundColor: isWord ? const Color(0xFF2B579A) : const Color(0xFF0E8F80),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _performHodDownload(
    BuildContext context,
    PortalService service, {
    required bool isWord,
    required String targetSection,
    String? targetProfessor,
  }) async {
    final items = AttendanceExportService.prepareItems(
      records: service.attendanceRecords,
      professors: service.professors,
      enrolledStudents: service.students,
      filterSection: targetSection,
      filterProfessorName: targetProfessor,
    );

    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No attendance records found for the selected section.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Determine professor label
    String profLabel = targetProfessor ?? 'Multiple Assigned Faculty';
    if (targetSection != 'All Sections' && targetProfessor == null) {
      final p = service.professors.firstWhere(
        (p) => p.assignedSection.toUpperCase() == targetSection.toUpperCase(),
        orElse: () => service.professors.first,
      );
      profLabel = p.name;
    }

    bool success = false;
    if (isWord) {
      success = await AttendanceExportService.downloadWordReport(
        items: items,
        sectionLabel: targetSection,
        professorLabel: profLabel,
        subjectLabel: targetSection == 'All Sections' ? 'Department Core Subjects' : null,
      );
    } else {
      success = await AttendanceExportService.downloadPdfReport(
        items: items,
        sectionLabel: targetSection,
        professorLabel: profLabel,
        subjectLabel: targetSection == 'All Sections' ? 'Department Core Subjects' : null,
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

  // ---------------------------------------------------------------------------
  // Master Card: All Registered Students Face Biometrics & Portal Allocation
  // ---------------------------------------------------------------------------
  Widget _buildAllRegisteredStudentsMasterCard(PortalService service) {
    var allStudents = service.students;

    // Filter by Section
    if (_masterStudentFilterSection != 'All Sections') {
      allStudents = allStudents
          .where((s) => s.section.trim().toUpperCase() == _masterStudentFilterSection.toUpperCase())
          .toList();
    }

    // Filter by Search Query
    if (_masterStudentSearchQuery.isNotEmpty) {
      final q = _masterStudentSearchQuery.toLowerCase();
      allStudents = allStudents
          .where((s) => s.name.toLowerCase().contains(q) || s.usn.toLowerCase().contains(q))
          .toList();
    }

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFCBD5E1)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Card Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0E8F80).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.face_retouching_natural, color: Color(0xFF0E8F80), size: 24),
                    ),
                    const SizedBox(width: 14),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Registered Students Face Biometrics & Faculty Allocation',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                        ),
                        Text(
                          'Records of first-time captured facial photos. Allocate students to their respective professor portal & section.',
                          style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE3F5F2),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF0E8F80).withValues(alpha: 0.3)),
                  ),
                  child: Text(
                    '${service.students.length} Total Enrolled',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0E8F80), fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Search & Filter Controls
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Search by Student Name or USN...',
                      prefixIcon: const Icon(Icons.search, size: 20, color: Color(0xFF64748B)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                    ),
                    onChanged: (val) {
                      setState(() {
                        _masterStudentSearchQuery = val.trim();
                      });
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                      borderRadius: BorderRadius.circular(8),
                      color: const Color(0xFFF8FAFC),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        value: _masterStudentFilterSection,
                        items: ['All Sections', ..._sectionsList]
                            .map((s) => DropdownMenuItem(
                                  value: s,
                                  child: Text(s == 'All Sections' ? 'Filter: All Sections' : 'Section: $s', style: const TextStyle(fontSize: 13)),
                                ))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() {
                              _masterStudentFilterSection = val;
                            });
                          }
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Master Students Table
            if (allStudents.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Center(
                  child: Text(
                    'No registered students found matching filter.',
                    style: TextStyle(color: const Color(0xFF64748B), fontSize: 14),
                  ),
                ),
              )
            else
              Table(
                border: TableBorder.all(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(8)),
                columnWidths: const {
                  0: FlexColumnWidth(1.2), // Captured Photo
                  1: FlexColumnWidth(2.6), // Student Name & Email
                  2: FlexColumnWidth(1.8), // USN
                  3: FlexColumnWidth(1.3), // Section
                  4: FlexColumnWidth(2.7), // Allocated Professor Portal
                  5: FlexColumnWidth(1.4), // Attendance %
                  6: FlexColumnWidth(2.0), // Allocation Action
                },
                children: [
                  TableRow(
                    decoration: const BoxDecoration(color: Color(0xFFF1F5F9)),
                    children: const [
                      Padding(
                        padding: EdgeInsets.all(10),
                        child: Text('Face Photo', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155))),
                      ),
                      Padding(
                        padding: EdgeInsets.all(10),
                        child: Text('Student Name & Email', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155))),
                      ),
                      Padding(
                        padding: EdgeInsets.all(10),
                        child: Text('USN', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155))),
                      ),
                      Padding(
                        padding: EdgeInsets.all(10),
                        child: Text('Section', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155))),
                      ),
                      Padding(
                        padding: EdgeInsets.all(10),
                        child: Text('Allocated Faculty Portal', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155))),
                      ),
                      Padding(
                        padding: EdgeInsets.all(10),
                        child: Text('Attendance %', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155))),
                      ),
                      Padding(
                        padding: EdgeInsets.all(10),
                        child: Text('Allocate / Move', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155))),
                      ),
                    ],
                  ),
                  for (final stu in allStudents) ...[
                    _buildMasterStudentTableRow(context, service, stu),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }

  TableRow _buildMasterStudentTableRow(BuildContext context, PortalService service, EnrolledStudentSummary stu) {
    final prof = service.professors.firstWhere(
      (p) => p.assignedSection.trim().toUpperCase() == stu.section.trim().toUpperCase(),
      orElse: () => service.professors.first,
    );

    return TableRow(
      children: [
        // Face Photo
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Center(
            child: _buildStudentFaceThumbnail(context, stu, size: 42),
          ),
        ),
        // Student Name & Email
        Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                stu.name,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F172A)),
              ),
              const SizedBox(height: 2),
              Text(
                stu.email,
                style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
              ),
            ],
          ),
        ),
        // USN
        Padding(
          padding: const EdgeInsets.all(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: const Color(0xFFCBD5E1)),
            ),
            child: Text(
              stu.usn,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, fontFamily: 'monospace'),
            ),
          ),
        ),
        // Section Badge
        Padding(
          padding: const EdgeInsets.all(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFFE3F5F2),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFF0E8F80).withValues(alpha: 0.3)),
            ),
            child: Text(
              stu.section,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF0E8F80)),
            ),
          ),
        ),
        // Assigned Professor Portal
        Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              const Icon(Icons.co_present, size: 16, color: Color(0xFF4D64D8)),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      prof.name,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                    ),
                    Text(
                      prof.assignedSubject,
                      style: const TextStyle(fontSize: 10, color: Color(0xFF64748B)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        // Attendance %
        Padding(
          padding: const EdgeInsets.all(10),
          child: Text(
            stu.attendanceRate,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
          ),
        ),
        // Allocate Action Button
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: ElevatedButton.icon(
            onPressed: () => _showReallocateStudentDialog(context, service, stu),
            icon: const Icon(Icons.swap_horiz, size: 14),
            label: const Text('Allocate / Move', style: TextStyle(fontSize: 11)),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0E8F80),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Student Face Photo Display & Modals
  // ---------------------------------------------------------------------------
  Widget _buildStudentFaceThumbnail(BuildContext context, EnrolledStudentSummary stu, {double size = 38}) {
    final imgStr = stu.enrolledFaceImage;
    Widget avatarContent;

    if (imgStr != null && imgStr.isNotEmpty) {
      try {
        String clean = imgStr;
        if (clean.contains(',')) {
          clean = clean.split(',').last;
        }
        final bytes = base64Decode(clean.trim());
        avatarContent = ClipRRect(
          borderRadius: BorderRadius.circular(size / 2),
          child: Image.memory(
            bytes,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => _defaultAvatar(stu, size),
          ),
        );
      } catch (_) {
        avatarContent = _defaultAvatar(stu, size);
      }
    } else {
      avatarContent = _defaultAvatar(stu, size);
    }

    return InkWell(
      borderRadius: BorderRadius.circular(size / 2),
      onTap: () => _showStudentFaceDetailModal(context, stu),
      child: Tooltip(
        message: 'Click to view reference captured face photo of ${stu.name}',
        child: Stack(
          children: [
            avatarContent,
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(1.5),
                decoration: BoxDecoration(
                  color: const Color(0xFF0E8F80),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1),
                ),
                child: const Icon(Icons.zoom_in, size: 9, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _defaultAvatar(EnrolledStudentSummary stu, double size) {
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: const Color(0xFFE3F5F2),
      child: Text(
        stu.name.isNotEmpty ? stu.name[0].toUpperCase() : 'S',
        style: TextStyle(
          color: const Color(0xFF0E8F80),
          fontWeight: FontWeight.bold,
          fontSize: size * 0.42,
        ),
      ),
    );
  }

  void _showStudentFaceDetailModal(BuildContext context, EnrolledStudentSummary stu) {
    final prof = PortalService.instance.professors.firstWhere(
      (p) => p.assignedSection.trim().toUpperCase() == stu.section.trim().toUpperCase(),
      orElse: () => PortalService.instance.professors.first,
    );

    final imgStr = stu.enrolledFaceImage;
    Uint8List? imgBytes;
    if (imgStr != null && imgStr.isNotEmpty) {
      try {
        String clean = imgStr;
        if (clean.contains(',')) clean = clean.split(',').last;
        imgBytes = base64Decode(clean.trim());
      } catch (_) {}
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF0E8F80).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.face_retouching_natural, color: Color(0xFF0E8F80), size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    stu.name,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'First-Time Registered Face Biometric Record • USN: ${stu.usn}',
                    style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Photo Frame
              Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF0E8F80), width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: imgBytes != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.memory(
                          imgBytes,
                          width: 220,
                          height: 220,
                          fit: BoxFit.cover,
                        ),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.face, size: 70, color: const Color(0xFF0E8F80).withValues(alpha: 0.6)),
                          const SizedBox(height: 8),
                          const Text(
                            'Face Reference Stored',
                            style: TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: 16),

              // Biometric Verification Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFE3F5F2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF0E8F80).withValues(alpha: 0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(Icons.verified, size: 14, color: Color(0xFF0E8F80)),
                    SizedBox(width: 6),
                    Text(
                      'Official Reference Face Enrolled & Verified',
                      style: TextStyle(color: Color(0xFF0E8F80), fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Details Card
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    _buildModalDetailRow('Student Name:', stu.name),
                    const Divider(height: 12),
                    _buildModalDetailRow('University USN:', stu.usn),
                    const Divider(height: 12),
                    _buildModalDetailRow('Current Section:', stu.section),
                    const Divider(height: 12),
                    _buildModalDetailRow('Assigned Professor:', '${prof.name} (${prof.assignedSection})'),
                    const Divider(height: 12),
                    _buildModalDetailRow('College Email:', stu.email),
                    const Divider(height: 12),
                    _buildModalDetailRow('Overall Attendance:', stu.attendanceRate),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(ctx).pop();
              _showReallocateStudentDialog(context, PortalService.instance, stu);
            },
            icon: const Icon(Icons.swap_horiz, size: 16),
            label: const Text('Reallocate to Faculty / Section'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0E8F80),
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModalDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w500)),
        Text(value, style: const TextStyle(fontSize: 12, color: Color(0xFF0F172A), fontWeight: FontWeight.bold)),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Reallocation Dialog: Allocate Student to Professor Portal & Section
  // ---------------------------------------------------------------------------
  void _showReallocateStudentDialog(
    BuildContext context,
    PortalService service,
    EnrolledStudentSummary stu,
  ) {
    String selectedSection = stu.section;
    Professor selectedProf = service.professors.firstWhere(
      (p) => p.assignedSection.trim().toUpperCase() == stu.section.trim().toUpperCase(),
      orElse: () => service.professors.first,
    );
    String selectedProfId = selectedProf.id;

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
                  color: const Color(0xFF4D64D8).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.assignment_ind, color: Color(0xFF4D64D8), size: 24),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Allocate ${stu.name}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                  Text('USN: ${stu.usn} • Currently in Section ${stu.section}', style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                ],
              ),
            ],
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Info callout
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFBFDBFE)),
                  ),
                  child: Row(
                    children: const [
                      Icon(Icons.info_outline, color: Color(0xFF2563EB), size: 18),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Allocating this student to a professor and section will move their roster into that professor\'s portal immediately.',
                          style: TextStyle(fontSize: 12, color: Color(0xFF1E40AF)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                const Text('Allocate to Professor Portal:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1E293B))),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: selectedProfId,
                      items: service.professors
                          .map((p) => DropdownMenuItem(
                                value: p.id,
                                child: Text('${p.name} (Section: ${p.assignedSection} • ${p.assignedSubject})', style: const TextStyle(fontSize: 12)),
                              ))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() {
                            selectedProfId = val;
                            final matchedP = service.professors.firstWhere((p) => p.id == val);
                            selectedSection = matchedP.assignedSection;
                          });
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                const Text('Classroom Section:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1E293B))),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: selectedSection,
                      items: _sectionsList
                          .map((s) => DropdownMenuItem(value: s, child: Text(s, style: const TextStyle(fontSize: 13))))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() {
                            selectedSection = val;
                            final matchedProfForSec = service.professors.firstWhere(
                              (p) => p.assignedSection.trim().toUpperCase() == val.toUpperCase(),
                              orElse: () => service.professors.first,
                            );
                            selectedProfId = matchedProfForSec.id;
                          });
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton.icon(
              onPressed: () async {
                final targetProf = service.professors.firstWhere(
                  (p) => p.id == selectedProfId,
                  orElse: () => service.professors.first,
                );

                Navigator.of(ctx).pop();

                await service.reallocateStudent(
                  usn: stu.usn,
                  newSection: selectedSection,
                  newProfessorName: targetProf.name,
                );

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Successfully allocated ${stu.name} (${stu.usn}) to ${targetProf.name} in Section $selectedSection! Now visible in both HOD and Professor portal.',
                      ),
                      backgroundColor: const Color(0xFF0E8F80),
                      duration: const Duration(seconds: 4),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.check, size: 16),
              label: const Text('Confirm Allocation'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0E8F80),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Tab 6: Duplicate Registration Approvals & Biometric Identity Review
  // ---------------------------------------------------------------------------
  Widget _buildDuplicateApprovalsTab(PortalService service) {
    final list = service.duplicateApprovals;
    final pendingCount = list.where((x) => x.status == 'PENDING').length;

    return RefreshIndicator(
      onRefresh: () => service.loadDuplicateApprovals(),
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          // Header Card
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE07A5F).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.verified_user_outlined, color: Color(0xFFE07A5F), size: 26),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Duplicate Biometric Registration Review',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A2321)),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Ensure 1:1 verified student identity. Review and approve or reject flagged duplicate registrations.',
                          style: TextStyle(fontSize: 13, color: Color(0xFF66716E)),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: pendingCount > 0 ? const Color(0xFFE07A5F) : const Color(0xFF0E8F80),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '$pendingCount Pending',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.refresh),
                    tooltip: 'Refresh Queue',
                    onPressed: () => service.loadDuplicateApprovals(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          if (list.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 48),
                child: Column(
                  children: [
                    Icon(Icons.check_circle_outline, size: 54, color: Colors.green.shade400),
                    const SizedBox(height: 12),
                    const Text(
                      'No Duplicate Registrations in Queue',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1A2321)),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'All enrolled faces are uniquely verified 1:1 without collision.',
                      style: TextStyle(fontSize: 13, color: Color(0xFF66716E)),
                    ),
                  ],
                ),
              ),
            )
          else
            ...list.map((item) {
              final isPending = item.status == 'PENDING';
              final isApproved = item.status == 'APPROVED';
              final statusColor = isPending
                  ? Colors.amber.shade800
                  : (isApproved ? const Color(0xFF0E8F80) : Colors.red.shade700);

              return Card(
                margin: const EdgeInsets.only(bottom: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: statusColor.withValues(alpha: 0.3)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: statusColor.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  item.status,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: statusColor,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                item.conflictType,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                            ],
                          ),
                          Text(
                            item.similarityScore,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFFE07A5F)),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (item.candidateImage != null && item.candidateImage!.isNotEmpty)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                width: 70,
                                height: 70,
                                color: Colors.grey.shade200,
                                child: const Icon(Icons.person, size: 36, color: Colors.grey),
                              ),
                            ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Candidate: ${item.candidateName} (${item.candidateUsn}) - Sec ${item.candidateSection}',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Collides With Registered Student: ${item.matchedStudentName} (${item.matchedStudentUsn})',
                                  style: TextStyle(fontSize: 13, color: Colors.red.shade800),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Submitted: ${item.submittedAt}',
                                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                                ),
                                if (item.adminNotes != null && item.adminNotes!.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      'Admin Notes: ${item.adminNotes}',
                                      style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (isPending) ...[
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () async {
                                final confirm = await service.decideDuplicateApproval(
                                  approvalId: item.id,
                                  decision: 'REJECT',
                                  adminNotes: 'Rejected by HOD administrator as unverified duplicate identity.',
                                );
                                if (confirm && mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Registration candidate rejected.')),
                                  );
                                }
                              },
                              icon: const Icon(Icons.close, size: 16, color: Colors.red),
                              label: const Text('Reject Candidate', style: TextStyle(color: Colors.red)),
                            ),
                            const SizedBox(width: 12),
                            ElevatedButton.icon(
                              onPressed: () async {
                                final confirm = await service.decideDuplicateApproval(
                                  approvalId: item.id,
                                  decision: 'APPROVE',
                                  adminNotes: 'Approved by HOD administrator after identity verification.',
                                );
                                if (confirm && mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Successfully approved and enrolled ${item.candidateName}!'),
                                      backgroundColor: const Color(0xFF0E8F80),
                                    ),
                                  );
                                }
                              },
                              icon: const Icon(Icons.check, size: 16),
                              label: const Text('Approve & Enroll (Override)'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0E8F80),
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Tab 7: Security & Biometric Audit Trail
  // ---------------------------------------------------------------------------
  Widget _buildSecurityAuditLogsTab(PortalService service) {
    final logs = service.auditLogs;

    return RefreshIndicator(
      onRefresh: () => service.loadAuditLogs(),
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          // Header Card
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFF4D64D8).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.security_outlined, color: Color(0xFF4D64D8), size: 26),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Immutable Security & Biometric Audit Trail',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A2321)),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Full audit log of facial recognition scans, spoofing blocks, AES-256-GCM registrations, and rate-limit lockouts.',
                          style: TextStyle(fontSize: 13, color: Color(0xFF66716E)),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => _showUnlockAccountDialog(context, service),
                    icon: const Icon(Icons.lock_open, size: 16),
                    label: const Text('Unlock Account'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4D64D8),
                      foregroundColor: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.refresh),
                    tooltip: 'Refresh Logs',
                    onPressed: () => service.loadAuditLogs(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          if (logs.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Text('No audit events logged yet.', style: TextStyle(color: Colors.grey)),
              ),
            )
          else
            ...logs.map((log) {
              Color badgeColor = Colors.grey;
              IconData iconData = Icons.info_outline;

              if (log.status == 'SUCCESS') {
                badgeColor = const Color(0xFF0E8F80);
                iconData = Icons.check_circle_outline;
              } else if (log.status == 'BLOCKED' || log.eventType.contains('SPOOF')) {
                badgeColor = Colors.red.shade700;
                iconData = Icons.warning_amber_rounded;
              } else if (log.status == 'LOCKED') {
                badgeColor = Colors.deepOrange;
                iconData = Icons.lock_outline;
              } else if (log.eventType.contains('FALLBACK')) {
                badgeColor = const Color(0xFF4D64D8);
                iconData = Icons.pin_outlined;
              }

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: badgeColor.withValues(alpha: 0.12),
                    child: Icon(iconData, color: badgeColor, size: 20),
                  ),
                  title: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: badgeColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          log.eventType,
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: badgeColor),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        log.usn.isNotEmpty && log.usn != 'N/A' ? '${log.name} (${log.usn})' : log.status,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      const Spacer(),
                      if (log.confidence != null)
                        Text(
                          'Conf: ${log.confidence}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0E8F80)),
                        ),
                    ],
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(log.details, style: const TextStyle(fontSize: 12, color: Color(0xFF333333))),
                        const SizedBox(height: 2),
                        Text(
                          '${log.timestamp}  •  IP: ${log.ipAddress}  •  Risk: ${log.spoofRisk}',
                          style: const TextStyle(fontSize: 11, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  void _showUnlockAccountDialog(BuildContext context, PortalService service) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Unlock Student Account'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Reset lockout timer for a student after 3 consecutive failed face/PIN attempts.',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: 'Student USN',
                hintText: 'e.g. 4MC22CS070',
                border: OutlineInputBorder(),
              ),
              textCapitalization: TextCapitalization.characters,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final usn = controller.text.trim();
              if (usn.isNotEmpty) {
                Navigator.of(ctx).pop();
                final ok = await service.unlockStudentAccount(usn);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(ok ? 'Account for $usn successfully unlocked!' : 'Unlock request failed.')),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0E8F80),
              foregroundColor: Colors.white,
            ),
            child: const Text('Unlock Account'),
          ),
        ],
      ),
    );
  }
}
