import 'package:flutter/material.dart';
import 'portal_models.dart';
import 'portal_service.dart';

class AdminPortalSelectionScreen extends StatelessWidget {
  const AdminPortalSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = width < 760;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Admin Portal', style: TextStyle(fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back to Portal Chooser',
          onPressed: () {
            PortalService.instance.setPortal(ActivePortal.portalChooser);
          },
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              PortalService.instance.setPortal(ActivePortal.studentPortal);
            },
            icon: const Icon(Icons.school_outlined, size: 18),
            label: const Text('Switch to Student Portal'),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1040),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Department Header Badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4D64D8).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'DEPARTMENT ADMINISTRATION',
                      style: TextStyle(
                        color: Color(0xFF4D64D8),
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  const Text(
                    'Select Administrative Portal',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1A2321),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Access Head of Department governance or Professor session management',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      color: Color(0xFF66716E),
                    ),
                  ),
                  const SizedBox(height: 36),

                  // Dual Portal Grid
                  Flex(
                    direction: isMobile ? Axis.vertical : Axis.horizontal,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Sub-Portal 1: Head Of The Department Portal
                      Expanded(
                        flex: isMobile ? 0 : 1,
                        child: _buildSubPortalCard(
                          context: context,
                          title: 'Head Of The Department Portal',
                          subtitle: 'HOD Governance & Section Allocation',
                          description:
                              'Assign professors to sections, track professor login timestamps, view student lists coming under each professor, manage weekly timetables, and monitor live department attendance.',
                          icon: Icons.account_balance_outlined,
                          accentColor: const Color(0xFF0E8F80),
                          badgeText: 'HOD Executive',
                          buttonText: 'Enter Head Of The Department Portal',
                          onTap: () {
                            PortalService.instance.setPortal(ActivePortal.hodPortal);
                          },
                        ),
                      ),
                      SizedBox(width: isMobile ? 0 : 24, height: isMobile ? 24 : 0),

                      // Sub-Portal 2: Professor's Portal
                      Expanded(
                        flex: isMobile ? 0 : 1,
                        child: _buildSubPortalCard(
                          context: context,
                          title: "Professor's Portal",
                          subtitle: 'Faculty Attendance & Student Roster',
                          description:
                              'Log in to activate attendance session for your assigned section so students can scan, view your assigned section student list with live attendance markups, and access your timetable.',
                          icon: Icons.co_present_outlined,
                          accentColor: const Color(0xFF4D64D8),
                          badgeText: 'Faculty In-Charge',
                          buttonText: "Enter Professor's Portal",
                          onTap: () {
                            PortalService.instance.setPortal(ActivePortal.professorPortal);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),

                  OutlinedButton.icon(
                    onPressed: () {
                      PortalService.instance.setPortal(ActivePortal.portalChooser);
                    },
                    icon: const Icon(Icons.arrow_back, size: 16),
                    label: const Text('Back to Portal Chooser'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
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

  Widget _buildSubPortalCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required String description,
    required IconData icon,
    required Color accentColor,
    required String badgeText,
    required String buttonText,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 4,
      shadowColor: accentColor.withValues(alpha: 0.15),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFDDE5E2), width: 1.2),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, size: 28, color: accentColor),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      badgeText,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: accentColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              Text(
                title,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A2321),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: accentColor,
                ),
              ),
              const SizedBox(height: 12),

              Text(
                description,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: Color(0xFF66716E),
                ),
              ),
              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: onTap,
                  icon: const Icon(Icons.login, size: 18),
                  label: Text(buttonText),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
