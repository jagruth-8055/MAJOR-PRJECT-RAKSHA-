import 'package:flutter/material.dart';
import 'portal_models.dart';
import 'portal_service.dart';

class PortalSelectionScreen extends StatelessWidget {
  const PortalSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = width < 760;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1040),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // College / System Logo & Branding
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0E8F80), Color(0xFF4D64D8)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0E8F80).withValues(alpha: 0.3),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.school, size: 40, color: Colors.white),
                  ),
                  const SizedBox(height: 20),

                  // Hero Title & Subtitle
                  const Text(
                    'Institutional Attendance Portal',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1A2321),
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'AI Face Biometric Verification • GPS Geofenced Anti-Proxy • Department Governance',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      color: Color(0xFF66716E),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE3F5F2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Select your entry portal to proceed',
                      style: TextStyle(
                        color: Color(0xFF0E8F80),
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Portal Options Grid
                  Flex(
                    direction: isMobile ? Axis.vertical : Axis.horizontal,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Card 1: Student Portal
                      Expanded(
                        flex: isMobile ? 0 : 1,
                        child: _buildPortalCard(
                          context: context,
                          title: 'Student Portal',
                          subtitle: 'Attendance & Facial Verification',
                          description:
                              'Students can scan attendance with AI face recognition, verify GPS classroom location, view enrolled profiles, class timetable, and personal attendance statistics.',
                          icon: Icons.person_pin_circle_outlined,
                          accentColor: const Color(0xFF0E8F80),
                          badgeText: 'Student Access',
                          buttonText: 'Enter Student Portal',
                          onTap: () {
                            PortalService.instance.setPortal(ActivePortal.studentPortal);
                          },
                        ),
                      ),
                      SizedBox(width: isMobile ? 0 : 24, height: isMobile ? 24 : 0),

                      // Card 2: Admin Portal
                      Expanded(
                        flex: isMobile ? 0 : 1,
                        child: _buildPortalCard(
                          context: context,
                          title: 'Admin Portal',
                          subtitle: 'Department & Faculty Governance',
                          description:
                              'Administrative gateway with dual management portals: Head Of The Department (HOD) Portal for section assignments and login tracking, and Professor’s Portal for session control and student rosters.',
                          icon: Icons.admin_panel_settings_outlined,
                          accentColor: const Color(0xFF4D64D8),
                          badgeText: 'Administrative Command',
                          buttonText: 'Enter Admin Portal',
                          onTap: () {
                            PortalService.instance.setPortal(ActivePortal.adminPortalChooser);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 36),

                  // Security & Integrity Footer Notice
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Icon(Icons.shield_outlined, size: 16, color: Color(0xFF66716E)),
                      SizedBox(width: 6),
                      Text(
                        'Classroom 5m Geofence Active • Liveness Detection Enabled',
                        style: TextStyle(fontSize: 12, color: Color(0xFF66716E)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPortalCard({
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
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row: Icon & Badge
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, size: 30, color: accentColor),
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

              // Title
              Text(
                title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A2321),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: accentColor,
                ),
              ),
              const SizedBox(height: 12),

              // Description
              Text(
                description,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: Color(0xFF66716E),
                ),
              ),
              const SizedBox(height: 24),

              // Action Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: onTap,
                  icon: const Icon(Icons.arrow_forward, size: 18),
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
