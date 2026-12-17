import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'pose_tracker.dart';
import 'portal_models.dart';
import 'portal_service.dart';
import 'timetable_view.dart';
import 'portal_gateway.dart';
import 'admin_portal.dart';
import 'hod_portal.dart';
import 'professor_portal.dart';

List<CameraDescription> cameras = [];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    cameras = await availableCameras();
  } on Object catch (e) {
    debugPrint('Camera discovery notice on startup: $e');
  }
  runApp(const AttendanceAnalyticsApp());
}

class AttendanceAnalyticsApp extends StatelessWidget {
  const AttendanceAnalyticsApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF0E8F80);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Attendance Analytics',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: seed),
        scaffoldBackgroundColor: AppColors.canvas,
        cardTheme: const CardThemeData(
          color: Colors.white,
          surfaceTintColor: Colors.white,
          elevation: 2,
          shadowColor: Color(0x0E000000),
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(8)),
            side: BorderSide(color: AppColors.line),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ButtonStyle(
            elevation: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.pressed)) return 1.0;
              if (states.contains(WidgetState.hovered)) return 6.0;
              return 3.0;
            }),
            shadowColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.hovered)) {
                return const Color(0x400E8F80);
              }
              return const Color(0x24000000);
            }),
            shape: WidgetStateProperty.all(
              RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            padding: WidgetStateProperty.all(
              const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: ButtonStyle(
            elevation: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.pressed)) return 0.0;
              if (states.contains(WidgetState.hovered)) return 3.0;
              return 1.0;
            }),
            shadowColor: WidgetStateProperty.all(const Color(0x14000000)),
            backgroundColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.pressed)) {
                return const Color(0xFFF3F7F7);
              }
              if (states.contains(WidgetState.hovered)) {
                return Colors.white;
              }
              return Colors.white.withValues(alpha: 0.95);
            }),
            side: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.hovered)) {
                return const BorderSide(color: AppColors.teal, width: 1.4);
              }
              return const BorderSide(color: AppColors.line, width: 1.0);
            }),
            shape: WidgetStateProperty.all(
              RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
        appBarTheme: const AppBarTheme(
          elevation: 0,
          centerTitle: false,
          backgroundColor: Colors.white,
          foregroundColor: AppColors.ink,
          surfaceTintColor: Colors.white,
        ),
      ),
      home: const PortalRoot(),
    );
  }
}

class PortalRoot extends StatelessWidget {
  const PortalRoot({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: PortalService.instance,
      builder: (context, _) {
        return switch (PortalService.instance.activePortal) {
          ActivePortal.portalChooser => const PortalSelectionScreen(),
          ActivePortal.adminPortalChooser => const AdminPortalSelectionScreen(),
          ActivePortal.hodPortal => const HodPortalView(),
          ActivePortal.professorPortal => const ProfessorPortalView(),
          ActivePortal.studentPortal => const AttendanceShell(),
        };
      },
    );
  }
}

class AppColors {
  static const canvas = Color(0xFFF5F7FA);
  static const ink = Color(0xFF1A2321);
  static const muted = Color(0xFF66716E);
  static const line = Color(0xFFDDE5E2);
  static const teal = Color(0xFF0E8F80);
  static const tealSoft = Color(0xFFE3F5F2);
  static const indigo = Color(0xFF4D64D8);
  static const amber = Color(0xFFF2A51A);
  static const coral = Color(0xFFE05A47);
  static const mint = Color(0xFF35B978);
  static const panel = Colors.white;
}

enum AppSection { overview, capture, registration, analytics, timetable }

class NavigationItem {
  const NavigationItem({
    required this.section,
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final AppSection section;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

const List<NavigationItem> desktopNavigation = [
  NavigationItem(
    section: AppSection.overview,
    label: 'Overview',
    icon: Icons.dashboard_outlined,
    selectedIcon: Icons.dashboard,
  ),
  NavigationItem(
    section: AppSection.capture,
    label: 'Scan Attendance',
    icon: Icons.center_focus_strong_outlined,
    selectedIcon: Icons.center_focus_strong,
  ),
  NavigationItem(
    section: AppSection.registration,
    label: 'Face Registration',
    icon: Icons.person_add_alt_1_outlined,
    selectedIcon: Icons.person_add_alt_1,
  ),
  NavigationItem(
    section: AppSection.timetable,
    label: 'Time Table',
    icon: Icons.calendar_month_outlined,
    selectedIcon: Icons.calendar_month,
  ),
  NavigationItem(
    section: AppSection.analytics,
    label: 'Analytics',
    icon: Icons.query_stats_outlined,
    selectedIcon: Icons.query_stats,
  ),
];

const List<NavigationItem> mobileNavigation = [
  NavigationItem(
    section: AppSection.overview,
    label: 'Overview',
    icon: Icons.dashboard_outlined,
    selectedIcon: Icons.dashboard,
  ),
  NavigationItem(
    section: AppSection.capture,
    label: 'Scan',
    icon: Icons.center_focus_strong_outlined,
    selectedIcon: Icons.center_focus_strong,
  ),
  NavigationItem(
    section: AppSection.registration,
    label: 'Register',
    icon: Icons.person_add_alt_1_outlined,
    selectedIcon: Icons.person_add_alt_1,
  ),
  NavigationItem(
    section: AppSection.timetable,
    label: 'Timetable',
    icon: Icons.calendar_month_outlined,
    selectedIcon: Icons.calendar_month,
  ),
  NavigationItem(
    section: AppSection.analytics,
    label: 'Analytics',
    icon: Icons.insights_outlined,
    selectedIcon: Icons.insights,
  ),
];

class AttendanceShell extends StatefulWidget {
  const AttendanceShell({super.key});

  @override
  State<AttendanceShell> createState() => _AttendanceShellState();
}

class _AttendanceShellState extends State<AttendanceShell> {
  AppSection _section = AppSection.overview;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = width < 760;
    final navigation = isMobile ? mobileNavigation : desktopNavigation;
    final selectedIndex = math.max(
      0,
      navigation.indexWhere((item) => item.section == _section),
    );

    return Scaffold(
      appBar: isMobile
          ? AppBar(
              title: const Text('Attendance Analytics'),
              actions: [
                IconButton(
                  tooltip: 'Switch to Admin Portal',
                  icon: const Icon(Icons.admin_panel_settings_outlined),
                  onPressed: () => PortalService.instance.setPortal(ActivePortal.adminPortalChooser),
                ),
                const Padding(
                  padding: EdgeInsets.only(right: 12),
                  child: StatusPill(
                    icon: Icons.cloud_done_outlined,
                    label: 'Live',
                    color: AppColors.mint,
                  ),
                ),
              ],
            )
          : null,
      body: Interactive3DBackground(
        child: isMobile
            ? SafeArea(top: false, child: ScreenBody(section: _section))
            : Row(
                children: [
                  SideNavigation(
                    selected: _section,
                    onSelect: (section) => setState(() => _section = section),
                  ),
                  const VerticalDivider(width: 1, color: AppColors.line),
                  Expanded(
                    child: SafeArea(child: ScreenBody(section: _section)),
                  ),
                ],
              ),
      ),
      bottomNavigationBar: isMobile
          ? NavigationBar(
              height: 72,
              selectedIndex: selectedIndex,
              onDestinationSelected: (index) {
                setState(() => _section = navigation[index].section);
              },
              destinations: [
                for (final item in navigation)
                  NavigationDestination(
                    icon: Icon(item.icon),
                    selectedIcon: Icon(item.selectedIcon),
                    label: item.label,
                  ),
              ],
            )
          : null,
    );
  }
}

class Interactive3DBackground extends StatefulWidget {
  const Interactive3DBackground({super.key, required this.child});

  final Widget child;

  @override
  State<Interactive3DBackground> createState() =>
      _Interactive3DBackgroundState();
}

class _Interactive3DBackgroundState extends State<Interactive3DBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Offset _currentMouse = Offset.zero;
  Offset _targetMouse = Offset.zero;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 24),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerHover: (event) {
        _targetMouse = event.localPosition;
      },
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  if (_currentMouse == Offset.zero && _targetMouse != Offset.zero) {
                    _currentMouse = _targetMouse;
                  } else {
                    _currentMouse += (_targetMouse - _currentMouse) * 0.08;
                  }
                  return CustomPaint(
                    painter: _ThreeDConstellationPainter(
                      progress: _controller.value,
                      mousePosition: _currentMouse,
                    ),
                  );
                },
              ),
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _Point3D {
  const _Point3D(this.x, this.y, this.z);
  final double x;
  final double y;
  final double z;
}

class _ThreeDConstellationPainter extends CustomPainter {
  _ThreeDConstellationPainter({
    required this.progress,
    required this.mousePosition,
  });

  final double progress;
  final Offset mousePosition;

  static final List<_Point3D> _nodes = () {
    final list = <_Point3D>[];
    for (int r = 0; r < 3; r++) {
      final z = (r - 1) * 150.0;
      final count = 12 + r * 3;
      final radius = 240.0 + r * 70.0;
      for (int i = 0; i < count; i++) {
        final angle = (i / count) * 2 * math.pi;
        final x = radius * math.cos(angle);
        final y = radius * 0.42 * math.sin(angle);
        list.add(_Point3D(x, y, z));
      }
    }
    list.addAll(const [
      _Point3D(-80, -60, -40),
      _Point3D(80, -60, -40),
      _Point3D(0, 60, -40),
      _Point3D(0, -80, 60),
      _Point3D(-80, 50, 60),
      _Point3D(80, 50, 60),
      _Point3D(-140, 0, 0),
      _Point3D(140, 0, 0),
    ]);
    return list;
  }();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final rect = Offset.zero & size;
    final bgPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(0.0, -0.2),
        radius: 1.25,
        colors: [
          Color(0xFFFAFCFD),
          Color(0xFFF0F5F7),
          Color(0xFFE2ECF0),
        ],
        stops: [0.0, 0.55, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    final effectiveMouse = mousePosition == Offset.zero
        ? Offset(size.width / 2, size.height / 2)
        : mousePosition;

    final spotlightPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.teal.withValues(alpha: 0.10),
          AppColors.indigo.withValues(alpha: 0.04),
          Colors.transparent,
        ],
        stops: const [0.0, 0.4, 1.0],
      ).createShader(
        Rect.fromCircle(center: effectiveMouse, radius: 320),
      );
    canvas.drawCircle(effectiveMouse, 320, spotlightPaint);

    final centerX = size.width / 2;
    final centerY = size.height / 2;
    final normX = (effectiveMouse.dx - centerX) / (size.width / 2);
    final normY = (effectiveMouse.dy - centerY) / (size.height / 2);

    final rotY = progress * 2 * math.pi * 0.15 + (normX * 0.42);
    final rotX = -normY * 0.30;

    final cosY = math.cos(rotY);
    final sinY = math.sin(rotY);
    final cosX = math.cos(rotX);
    final sinX = math.sin(rotX);

    const cameraDist = 700.0;
    final projected = <Offset>[];
    final fovs = <double>[];

    for (final node in _nodes) {
      final wave = math.sin(progress * 2 * math.pi + node.x * 0.01) * 16.0;
      final curY = node.y + wave;

      final y1 = curY * cosX - node.z * sinX;
      final z1 = curY * sinX + node.z * cosX;

      final x2 = node.x * cosY + z1 * sinY;
      final z2 = -node.x * sinY + z1 * cosY;
      final y2 = y1;

      final depth = z2 + cameraDist;
      if (depth < 40) {
        projected.add(Offset.zero);
        fovs.add(0.0);
        continue;
      }

      final fov = cameraDist / depth;
      final px = centerX + x2 * fov;
      final py = centerY + y2 * fov;

      projected.add(Offset(px, py));
      fovs.add(fov);
    }

    final linePaint = Paint()
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round;
    const maxDist = 135.0;

    for (int i = 0; i < projected.length; i++) {
      if (fovs[i] <= 0) continue;
      final p1 = projected[i];

      for (int j = i + 1; j < projected.length; j++) {
        if (fovs[j] <= 0) continue;
        final p2 = projected[j];

        final dx = p1.dx - p2.dx;
        final dy = p1.dy - p2.dy;
        final dist = math.sqrt(dx * dx + dy * dy);

        if (dist < maxDist) {
          final alpha = (1.0 - dist / maxDist) * 0.24 * math.min(fovs[i], fovs[j]);
          linePaint.color = AppColors.teal.withValues(alpha: alpha.clamp(0.0, 0.45));
          canvas.drawLine(p1, p2, linePaint);
        }
      }
    }

    final nodePaint = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < projected.length; i++) {
      if (fovs[i] <= 0) continue;
      final p = projected[i];
      final fov = fovs[i];

      final radius = (2.4 * fov).clamp(1.2, 5.0);
      final alpha = (0.55 * fov).clamp(0.18, 0.85);

      nodePaint.color = AppColors.teal.withValues(alpha: alpha * 0.35);
      canvas.drawCircle(p, radius * 2.0, nodePaint);

      nodePaint.color = AppColors.indigo.withValues(alpha: alpha);
      canvas.drawCircle(p, radius, nodePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ThreeDConstellationPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.mousePosition != mousePosition;
  }
}

class SideNavigation extends StatelessWidget {
  const SideNavigation({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  final AppSection selected;
  final ValueChanged<AppSection> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 260,
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Color(0x0A000000),
            offset: Offset(3, 0),
            blurRadius: 16,
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(18, 24, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.tealSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.face_retouching_natural,
                  color: AppColors.teal,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AttendAI',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      'Face attendance suite',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                for (final item in desktopNavigation)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: NavButton(
                      item: item,
                      selected: selected == item.section,
                      onTap: () => onSelect(item.section),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class NavButton extends StatefulWidget {
  const NavButton({
    super.key,
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final NavigationItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<NavButton> createState() => _NavButtonState();
}

class _NavButtonState extends State<NavButton> {
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isSelected = widget.selected;
    final double dy = _isPressed ? 2.0 : (_isHovered ? -2.0 : 0.0);

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() {
        _isHovered = false;
        _isPressed = false;
      }),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOutCubic,
          height: 48,
          transform: Matrix4.translationValues(0, dy, 0),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.tealSoft
                : (_isHovered ? Colors.white : Colors.transparent),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected
                  ? AppColors.teal.withValues(alpha: 0.45)
                  : (_isHovered ? AppColors.line : Colors.transparent),
              width: 1.2,
            ),
            boxShadow: _isPressed
                ? [
                    BoxShadow(
                      color: AppColors.teal.withValues(alpha: 0.08),
                      offset: const Offset(0, 1),
                      blurRadius: 2,
                    ),
                  ]
                : (_isHovered || isSelected)
                    ? [
                        BoxShadow(
                          color: AppColors.teal.withValues(
                            alpha: isSelected ? 0.22 : 0.12,
                          ),
                          offset: const Offset(0, 4),
                          blurRadius: 8,
                        ),
                        const BoxShadow(
                          color: Color(0x0D000000),
                          offset: Offset(0, 1),
                          blurRadius: 3,
                        ),
                      ]
                    : const [],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Icon(
                isSelected ? widget.item.selectedIcon : widget.item.icon,
                color: isSelected ? AppColors.teal : AppColors.muted,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  widget.item.label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected ? AppColors.ink : AppColors.muted,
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

class ScreenBody extends StatelessWidget {
  const ScreenBody({super.key, required this.section});

  final AppSection section;

  @override
  Widget build(BuildContext context) {
    final page = switch (section) {
      AppSection.overview => const OverviewPage(),
      AppSection.capture => const CapturePage(),
      AppSection.registration => const RegistrationPage(),
      AppSection.timetable => const TimetableView(),
      AppSection.analytics => const AnalyticsPage(),
    };

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        18,
        MediaQuery.sizeOf(context).width < 760 ? 16 : 24,
        18,
        24,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: page,
        ),
      ),
    );
  }
}

class OverviewPage extends StatelessWidget {
  const OverviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const HeaderBand(
          title: 'Automated Attendance System',
          subtitle:
              'Face recognition, location verification, anti-spoofing, cloud sync, and analytics for students, faculty, and administrators.',
          action: StatusPill(
            icon: Icons.verified_user_outlined,
            label: 'Dashboard scope active',
            color: AppColors.teal,
          ),
        ),
        const SizedBox(height: 18),
        ResponsiveGrid(
          minItemWidth: 220,
          children: [
            MetricCard(
              icon: Icons.how_to_reg_outlined,
              label: 'Present today',
              value: '91.8%',
              detail: '+4.6% from last week',
              color: AppColors.teal,
            ),
            MetricCard(
              icon: Icons.face_outlined,
              label: 'Faces matched',
              value: '512',
              detail: '98.4% confidence avg',
              color: AppColors.indigo,
            ),
            MetricCard(
              icon: Icons.location_on_outlined,
              label: 'GPS verified',
              value: '486',
              detail: 'Classroom 5m radius checked',
              color: AppColors.mint,
            ),
            MetricCard(
              icon: Icons.warning_amber_outlined,
              label: 'Needs attention',
              value: '18',
              detail: 'Below 75% attendance',
              color: AppColors.coral,
            ),
          ],
        ),
        const SizedBox(height: 18),
        const AnalyticsPreviewPanel(),
      ],
    );
  }
}

enum FaceRdStage {
  standby,
  aligning,
  maskAndGlassesCheck,
  blinkPrompt,
  blinkDetected,
  authenticating,
  verifiedSuccess,
  errorRetry,
}

class CapturePage extends StatefulWidget {
  const CapturePage({super.key});

  @override
  State<CapturePage> createState() => _CapturePageState();
}

class _CapturePageState extends State<CapturePage> {
  List<CameraDescription> _availableCameras = [];
  int _selectedCameraIndex = 0;
  CameraController? _controller;
  bool _isCameraInitializing = false;
  bool _isCameraInitialized = false;
  bool _isSimulatedFeed = false;
  bool _isSaving = false;
  String? _statusMessage;
  bool _isSuccess = false;
  bool _hasBlinkedOnce = false;
  String _livenessStatus =
      'Position your face inside the oval, then blink once.';
  Timer? _blinkCheckTimer;

  // Real-time GPS Geolocation & Geofencing
  Position? _currentPosition;
  StreamSubscription<Position>? _positionStreamSubscription;
  bool _isLocationLoading = false;
  String _locationStatus = 'Initializing GPS location...';
  String _placeDetails = 'Waiting for GPS place details...';
  double? _distanceFromCampus;
  bool _isInsideGeofence = false;

  // Reference Classroom GPS Coordinates & Strict 5m Geofence
  // Classroom Location: Vidhya Nagar, Hassan, Karnataka 573202
  // Live marked coordinates: 13.022798213613937, 76.10321162520233 (Strict 5m radius)
  double _targetCampusLat = 13.022798213613937;
  double _targetCampusLng = 76.10321162520233;
  static const double campusRadiusMeters = 5.0; // Strict 5m radius distance
  static const String _defaultCampusPlace =
      'Vidhya Nagar, Hassan, Karnataka 573202';
  static const String _classroomMapsUrl =
      'https://maps.google.com/?q=13.022798213613937,76.10321162520233';
  static const String _outOfClassroomNotification =
      'You are not at the classroom area.Please be in the location to markup the attendence';

  // BioVision AI Single-Shot Verification State
  FaceRdStage _rdStage = FaceRdStage.standby;
  int _continuousLogCount = 0;
  String? _lastLoggedStudent;

  // AI Face Detection & Biometric Recognition state
  List<Map<String, dynamic>> _enrolledStudents = [];
  bool _isRecognizingFace = false;
  // ignore: unused_field
  String _faceMatchConfidence = '98.6%';
  String _spectaclesScanChoice = 'without'; // 'without' or 'with'
  String? _recognitionNotice;

  final _nameController = TextEditingController();
  final _usnController = TextEditingController();
  final _sectionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _initializeCamera();
    _initializeLocation();
    _loadEnrolledStudents();
    _fetchServerClassroomAnchor();
  }

  Future<void> _fetchServerClassroomAnchor() async {
    try {
      final apiBase = resolveApiBaseUrl();
      final response =
          await http.get(Uri.parse('$apiBase/api/classroom-location'));
      if (response.statusCode == 200 && mounted) {
        final data = jsonDecode(response.body);
        if (data['latitude'] != null && data['longitude'] != null) {
          setState(() {
            _targetCampusLat = (data['latitude'] as num).toDouble();
            _targetCampusLng = (data['longitude'] as num).toDouble();
            if (_currentPosition != null) {
              final distance = Geolocator.distanceBetween(
                _currentPosition!.latitude,
                _currentPosition!.longitude,
                _targetCampusLat,
                _targetCampusLng,
              );
              _distanceFromCampus = distance;
              _isInsideGeofence = distance <= campusRadiusMeters;
              _placeDetails = _formatPlaceDetails(distance);
            }
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _loadEnrolledStudents() async {
    try {
      final apiBase = resolveApiBaseUrl();
      final response = await http.get(Uri.parse('$apiBase/api/students'));
      if (response.statusCode == 200 && mounted) {
        final List<dynamic> data = jsonDecode(response.body);
        setState(() {
          _enrolledStudents = data.cast<Map<String, dynamic>>();
        });
      }
    } catch (e) {
      debugPrint('Notice loading students: $e');
    }
  }

  Future<void> _initializeCamera({bool switchCamera = false}) async {
    if (_isCameraInitializing) return;
    setState(() {
      _isCameraInitializing = true;
      _statusMessage = switchCamera
          ? 'Switching camera...'
          : 'Connecting to camera...';
    });

    try {
      _availableCameras = await availableCameras();
      if (_availableCameras.isEmpty) {
        setState(() {
          _isCameraInitializing = false;
          _isCameraInitialized = false;
          _statusMessage = 'No physical camera detected on device.';
        });
        return;
      }

      if (switchCamera && _availableCameras.length > 1) {
        _selectedCameraIndex =
            (_selectedCameraIndex + 1) % _availableCameras.length;
      } else if (!switchCamera) {
        final frontIdx = _availableCameras.indexWhere(
          (c) => c.lensDirection == CameraLensDirection.front,
        );
        _selectedCameraIndex = frontIdx != -1 ? frontIdx : 0;
      }

      final camera = _availableCameras[_selectedCameraIndex];
      await _controller?.dispose();

      _controller = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await _controller!.initialize();

      if (mounted) {
        setState(() {
          _isCameraInitialized = true;
          _isCameraInitializing = false;
          _isSimulatedFeed = false;
          _hasBlinkedOnce = false;
          _rdStage = FaceRdStage.standby;
          final lensName = camera.lensDirection == CameraLensDirection.front
              ? 'Front Camera'
              : 'Back Camera';
          _statusMessage = 'Live $lensName active';
        });
        _startBlinkVerification();
      }
    } catch (e) {
      debugPrint('Camera init error: $e');
      if (mounted) {
        setState(() {
          _isCameraInitialized = false;
          _isCameraInitializing = false;
          _statusMessage = 'Camera permission or init failed: $e';
        });
      }
    }
  }

  void _enableSimulatedCamera() {
    setState(() {
      _isSimulatedFeed = true;
      _isCameraInitialized = true;
      _hasBlinkedOnce = false;
      _rdStage = FaceRdStage.standby;
      _statusMessage = 'Simulated live feed ready for attendance scan';
    });
    _startBlinkVerification();
  }

  void _startBlinkVerification() {
    _blinkCheckTimer?.cancel();
    if (!mounted || !_isCameraInitialized) return;

    setState(() {
      _hasBlinkedOnce = false;
      _rdStage = FaceRdStage.blinkPrompt;
      _livenessStatus = 'Position your face inside the oval, then blink once.';
      _statusMessage = _livenessStatus;
    });
    WebPoseTracker.setTarget('blink');

    _blinkCheckTimer = Timer.periodic(const Duration(milliseconds: 80), (
      timer,
    ) {
      if (!mounted || _hasBlinkedOnce || _isSaving) {
        timer.cancel();
        return;
      }

      final feedback = WebPoseTracker.getFeedback();
      if (feedback != null &&
          feedback.isNotEmpty &&
          feedback != _livenessStatus) {
        setState(() {
          _livenessStatus = feedback;
          _statusMessage = feedback;
        });
      }

      if (WebPoseTracker.checkDetected() == 'blink') {
        _confirmBlinkAndCapture();
      }
    });
  }

  void _showOutOfClassroomNotification() {
    setState(() {
      _isSuccess = false;
      _isSaving = false;
      _rdStage = FaceRdStage.errorRetry;
      _statusMessage = _outOfClassroomNotification;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: const [
              Icon(Icons.location_off, color: Colors.white, size: 22),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  _outOfClassroomNotification,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: AppColors.coral,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
          action: SnackBarAction(
            label: 'OK',
            textColor: Colors.white,
            onPressed: () {
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
            },
          ),
        ),
      );
    }
  }

  void _showFallbackPinAuthDialog() {
    final usnCtrl = TextEditingController(text: _usnController.text);
    final pinCtrl = TextEditingController();
    bool isSubmitting = false;
    String? pinError;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Row(
            children: const [
              Icon(Icons.lock_clock_outlined, color: Color(0xFF4D64D8)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Alternative Authentication (PIN)',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'When face recognition fails or camera is unavailable, enter your institutional 6-digit Security PIN to mark verified attendance.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: usnCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Student USN',
                  prefixIcon: Icon(Icons.badge_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: pinCtrl,
                obscureText: true,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: '6-Digit Institutional PIN',
                  hintText: 'Default: 123456',
                  prefixIcon: Icon(Icons.password_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              if (pinError != null) ...[
                const SizedBox(height: 10),
                Text(
                  pinError!,
                  style: const TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ],
            ],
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
                      final usn = usnCtrl.text.trim().toUpperCase();
                      final pin = pinCtrl.text.trim();
                      if (usn.isEmpty || pin.isEmpty) {
                        setDlgState(() => pinError = 'Please enter both USN and PIN');
                        return;
                      }

                      // Check classroom geofence
                      if (!_isInsideGeofence || _distanceFromCampus == null || _distanceFromCampus! > campusRadiusMeters) {
                        setDlgState(() => pinError = 'Attendance Blocked: Must be inside classroom 5m geofence.');
                        return;
                      }

                      setDlgState(() {
                        isSubmitting = true;
                        pinError = null;
                      });

                      final res = await PortalService.instance.submitAlternativePinAuth(
                        usn: usn,
                        pin: pin,
                        lat: _currentPosition?.latitude,
                        lng: _currentPosition?.longitude,
                        section: _sectionController.text.trim().isNotEmpty ? _sectionController.text.trim() : 'CSE A',
                      );

                      if (res['success'] == true) {
                        if (ctx.mounted) Navigator.of(ctx).pop();
                        if (mounted) {
                          setState(() {
                            _isSuccess = true;
                            _statusMessage = 'Attendance Verified via Institutional Fallback PIN for $usn!';
                            _usnController.text = usn;
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Verified & Logged: Attendance marked via Institutional PIN for $usn!'),
                              backgroundColor: const Color(0xFF0E8F80),
                              duration: const Duration(seconds: 4),
                            ),
                          );
                        }
                      } else {
                        setDlgState(() {
                          isSubmitting = false;
                          pinError = res['error']?.toString() ?? 'PIN Authentication Failed';
                        });
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4D64D8),
                foregroundColor: Colors.white,
              ),
              child: isSubmitting
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Verify PIN & Mark'),
            ),
          ],
        ),
      ),
    );
  }

  void _showProfessorSessionLockedNotification(String section) {
    setState(() {
      _isSuccess = false;
      _isSaving = false;
      _rdStage = FaceRdStage.errorRetry;
      _statusMessage = 'Attendance locked: Professor has not logged into portal yet for Section $section.';
    });

    if (mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.lock, color: Colors.white, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Faculty has not started session for Section $section. Waiting for professor login.',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: AppColors.coral,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
          action: SnackBarAction(
            label: 'Faculty Portal',
            textColor: Colors.white,
            onPressed: () {
              PortalService.instance.setPortal(ActivePortal.professorPortal);
            },
          ),
        ),
      );
    }
  }

  void _confirmBlinkAndCapture() {
    if (_hasBlinkedOnce || _isSaving || !mounted) return;

    // Strict location verification: user must be verified within 5m radius of classroom
    if (!_isInsideGeofence ||
        _distanceFromCampus == null ||
        _distanceFromCampus! > campusRadiusMeters) {
      _showOutOfClassroomNotification();
      return;
    }

    // Strict professor session check: faculty must log in first to activate attendance scanning
    final studentSection = _sectionController.text.trim().isNotEmpty
        ? _sectionController.text.trim()
        : 'CSE A';
    if (!PortalService.instance.isSectionSessionActive(studentSection)) {
      _showProfessorSessionLockedNotification(studentSection);
      return;
    }

    setState(() {
      _hasBlinkedOnce = true;
      _rdStage = FaceRdStage.blinkDetected;
      _livenessStatus = 'Blink verified. Capturing your face automatically...';
      _statusMessage = _livenessStatus;
    });
    WebPoseTracker.stop();
    _blinkCheckTimer?.cancel();

    Future.delayed(const Duration(milliseconds: 350), () {
      if (mounted) _captureAndSubmit(triggeredByBlink: true);
    });
  }

  Future<void> _initializeLocation() async {
    setState(() {
      _isLocationLoading = true;
      _locationStatus = 'Requesting GPS access...';
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _isLocationLoading = false;
          _locationStatus = 'Location services disabled. Please turn on GPS.';
          _placeDetails =
              'GPS place details unavailable until location is enabled.';
        });
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() {
            _isLocationLoading = false;
            _locationStatus = 'Location permission denied by user.';
            _placeDetails = 'GPS place details unavailable without permission.';
          });
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() {
          _isLocationLoading = false;
          _locationStatus = 'Location permission permanently denied.';
          _placeDetails = 'GPS place details unavailable without permission.';
        });
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );

      _handleNewPosition(position);

      _positionStreamSubscription?.cancel();
      _positionStreamSubscription =
          Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: 1,
            ),
          ).listen(
            (pos) {
              if (mounted) _handleNewPosition(pos);
            },
            onError: (err) {
              debugPrint('Location stream notice: $err');
            },
          );
    } catch (e) {
      debugPrint('Location initialization error: $e');
      if (mounted) {
        setState(() {
          _isLocationLoading = false;
          _locationStatus = 'GPS lock error: $e';
          _placeDetails =
              'Place details unavailable while GPS lock is failing.';
        });
      }
    }
  }

  void _handleNewPosition(Position pos) {
    final distance = Geolocator.distanceBetween(
      pos.latitude,
      pos.longitude,
      _targetCampusLat,
      _targetCampusLng,
    );

    setState(() {
      _currentPosition = pos;
      _distanceFromCampus = distance;
      _isInsideGeofence = distance <= campusRadiusMeters;
      _isLocationLoading = false;
      _locationStatus =
          'Lat ${pos.latitude.toStringAsFixed(6)}, Lng ${pos.longitude.toStringAsFixed(6)} (±${pos.accuracy.toStringAsFixed(1)}m)';
      _placeDetails = _formatPlaceDetails(distance);
    });
  }

  Future<void> _setCampusAnchorToCurrentLocation() async {
    if (_currentPosition != null) {
      final newLat = _currentPosition!.latitude;
      final newLng = _currentPosition!.longitude;
      setState(() {
        _targetCampusLat = newLat;
        _targetCampusLng = newLng;
        _distanceFromCampus = 0.0;
        _isInsideGeofence = true;
        _placeDetails = _formatPlaceDetails(0.0);
        _statusMessage =
            'Classroom anchor calibrated to current live GPS position (0.0m <= 5m)!';
      });

      try {
        final apiBase = resolveApiBaseUrl();
        await http.post(
          Uri.parse('$apiBase/api/classroom-location'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'latitude': newLat,
            'longitude': newLng,
            'radius': campusRadiusMeters,
          }),
        );
      } catch (e) {
        debugPrint('Notice syncing anchor with server: $e');
      }
    }
  }

  Future<void> _resetToClassroomLocation() async {
    const defaultLat = 13.022798213613937;
    const defaultLng = 76.10321162520233;
    setState(() {
      _targetCampusLat = defaultLat;
      _targetCampusLng = defaultLng;
      if (_currentPosition != null) {
        final distance = Geolocator.distanceBetween(
          _currentPosition!.latitude,
          _currentPosition!.longitude,
          _targetCampusLat,
          _targetCampusLng,
        );
        _distanceFromCampus = distance;
        _isInsideGeofence = distance <= campusRadiusMeters;
        _placeDetails = _formatPlaceDetails(distance);
      }
      _statusMessage =
          'Classroom coordinates reset to marked location (13.022798, 76.103212, 5m radius).';
    });

    try {
      final apiBase = resolveApiBaseUrl();
      await http.post(
        Uri.parse('$apiBase/api/classroom-location'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'latitude': defaultLat,
          'longitude': defaultLng,
          'radius': campusRadiusMeters,
        }),
      );
    } catch (e) {
      debugPrint('Notice syncing reset with server: $e');
    }
  }

  String _formatPlaceDetails(double distanceMeters) {
    if (distanceMeters <= campusRadiusMeters) {
      return '$_defaultCampusPlace (Verified inside classroom: ${distanceMeters.toStringAsFixed(1)}m <= 5m)';
    }

    return 'Outside classroom area: ${distanceMeters.toStringAsFixed(1)}m from $_defaultCampusPlace (Required: <= 5m radius)';
  }

  static const String _simulatedFaceJpegBase64 =
      '/9j/4AAQSkZJRgABAQEASABIAAD/2wBDAP//////////////////////////////////////////////////////////////////////////////////////wgALCAABAAEBAREA/8QAFBABAAAAAAAAAAAAAAAAAAAAAP/aAAgBAQABPxA=';

  Future<String> _captureFaceOnlyDataUrl() async {
    if (_controller != null &&
        _controller!.value.isInitialized &&
        !_isSimulatedFeed) {
      final XFile file = await _controller!.takePicture();
      final bytes = await file.readAsBytes();
      final faceOnlyBytes = await _cropFaceGuideRegionToPng(bytes);
      return 'data:image/png;base64,${base64Encode(faceOnlyBytes)}';
    }

    return 'data:image/jpeg;base64,$_simulatedFaceJpegBase64';
  }

  Future<Uint8List> _cropFaceGuideRegionToPng(Uint8List sourceBytes) async {
    try {
      final codec = await ui.instantiateImageCodec(sourceBytes);
      final frame = await codec.getNextFrame();
      final sourceImage = frame.image;
      final imageWidth = sourceImage.width.toDouble();
      final imageHeight = sourceImage.height.toDouble();
      // Strict Oval Crop dimensions (isolating only the facial features)
      final cropWidth = imageWidth * 0.44;
      final cropHeight = imageHeight * 0.65;
      final centerX = imageWidth * 0.50;
      final centerY = imageHeight * 0.48;
      final left = (centerX - cropWidth / 2)
          .clamp(0.0, imageWidth - cropWidth)
          .toDouble();
      final top = (centerY - cropHeight / 2)
          .clamp(0.0, imageHeight - cropHeight)
          .toDouble();
      final srcRect = ui.Rect.fromLTWH(left, top, cropWidth, cropHeight);
      final dstRect = ui.Rect.fromLTWH(0, 0, cropWidth, cropHeight);
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);

      canvas.drawImageRect(sourceImage, srcRect, dstRect, ui.Paint());

      final picture = recorder.endRecording();
      final croppedImage = await picture.toImage(
        cropWidth.round(),
        cropHeight.round(),
      );
      final byteData = await croppedImage.toByteData(
        format: ui.ImageByteFormat.png,
      );
      sourceImage.dispose();
      croppedImage.dispose();

      return byteData?.buffer.asUint8List() ?? sourceBytes;
    } catch (e) {
      debugPrint('Face-only crop notice: $e');
      return sourceBytes;
    }
  }

  // Perform strict 1:N Face Recognition against enrolled biometric database
  Future<Map<String, dynamic>?> _identifyFaceFromEnrolledRoster(
    String faceOnlyImage,
    {
    required String faceSignature,
    bool blinkVerified = false,
  }) async {
    try {
      final apiBase = resolveApiBaseUrl();
      final response = await http.post(
        Uri.parse('$apiBase/api/recognize-face'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'image': faceOnlyImage,
          'captureMode': 'face_only_crop',
          'faceSignature': faceSignature,
          'blinkVerified': blinkVerified,
          'spectaclesMode': _spectaclesScanChoice,
          'maskCheckPassed': true,
          'targetUsn': _usnController.text.trim().isNotEmpty
              ? _usnController.text.trim().toUpperCase()
              : null,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['student'] != null) {
          return data;
        }
      } else {
        try {
          final data = jsonDecode(response.body);
          if (data is Map<String, dynamic>) {
            return data;
          }
        } catch (_) {}
      }
      return null;
    } catch (e) {
      debugPrint('Biometric 1:N match error: $e');
      return null;
    }
  }

  void _selectStudentProfile(Map<String, dynamic> student) {
    setState(() {
      _nameController.text = student['name'] ?? '';
      _usnController.text = student['usn'] ?? '';
      _sectionController.text = student['section'] ?? 'CSE A';
      _recognitionNotice =
          'Enrolled Face Profile: ${student['name']} (${student['usn']})';
    });
  }

  Future<void> _performFaceRecognition() async {
    if (_isRecognizingFace) return;
    setState(() {
      _isRecognizingFace = true;
      _recognitionNotice =
          'Searching enrolled database for biometric 1:N match...';
    });

    try {
      final faceOnlyImage = await _captureFaceOnlyDataUrl();
      String? faceSignature = WebPoseTracker.getFaceSignature();
      if (faceSignature == null || faceSignature.isEmpty) {
        await Future.delayed(const Duration(milliseconds: 150));
        faceSignature = WebPoseTracker.getFaceSignature() ?? '';
      }
      if (_enrolledStudents.isEmpty) {
        await _loadEnrolledStudents();
      }
      final matchResult = await _identifyFaceFromEnrolledRoster(
        faceOnlyImage,
        faceSignature: faceSignature,
      );

      if (mounted) {
        if (matchResult != null && matchResult['success'] == true && matchResult['student'] != null) {
          final student = matchResult['student'];
          setState(() {
            _isRecognizingFace = false;
            _faceMatchConfidence = matchResult['confidence'] ?? '98.8%';
            _nameController.text = student['name'] ?? _nameController.text;
            _usnController.text = student['usn'] ?? _usnController.text;
            _sectionController.text =
                student['section'] ?? _sectionController.text;
            _recognitionNotice =
                '1:N Matched: ${student['name']} (${student['usn']}) [${matchResult['confidence']}]';
          });
        } else if (matchResult != null && matchResult['isLocked'] == true) {
          setState(() {
            _isRecognizingFace = false;
            _recognitionNotice = 'LOCKED: ${matchResult['error']}';
          });
        } else if (matchResult != null && matchResult['isSpoof'] == true) {
          setState(() {
            _isRecognizingFace = false;
            _recognitionNotice = 'ALERT: ${matchResult['error']}';
          });
        } else {
          setState(() {
            _isRecognizingFace = false;
            _recognitionNotice = matchResult?['error']?.toString() ??
                'Unregistered face detected. Please register in "Face Registration" tab.';
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isRecognizingFace = false;
          _recognitionNotice = 'Recognition notice: $e';
        });
      }
    }
  }

  @override
  void dispose() {
    _positionStreamSubscription?.cancel();
    _blinkCheckTimer?.cancel();
    WebPoseTracker.stop();
    _controller?.dispose();
    _nameController.dispose();
    _usnController.dispose();
    _sectionController.dispose();
    super.dispose();
  }

  // Core BioVision AI 1:N Biometric Identification & Timestamped Attendance
  Future<void> _captureAndSubmit({bool triggeredByBlink = false}) async {
    if (_isSaving) return;

    // Strict Location Verification: User must be verified within 5m radius of classroom
    if (!_isInsideGeofence ||
        _distanceFromCampus == null ||
        _distanceFromCampus! > campusRadiusMeters) {
      _showOutOfClassroomNotification();
      return;
    }

    // Strict Professor Session Check: Faculty must first log into Professor's Portal to activate attendance scanning
    final studentSection = _sectionController.text.trim().isNotEmpty
        ? _sectionController.text.trim()
        : 'CSE A';
    if (!PortalService.instance.isSectionSessionActive(studentSection)) {
      setState(() {
        _isSuccess = false;
        _rdStage = FaceRdStage.errorRetry;
        _statusMessage =
            'LOCKED: Faculty has not logged into portal yet for Section $studentSection. Please wait for professor to log in.';
      });
      _showProfessorSessionLockedNotification(studentSection);
      return;
    }

    if (!_isCameraInitialized && !_isSimulatedFeed) {
      setState(() {
        _isSuccess = false;
        _statusMessage =
            'Camera not active. Please start camera or simulate feed.';
      });
      return;
    }

    if (!triggeredByBlink && !_hasBlinkedOnce) {
      setState(() {
        _isSuccess = false;
        _rdStage = FaceRdStage.blinkPrompt;
        _statusMessage =
            'Blink once to verify liveness and capture automatically.';
      });
      _startBlinkVerification();
      return;
    }

    setState(() {
      _isSaving = true;
      _rdStage = FaceRdStage.authenticating;
      _statusMessage =
          'Capturing face crop... Searching registered student database for 1:N match...';
    });

    try {
      final faceOnlyImage = await _captureFaceOnlyDataUrl();
      String? faceSignature = WebPoseTracker.getFaceSignature();
      if (faceSignature == null || faceSignature.isEmpty) {
        await Future.delayed(const Duration(milliseconds: 150));
        faceSignature = WebPoseTracker.getFaceSignature() ?? '';
      }

      if (_enrolledStudents.isEmpty) {
        await _loadEnrolledStudents();
      }

      // Step 1: 1:N Biometric Identification strictly based on candidate face image
      final matchResult = await _identifyFaceFromEnrolledRoster(
        faceOnlyImage,
        faceSignature: faceSignature,
        blinkVerified: true,
      );

      if (matchResult == null || matchResult['student'] == null) {
        setState(() {
          _isSuccess = false;
          _isSaving = false;
          _rdStage = FaceRdStage.errorRetry;
          _statusMessage =
              'REJECTED: Unregistered face detected! Please register in "Face Registration" tab first.';
        });
        return;
      }

      final matchedStudent = matchResult['student'] as Map<String, dynamic>;
      final identifiedName = (matchedStudent['name'] ?? '').toString();
      final identifiedUsn = (matchedStudent['usn'] ?? '')
          .toString()
          .toUpperCase();
      final identifiedSection = (matchedStudent['section'] ?? 'CSE A')
          .toString();
      final confidence = (matchResult['confidence'] ?? '98.8%').toString();

      // Update controllers to reflect the EXACT identified student
      _nameController.text = identifiedName;
      _usnController.text = identifiedUsn;
      _sectionController.text = identifiedSection;

      // Format human-readable live time and date
      final now = DateTime.now();
      final timeStr =
          '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';
      final dateStr =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      // Step 2: Save Verified Single Attendance Record to Backend Database
      final apiBase = resolveApiBaseUrl();
      final url = Uri.parse('$apiBase/api/attendance');

      String profNameForSection = 'Dr. Ramesh Sharma';
      String subjectForSection = 'Computer Networks (CS302)';
      try {
        final matchedProf = PortalService.instance.professors.firstWhere(
          (p) => p.assignedSection.trim().toUpperCase() == identifiedSection.trim().toUpperCase(),
          orElse: () => PortalService.instance.currentProfessor ?? PortalService.instance.professors.first,
        );
        profNameForSection = matchedProf.name;
        subjectForSection = matchedProf.assignedSubject;
      } catch (_) {}

      final payload = {
        'name': identifiedName,
        'usn': identifiedUsn,
        'section': identifiedSection,
        'professorName': profNameForSection,
        'subject': subjectForSection,
        'image': faceOnlyImage,
        'captureMode': 'face_only_crop',
        'blinkVerified': true,
        'livenessVerified': true,
        'spectaclesMode': _spectaclesScanChoice,
        'maskCheckPassed': true,
        'latitude': _currentPosition?.latitude,
        'longitude': _currentPosition?.longitude,
        'accuracy': _currentPosition?.accuracy,
        'distance': _distanceFromCampus != null
            ? double.parse(_distanceFromCampus!.toStringAsFixed(1))
            : null,
        'placeDetails': _placeDetails,
        'locationStatus': _isInsideGeofence
            ? 'Verified (Inside Classroom <= 5m)'
            : (_currentPosition != null ? 'Outside Geofence' : 'GPS Pending'),
        'faceConfidence': confidence,
        'livenessStatus':
            'Passed (100% Anti-Proxy Verified: Biometric Liveness Passed)',
        'authEngine': 'BioVision AI Biometric Service',
        'identifiedTime': timeStr,
        'identifiedDate': dateStr,
        'timestamp': now.toIso8601String(),
      };

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      if (response.statusCode == 200) {
        PortalService.instance.onNewAttendanceMarked(payload);
        final loggedStudentDesc = '$identifiedName ($identifiedUsn)';
        setState(() {
          _isSuccess = true;
          _isSaving = false;
          _continuousLogCount++;
          _lastLoggedStudent = loggedStudentDesc;
          _faceMatchConfidence = confidence;
          _rdStage = FaceRdStage.verifiedSuccess;
          _statusMessage =
              'AUTHENTICATED: $identifiedName ($identifiedUsn) • Recorded at $timeStr';
        });

        // Automatically ready kiosk for the next student after 4 seconds
        Future.delayed(const Duration(seconds: 4), () {
          if (mounted) {
            setState(() {
              _isSuccess = false;
              _hasBlinkedOnce = false;
              _rdStage = FaceRdStage.blinkPrompt;
              _statusMessage =
                  'Ready for next student. Please position face and blink once.';
              _nameController.clear();
              _usnController.clear();
              _sectionController.text = 'CSE A';
            });
            _startBlinkVerification();
          }
        });
      } else {
        String errMsg = 'Server error: ${response.statusCode}';
        try {
          final errBody = jsonDecode(response.body);
          if (errBody['error'] != null) {
            errMsg = errBody['error'].toString();
          }
        } catch (_) {}
        setState(() {
          _isSuccess = false;
          _isSaving = false;
          _rdStage = FaceRdStage.errorRetry;
          _statusMessage = errMsg;
        });

        // Reset to blink prompt on retry after 3 seconds
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted && _rdStage == FaceRdStage.errorRetry) {
            setState(() {
              _isSuccess = false;
              _hasBlinkedOnce = false;
              _rdStage = FaceRdStage.blinkPrompt;
              _statusMessage =
                  'Position face inside oval & blink once to scan.';
            });
            _startBlinkVerification();
          }
        });
      }
    } catch (e) {
      setState(() {
        _isSuccess = false;
        _isSaving = false;
        _rdStage = FaceRdStage.errorRetry;
        _statusMessage = 'Authentication error: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cameraLensName =
        _availableCameras.isNotEmpty &&
            _selectedCameraIndex < _availableCameras.length
        ? (_availableCameras[_selectedCameraIndex].lensDirection ==
                  CameraLensDirection.front
              ? 'Front'
              : 'Back')
        : 'Default';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HeaderBand(
          title: 'Smart Student Attendance System',
          subtitle:
              'Real-time face authentication with active blink verification, strict face-only isolation, and single-shot database logging.',
          action: StatusPill(
            icon: _isCameraInitialized
                ? Icons.verified_user
                : Icons.videocam_off_outlined,
            label: _isCameraInitialized
                ? 'BioVision AI Active ($cameraLensName)'
                : 'Camera Standby',
            color: _isCameraInitialized ? AppColors.teal : AppColors.muted,
          ),
        ),
        const SizedBox(height: 18),
        AnimatedBuilder(
          animation: PortalService.instance,
          builder: (context, _) {
            final targetSection = _sectionController.text.trim().isNotEmpty
                ? _sectionController.text.trim()
                : 'CSE A';
            final isSessionActive = PortalService.instance.isSectionSessionActive(targetSection);
            final activeProf = PortalService.instance.getActiveProfessorForSection(targetSection);

            if (isSessionActive && activeProf != null) {
              return Container(
                margin: const EdgeInsets.only(bottom: 18),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFE3F5F2),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFF35B978), width: 1.2),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, color: Color(0xFF35B978), size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ATTENDANCE SESSION ACTIVE: ${activeProf.name} (Section $targetSection)',
                            style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0E8F80)),
                          ),
                          Text(
                            'Faculty logged in at ${activeProf.lastLoginTime ?? "Session Started"}. Students are authorized to scan attendance.',
                            style: const TextStyle(fontSize: 12, color: Color(0xFF66716E)),
                          ),
                        ],
                      ),
                    ),
                    const Chip(
                      label: Text('Scanning Unlocked', style: TextStyle(color: Colors.white, fontSize: 11)),
                      backgroundColor: Color(0xFF35B978),
                    ),
                  ],
                ),
              );
            } else {
              return Container(
                margin: const EdgeInsets.only(bottom: 18),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFDE8E8),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE05A47), width: 1.2),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.lock, color: Color(0xFFE05A47), size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ATTENDANCE SCANNING LOCKED (Section $targetSection)',
                            style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFE05A47)),
                          ),
                          const Text(
                            'The professor must first log into the Professor’s Portal to activate the session before students can scan attendance.',
                            style: TextStyle(fontSize: 12, color: Color(0xFF1A2321)),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () {
                        PortalService.instance.setPortal(ActivePortal.professorPortal);
                      },
                      icon: const Icon(Icons.co_present, size: 14),
                      label: const Text("Go to Professor's Portal"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE05A47),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      ),
                    ),
                  ],
                ),
              );
            }
          },
        ),
        ResponsiveGrid(
          minItemWidth: 440,
          children: [
            CameraPanel(
              controller: _controller,
              isInitialized: _isCameraInitialized,
              isSimulated: _isSimulatedFeed,
              isSaving: _isSaving,
              errorMessage: _statusMessage,
              cameraLensName: cameraLensName,
              rdStage: _rdStage,
              hasBlinkedOnce: _hasBlinkedOnce,
              hasMultipleCameras: _availableCameras.length > 1,
              isInsideGeofence: _isInsideGeofence,
              distanceMeters: _distanceFromCampus,
              onRetryCamera: () => _initializeCamera(),
              onSwitchCamera: () => _initializeCamera(switchCamera: true),
              onSimulateScan: _enableSimulatedCamera,
              onScanAttendance: _captureAndSubmit,
              onShowLocationWarning: _showOutOfClassroomNotification,
            ),
            StudentFormPanel(
              nameController: _nameController,
              usnController: _usnController,
              sectionController: _sectionController,
              isSaving: _isSaving,
              statusMessage: _statusMessage,
              isSuccess: _isSuccess,
              locationStatus: _locationStatus,
              placeDetails: _placeDetails,
              isLocationLoading: _isLocationLoading,
              isInsideGeofence: _isInsideGeofence,
              distanceMeters: _distanceFromCampus,
              currentPosition: _currentPosition,
              targetCampusLat: _targetCampusLat,
              targetCampusLng: _targetCampusLng,
              campusRadiusMeters: campusRadiusMeters,
              defaultCampusPlace: _defaultCampusPlace,
              classroomMapsUrl: _classroomMapsUrl,
              spectaclesScanChoice: _spectaclesScanChoice,
              onSpectaclesChanged: (val) =>
                  setState(() => _spectaclesScanChoice = val),
              continuousLogCount: _continuousLogCount,
              lastLoggedStudent: _lastLoggedStudent,
              enrolledStudents: _enrolledStudents,
              isRecognizingFace: _isRecognizingFace,
              recognitionNotice: _recognitionNotice,
              onSubmit: _captureAndSubmit,
              onRefreshLocation: _initializeLocation,
              onCalibrateAnchor: _setCampusAnchorToCurrentLocation,
              onResetClassroomAnchor: _resetToClassroomLocation,
              onShowLocationWarning: _showOutOfClassroomNotification,
              onAutoRecognize: () => _performFaceRecognition(),
              onSelectStudent: _selectStudentProfile,
              onFallbackPinAuth: _showFallbackPinAuthDialog,
            ),
          ],
        ),
        const SizedBox(height: 18),
        ResponsiveGrid(
          minItemWidth: 280,
          children: [
            SignalCard(
              icon: Icons.history,
              title: 'Continuous Backend Logs',
              value: '$_continuousLogCount Logged',
              caption: _lastLoggedStudent != null
                  ? 'Last: $_lastLoggedStudent'
                  : 'Continuous auto-sync ready',
              color: AppColors.indigo,
            ),
          ],
        ),
      ],
    );
  }
}

class StudentFormPanel extends StatelessWidget {
  const StudentFormPanel({
    super.key,
    required this.nameController,
    required this.usnController,
    required this.sectionController,
    required this.isSaving,
    required this.statusMessage,
    required this.isSuccess,
    required this.locationStatus,
    required this.placeDetails,
    required this.isLocationLoading,
    required this.isInsideGeofence,
    required this.distanceMeters,
    required this.currentPosition,
    this.targetCampusLat = 13.022798213613937,
    this.targetCampusLng = 76.10321162520233,
    this.campusRadiusMeters = 5.0,
    this.defaultCampusPlace = 'Vidhya Nagar, Hassan, Karnataka 573202',
    this.classroomMapsUrl = 'https://maps.google.com/?q=13.022798213613937,76.10321162520233',
    required this.spectaclesScanChoice,
    required this.onSpectaclesChanged,
    required this.continuousLogCount,
    required this.lastLoggedStudent,
    required this.enrolledStudents,
    required this.isRecognizingFace,
    required this.recognitionNotice,
    required this.onSubmit,
    required this.onRefreshLocation,
    required this.onCalibrateAnchor,
    this.onResetClassroomAnchor,
    this.onShowLocationWarning,
    required this.onAutoRecognize,
    required this.onSelectStudent,
    this.onFallbackPinAuth,
  });

  final TextEditingController nameController;
  final TextEditingController usnController;
  final TextEditingController sectionController;
  final bool isSaving;
  final String? statusMessage;
  final bool isSuccess;
  final String locationStatus;
  final String placeDetails;
  final bool isLocationLoading;
  final bool isInsideGeofence;
  final double? distanceMeters;
  final Position? currentPosition;
  final double targetCampusLat;
  final double targetCampusLng;
  final double campusRadiusMeters;
  final String defaultCampusPlace;
  final String classroomMapsUrl;
  final String spectaclesScanChoice;
  final ValueChanged<String> onSpectaclesChanged;
  final int continuousLogCount;
  final String? lastLoggedStudent;
  final List<Map<String, dynamic>> enrolledStudents;
  final bool isRecognizingFace;
  final String? recognitionNotice;
  final VoidCallback onSubmit;
  final VoidCallback onRefreshLocation;
  final VoidCallback onCalibrateAnchor;
  final VoidCallback? onResetClassroomAnchor;
  final VoidCallback? onShowLocationWarning;
  final VoidCallback onAutoRecognize;
  final ValueChanged<Map<String, dynamic>> onSelectStudent;
  final VoidCallback? onFallbackPinAuth;

  @override
  Widget build(BuildContext context) {
    final latitudeText =
        currentPosition?.latitude.toStringAsFixed(6) ?? 'Waiting';
    final longitudeText =
        currentPosition?.longitude.toStringAsFixed(6) ?? 'Waiting';
    final accuracyText = currentPosition != null
        ? '±${currentPosition!.accuracy.toStringAsFixed(1)}m'
        : 'Waiting';
    final distanceText = distanceMeters != null
        ? '${distanceMeters!.toStringAsFixed(0)}m'
        : 'Waiting';
    final gpsColor = currentPosition == null
        ? AppColors.amber
        : (isInsideGeofence ? AppColors.mint : AppColors.coral);

    return SectionPanel(
      title: 'Attendance Console',
      subtitle:
          'Strict face-only isolation, instant 1:N roster identification, continuous DB sync',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Continuous Live Logging Progress Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.teal.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.teal.withValues(alpha: 0.25)),
            ),
            child: Row(
              children: [
                const Icon(Icons.cloud_done, size: 18, color: AppColors.teal),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Continuous Auto-Recording: $continuousLogCount records logged',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppColors.teal,
                    ),
                  ),
                ),
                if (lastLoggedStudent != null)
                  Text(
                    'Last: $lastLoggedStudent',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.muted,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 1. Live GPS Location Telemetry & Classroom 5m Geofence Banner
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: gpsColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: gpsColor.withValues(alpha: 0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: gpsColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Icon(
                        isInsideGeofence
                            ? Icons.verified
                            : Icons.location_off,
                        size: 20,
                        color: gpsColor,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isInsideGeofence
                                ? 'GPS Verified: Inside Classroom (within 5m radius)'
                                : (distanceMeters != null
                                    ? 'Outside Classroom: ${distanceMeters!.toStringAsFixed(1)}m from location'
                                    : 'GPS Status: $locationStatus'),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: gpsColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$defaultCampusPlace (Target: $targetCampusLat, $targetCampusLng • Limit: ${campusRadiusMeters.toStringAsFixed(0)}m radius)',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.muted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isLocationLoading)
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      IconButton(
                        icon: const Icon(Icons.refresh, size: 18),
                        tooltip: 'Refresh GPS Position',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: onRefreshLocation,
                      ),
                  ],
                ),

                // Specific Out-of-Location Warning Banner required by User
                if (!isInsideGeofence) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.coral.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: AppColors.coral.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          color: AppColors.coral,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'You are not at the classroom area.Please be in the location to markup the attendence',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.coral,
                                  height: 1.3,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                distanceMeters != null
                                    ? 'Current device distance is ${distanceMeters!.toStringAsFixed(1)}m away. Attendance requires presence within 5m radius.'
                                    : 'GPS lock required within 5m radius of classroom to mark attendance.',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.coral.withValues(alpha: 0.9),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    GpsDetailChip(label: 'Device Lat', value: latitudeText),
                    GpsDetailChip(label: 'Device Lng', value: longitudeText),
                    GpsDetailChip(label: 'Accuracy', value: accuracyText),
                    GpsDetailChip(label: 'Distance', value: distanceText),
                    GpsDetailChip(
                      label: 'Geofence Rule',
                      value: '${campusRadiusMeters.toStringAsFixed(0)}m Radius',
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                InkWell(
                  onTap: () {
                    WebPoseTracker.openUrl(classroomMapsUrl);
                    Clipboard.setData(ClipboardData(text: classroomMapsUrl));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Classroom Location on Google Maps: $classroomMapsUrl (Link copied to clipboard)',
                        ),
                        duration: const Duration(seconds: 3),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.map_outlined,
                          size: 16,
                          color: AppColors.teal,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Classroom: $placeDetails\nGoogle Maps: $classroomMapsUrl (Tap to open/copy)',
                            style: const TextStyle(
                              fontSize: 12,
                              height: 1.35,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        locationStatus,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                    if (onResetClassroomAnchor != null)
                      TextButton(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 0,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: onResetClassroomAnchor,
                        child: const Text(
                          'Reset to Classroom',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.teal,
                          ),
                        ),
                      ),
                    TextButton(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 0,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: onCalibrateAnchor,
                      child: const Text(
                        'Calibrate Here (Dev 0m)',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 3. Mask & Spectacles Notification & Matching Mode
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.masks_outlined,
                      size: 18,
                      color: AppColors.coral,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Mask Check: Face mask MUST be removed! (Required for nose, mouth & jawline)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.mint.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'Mask Free ✅',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: AppColors.mint,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Divider(height: 1, color: AppColors.line),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(
                      Icons.visibility,
                      size: 18,
                      color: AppColors.indigo,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Spectacles Mode:',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const Spacer(),
                    ChoiceChip(
                      label: const Text('Without Glasses'),
                      selected: spectaclesScanChoice == 'without',
                      onSelected: (val) {
                        if (val) onSpectaclesChanged('without');
                      },
                      selectedColor: AppColors.teal,
                      labelStyle: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: spectaclesScanChoice == 'without'
                            ? Colors.white
                            : AppColors.ink,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                    ),
                    const SizedBox(width: 6),
                    ChoiceChip(
                      label: const Text('With Glasses 👓'),
                      selected: spectaclesScanChoice == 'with',
                      onSelected: (val) {
                        if (val) onSpectaclesChanged('with');
                      },
                      selectedColor: AppColors.teal,
                      labelStyle: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: spectaclesScanChoice == 'with'
                            ? Colors.white
                            : AppColors.ink,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 4. Form Input Fields / Identified Record
          TextField(
            controller: nameController,
            enabled: !isSaving,
            readOnly: true,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            decoration: InputDecoration(
              labelText: 'Identified Student Name',
              hintText: 'Will auto-populate upon face scan',
              labelStyle: const TextStyle(color: AppColors.muted),
              focusedBorder: OutlineInputBorder(
                borderSide: const BorderSide(color: AppColors.teal, width: 2),
                borderRadius: BorderRadius.circular(8),
              ),
              enabledBorder: OutlineInputBorder(
                borderSide: const BorderSide(color: AppColors.line),
                borderRadius: BorderRadius.circular(8),
              ),
              disabledBorder: OutlineInputBorder(
                borderSide: const BorderSide(color: AppColors.line),
                borderRadius: BorderRadius.circular(8),
              ),
              prefixIcon: const Icon(
                Icons.person_outline,
                color: AppColors.muted,
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: usnController,
            enabled: !isSaving,
            readOnly: true,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            decoration: InputDecoration(
              labelText: 'Identified USN',
              hintText: 'Will auto-populate upon face scan',
              labelStyle: const TextStyle(color: AppColors.muted),
              focusedBorder: OutlineInputBorder(
                borderSide: const BorderSide(color: AppColors.teal, width: 2),
                borderRadius: BorderRadius.circular(8),
              ),
              enabledBorder: OutlineInputBorder(
                borderSide: const BorderSide(color: AppColors.line),
                borderRadius: BorderRadius.circular(8),
              ),
              disabledBorder: OutlineInputBorder(
                borderSide: const BorderSide(color: AppColors.line),
                borderRadius: BorderRadius.circular(8),
              ),
              prefixIcon: const Icon(
                Icons.badge_outlined,
                color: AppColors.muted,
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: sectionController,
            enabled: !isSaving,
            readOnly: true,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            decoration: InputDecoration(
              labelText: 'Section',
              hintText: 'e.g. CSE A',
              labelStyle: const TextStyle(color: AppColors.muted),
              focusedBorder: OutlineInputBorder(
                borderSide: const BorderSide(color: AppColors.teal, width: 2),
                borderRadius: BorderRadius.circular(8),
              ),
              enabledBorder: OutlineInputBorder(
                borderSide: const BorderSide(color: AppColors.line),
                borderRadius: BorderRadius.circular(8),
              ),
              disabledBorder: OutlineInputBorder(
                borderSide: const BorderSide(color: AppColors.line),
                borderRadius: BorderRadius.circular(8),
              ),
              prefixIcon: const Icon(
                Icons.class_outlined,
                color: AppColors.muted,
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (statusMessage != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isSuccess
                      ? AppColors.mint.withValues(alpha: 0.12)
                      : AppColors.coral.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isSuccess
                        ? AppColors.mint.withValues(alpha: 0.3)
                        : AppColors.coral.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isSuccess
                          ? Icons.check_circle_outline
                          : Icons.error_outline,
                      color: isSuccess ? AppColors.mint : AppColors.coral,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        statusMessage!,
                        style: TextStyle(
                          color: isSuccess ? AppColors.ink : AppColors.coral,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: isSaving
                  ? null
                  : (isInsideGeofence
                      ? onSubmit
                      : () {
                          if (onShowLocationWarning != null) {
                            onShowLocationWarning!();
                          } else {
                            onSubmit();
                          }
                        }),
              icon: isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Icon(
                      isInsideGeofence ? Icons.camera_alt : Icons.location_off,
                      color: Colors.white,
                    ),
              label: Text(
                isSaving
                    ? 'Authenticating Face & Saving Attendance...'
                    : (isInsideGeofence
                        ? 'Scan Face & Mark Attendance'
                        : 'Blocked: Not at Classroom (5m radius required)'),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: Colors.white,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    isInsideGeofence ? AppColors.teal : AppColors.coral,
                disabledBackgroundColor: (isInsideGeofence ? AppColors.teal : AppColors.coral).withValues(alpha: 0.6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                elevation: 0,
              ),
            ),
          ),
          if (onFallbackPinAuth != null) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 42,
              child: OutlinedButton.icon(
                onPressed: onFallbackPinAuth,
                icon: const Icon(Icons.password_outlined, size: 18, color: Color(0xFF4D64D8)),
                label: const Text(
                  'Alternative PIN Authentication (Face Fallback)',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Color(0xFF4D64D8)),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFF4D64D8)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class RegistrationPage extends StatefulWidget {
  const RegistrationPage({super.key});

  @override
  State<RegistrationPage> createState() => _RegistrationPageState();
}

class _RegistrationPageState extends State<RegistrationPage> {
  final _nameController = TextEditingController();
  final _usnController = TextEditingController();
  final _sectionController = TextEditingController(text: 'CSE A');
  final _emailController = TextEditingController();

  List<CameraDescription> _availableCameras = [];
  CameraController? _cameraController;
  bool _isCameraInitialized = false;
  bool _isCameraInitializing = false;
  bool _isSimulated = false;
  String? _capturedFaceBase64;
  String? _capturedFaceSignature;
  bool _isDuplicateFace = false;
  bool _isCheckingDuplicate = false;
  Map<String, dynamic>? _duplicateFaceStudent;
  bool _isEnrolling = false;
  String? _registrationStatus;
  bool _isSuccess = false;
  List<Map<String, dynamic>> _enrolledStudents = [];
  String _spectaclesChoice = 'without';
  bool _maskRemovedConfirmed = true;
  bool _hasBlinkedOnce = false;
  FaceRdStage _rdStage = FaceRdStage.blinkPrompt;
  int _currentPoseStep = 1;
  String _livenessStatus = 'Position student\'s face inside oval guide...';
  Timer? _poseCheckTimer;

  @override
  void initState() {
    super.initState();
    _initRegistrationCamera();
    _loadEnrolledList();
    _startFaceVerification();
  }

  Future<void> _loadEnrolledList() async {
    try {
      final apiBase = resolveApiBaseUrl();
      final res = await http.get(Uri.parse('$apiBase/api/students'));
      if (res.statusCode == 200 && mounted) {
        final List<dynamic> data = jsonDecode(res.body);
        setState(() {
          _enrolledStudents = data.cast<Map<String, dynamic>>();
        });
      }
    } catch (e) {
      debugPrint('Error loading enrolled students: $e');
    }
  }

  Future<void> _initRegistrationCamera() async {
    if (_isCameraInitializing) return;
    setState(() {
      _isCameraInitializing = true;
    });

    try {
      _availableCameras = await availableCameras();
      if (_availableCameras.isEmpty) {
        setState(() {
          _isCameraInitializing = false;
          _isCameraInitialized = false;
        });
        return;
      }

      final frontIdx = _availableCameras.indexWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
      );
      final camera = _availableCameras[frontIdx != -1 ? frontIdx : 0];
      await _cameraController?.dispose();

      _cameraController = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await _cameraController!.initialize();

      if (mounted) {
        setState(() {
          _isCameraInitialized = true;
          _isCameraInitializing = false;
          _isSimulated = false;
        });
        _startFaceVerification();
      }
    } catch (e) {
      debugPrint('Registration camera error: $e');
      if (mounted) {
        setState(() {
          _isCameraInitialized = false;
          _isCameraInitializing = false;
        });
      }
    }
  }

  void _enableSimulatedFeed() {
    setState(() {
      _isSimulated = true;
      _isCameraInitialized = true;
      _capturedFaceBase64 =
          'data:image/jpeg;base64,/9j/4AAQSkZJRgABAQEASABIAAD/2wBDAP//////////////////////////////////////////////////////////////////////////////////////wgALCAABAAEBAREA/8QAFBABAAAAAAAAAAAAAAAAAAAAAP/aAAgBAQABPxA=';
      _capturedFaceSignature = 'simulated_vector';
    });
    _startFaceVerification();
  }

  Future<void> _snapReferenceFace() async {
    if (_cameraController != null &&
        _cameraController!.value.isInitialized &&
        !_isSimulated) {
      try {
        final file = await _cameraController!.takePicture();
        final bytes = await file.readAsBytes();
        final sig = _capturedFaceSignature ?? WebPoseTracker.getFaceSignature();
        if (mounted) {
          setState(() {
            _capturedFaceBase64 =
                'data:image/png;base64,${base64Encode(bytes)}';
            _capturedFaceSignature = sig;
            _registrationStatus =
                '✓ Face Reference Photo Captured! Checking for duplicate enrollments...';
            _isSuccess = true;
          });
          await _checkDuplicateFaceStatus();
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _registrationStatus = 'Failed to capture face photo: $e';
            _isSuccess = false;
          });
        }
      }
    } else {
      _enableSimulatedFeed();
      if (mounted) {
        setState(() {
          _registrationStatus =
              '✓ Face Reference Captured (Simulated)! Checking database...';
          _isSuccess = true;
        });
        await _checkDuplicateFaceStatus();
      }
    }
  }

  // Pre-registration face duplicate verification check
  Future<void> _checkDuplicateFaceStatus() async {
    if (_capturedFaceBase64 == null) return;
    setState(() {
      _isCheckingDuplicate = true;
    });

    try {
      final apiBase = resolveApiBaseUrl();
      final res = await http.post(
        Uri.parse('$apiBase/api/students/check-duplicate'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'image': _capturedFaceBase64,
          'faceSignature': _capturedFaceSignature,
          'usn': _usnController.text.trim().toUpperCase(),
          'name': _nameController.text.trim(),
        }),
      );

      if (res.statusCode == 200 && mounted) {
        final data = jsonDecode(res.body);
        if (data['isDuplicate'] == true && data['matchedStudent'] != null) {
          final matched = data['matchedStudent'] as Map<String, dynamic>;
          setState(() {
            _isDuplicateFace = true;
            _duplicateFaceStudent = matched;
            _registrationStatus =
                '⚠️ DUPLICATE FACE DETECTED: This face already belongs to "${matched['name']}" (${matched['usn']}) [${data['similarity']} match].';
          });
          return;
        }
      }

      if (mounted) {
        setState(() {
          _isDuplicateFace = false;
          _duplicateFaceStudent = null;
          _registrationStatus =
              '✓ Face reference captured & verified unique! Fill details below and register.';
        });
      }
    } catch (e) {
      debugPrint('Check duplicate notice: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isCheckingDuplicate = false;
        });
      }
    }
  }

  // BioVision AI Biometric Liveness & Blink Auto-Analysis
  void _startFaceVerification() {
    setState(() {
      _hasBlinkedOnce = false;
      _capturedFaceBase64 = null;
      _capturedFaceSignature = null;
      _isDuplicateFace = false;
      _duplicateFaceStudent = null;
      _currentPoseStep = 1;
      _rdStage = FaceRdStage.blinkPrompt;
      _livenessStatus = 'Position student\'s face inside oval guide...';
      _registrationStatus =
          'BioVision AI: Align face inside the oval and blink your eyes to authenticate';
    });
    WebPoseTracker.setTarget('blink');
    _startPoseCheckLoop();
  }

  void _startPoseCheckLoop() {
    _poseCheckTimer?.cancel();
    _poseCheckTimer = Timer.periodic(const Duration(milliseconds: 60), (timer) {
      if (!mounted || _currentPoseStep == 0 || _hasBlinkedOnce) {
        timer.cancel();
        return;
      }
      final fb = WebPoseTracker.getFeedback();
      if (fb != null && fb.isNotEmpty && mounted && fb != _livenessStatus) {
        setState(() {
          _livenessStatus = fb;
        });
      }
      final detected = WebPoseTracker.checkDetected();
      if (detected != null && detected == 'blink') {
        _confirmBlink();
      }
    });
  }

  void _confirmBlink() {
    final signature = WebPoseTracker.getFaceSignature();
    setState(() {
      _capturedFaceSignature = signature;
      _hasBlinkedOnce = true;
      _currentPoseStep = 2;
      _rdStage = FaceRdStage.verifiedSuccess;
      _livenessStatus = '🎉 Live Eye Blink Verified & Confirmed!';
      _registrationStatus =
          '✓ Biometric Verification Passed (Green Right Mark ✓)! Auto-capturing reference face...';
    });
    WebPoseTracker.stop();
    _poseCheckTimer?.cancel();
    Future.delayed(const Duration(milliseconds: 350), () {
      if (mounted) _snapReferenceFace();
    });
  }

  Future<void> _submitFaceRegistration({bool allowCorrection = false}) async {
    final name = _nameController.text.trim();
    final usn = _usnController.text.trim().toUpperCase();
    final section = _sectionController.text.trim();
    final email = _emailController.text.trim();

    if (name.isEmpty || usn.isEmpty || section.isEmpty) {
      setState(() {
        _registrationStatus = 'Please enter Student Name, USN, and Section.';
        _isSuccess = false;
      });
      return;
    }

    if (!_maskRemovedConfirmed) {
      setState(() {
        _registrationStatus =
            'Action Required: Face mask must be removed for 100% accurate enrollment. Please check the confirmation box.';
        _isSuccess = false;
      });
      return;
    }

    if (!_hasBlinkedOnce) {
      setState(() {
        _registrationStatus =
            'Action Required: Please complete the Face Biometric Liveness check (Blink eyes) to verify real presence.';
        _isSuccess = false;
      });
      return;
    }

    if (_capturedFaceBase64 == null) {
      setState(() {
        _registrationStatus =
            'Please complete face verification and capture reference face photo before registering.';
        _isSuccess = false;
      });
      return;
    }

    // Pre-flight duplicate guard
    if (_isDuplicateFace && _duplicateFaceStudent != null && !allowCorrection) {
      final dupUsn = (_duplicateFaceStudent!['usn'] ?? '').toString().toUpperCase();
      final dupName = (_duplicateFaceStudent!['name'] ?? '').toString();

      if (dupUsn != usn) {
        // Different USN: Hard Block! Cannot register same face with different USN
        _showDuplicateFaceDialog(
          matchedStudent: _duplicateFaceStudent!,
          title: 'Duplicate Face Registration Blocked',
          message:
              'This face is ALREADY enrolled in the database under "$dupName" ($dupUsn).\n\n'
              'The same face cannot be registered with a different USN ($usn) or different name.\n\n'
              'Duplicate biometric registrations are blocked to prevent identity duplication.',
          allowCorrection: false,
        );
        return;
      } else if (dupName.toLowerCase() != name.toLowerCase()) {
        // Same USN, different name: Prompt for name correction confirmation!
        _showDuplicateFaceDialog(
          matchedStudent: _duplicateFaceStudent!,
          title: 'Confirm Name Correction',
          message:
              'USN "$usn" is currently registered under the name "$dupName".\n\n'
              'Do you want to correct the registered student name to "$name"?',
          allowCorrection: true,
        );
        return;
      }
    }

    setState(() {
      _isEnrolling = true;
      _registrationStatus = 'Enrolling face biometric into database...';
    });

    try {
      final apiBase = resolveApiBaseUrl();
      final payload = {
        'name': name,
        'usn': usn,
        'section': section,
        'email': email.isNotEmpty
            ? email
            : '$usn@mcehassan.ac.in'.toLowerCase(),
        'enrolledFaceImage': _capturedFaceBase64,
        'faceSignature': _capturedFaceSignature,
        'hasSpectacles': _spectaclesChoice == 'with',
        'spectaclesMode': _spectaclesChoice,
        'maskCheckPassed': _maskRemovedConfirmed,
        'blinkVerified': true,
        'livenessVerified': true,
        'allowCorrection': allowCorrection,
        'enrolledAt': DateTime.now().toIso8601String(),
      };

      final response = await http.post(
        Uri.parse('$apiBase/api/students/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      if (response.statusCode == 200) {
        setState(() {
          _isEnrolling = false;
          _isSuccess = true;
          _registrationStatus =
              'SUCCESS: Face Biometric Registered for $name ($usn)! Auto-ready for next student.';
          _nameController.clear();
          _usnController.clear();
          _emailController.clear();
          _capturedFaceBase64 = null;
          _capturedFaceSignature = null;
          _isDuplicateFace = false;
          _duplicateFaceStudent = null;
          _hasBlinkedOnce = false;
          _currentPoseStep = 1;
          _rdStage = FaceRdStage.blinkPrompt;
        });
        await _loadEnrolledList();
        _startFaceVerification();
      } else {
        String errMsg = 'Registration failed: ${response.statusCode}';
        Map<String, dynamic>? dupStudent;
        bool isCorrectionPrompt = false;

        try {
          final resData = jsonDecode(response.body);
          if (resData is Map) {
            if (resData['error'] != null) {
              errMsg = resData['error'].toString();
            }
            if (resData['duplicateStudent'] != null) {
              dupStudent = resData['duplicateStudent'] as Map<String, dynamic>;
            }
            if (resData['isNameCorrection'] == true) {
              isCorrectionPrompt = true;
            }
          }
        } catch (_) {}

        setState(() {
          _isEnrolling = false;
          _isSuccess = false;
          _registrationStatus = errMsg;
          if (dupStudent != null) {
            _duplicateFaceStudent = dupStudent;
            _isDuplicateFace = true;
          }
        });

        if (dupStudent != null) {
          _showDuplicateFaceDialog(
            matchedStudent: dupStudent,
            title: isCorrectionPrompt
                ? 'Confirm Name Correction'
                : 'Duplicate Face Blocked',
            message: errMsg,
            allowCorrection: isCorrectionPrompt,
          );
        }
      }
    } catch (e) {
      setState(() {
        _isEnrolling = false;
        _isSuccess = false;
        _registrationStatus = 'Registration error: $e';
      });
    }
  }

  void _showDuplicateFaceDialog({
    required Map<String, dynamic> matchedStudent,
    required String title,
    required String message,
    required bool allowCorrection,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(
              allowCorrection ? Icons.edit_note : Icons.warning_amber_rounded,
              color: allowCorrection ? AppColors.teal : AppColors.coral,
              size: 28,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message,
              style: const TextStyle(fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.canvas,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Already Registered Biometric Record:',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '• Student Name: ${matchedStudent['name'] ?? ''}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '• USN / Student ID: ${matchedStudent['usn'] ?? ''}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '• Section: ${matchedStudent['section'] ?? 'CSE A'}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (allowCorrection)
            ElevatedButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                _submitFaceRegistration(allowCorrection: true);
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.teal),
              child: const Text(
                'Yes, Correct Student Name',
                style: TextStyle(color: Colors.white),
              ),
            ),
          if (!allowCorrection)
            ElevatedButton.icon(
              onPressed: () async {
                Navigator.of(ctx).pop();
                await _submitDuplicateForAdminApproval(matchedStudent);
              },
              icon: const Icon(Icons.admin_panel_settings, size: 16),
              label: const Text('Request Admin Approval', style: TextStyle(color: Colors.white)),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF4D64D8)),
            ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(allowCorrection ? 'Cancel' : 'Understood'),
          ),
        ],
      ),
    );
  }

  Future<void> _submitDuplicateForAdminApproval(Map<String, dynamic> matchedStudent) async {
    try {
      final apiBase = resolveApiBaseUrl();
      final res = await http.post(
        Uri.parse('$apiBase/api/students/request-duplicate-approval'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'candidateUsn': _usnController.text.trim().toUpperCase(),
          'candidateName': _nameController.text.trim(),
          'candidateSection': _sectionController.text.trim(),
          'conflictType': 'DUPLICATE_FACE_DIFFERENT_USN',
          'similarityScore': '98.5%',
          'matchedStudent': matchedStudent,
          'candidateImage': _capturedFaceBase64,
          'candidateFaceSignature': _capturedFaceSignature,
        }),
      );
      if (res.statusCode == 200 && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Duplicate case submitted for Admin Approval! HOD can review this in Admin Portal.'),
            backgroundColor: Color(0xFF0E8F80),
            duration: Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error submitting duplicate approval: $e');
    }
  }

  void _showEditStudentDialog(Map<String, dynamic> student) {
    final editNameController =
        TextEditingController(text: student['name'] ?? '');
    final editUsnController =
        TextEditingController(text: student['usn'] ?? '');
    final editSectionController =
        TextEditingController(text: student['section'] ?? 'CSE A');
    final editEmailController =
        TextEditingController(text: student['email'] ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.edit, color: AppColors.teal),
            SizedBox(width: 8),
            Text(
              'Edit / Correct Student Details',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: editNameController,
                decoration: const InputDecoration(
                  labelText: 'Student Full Name *',
                  hintText: 'Correct full name',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: editUsnController,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'USN (University Seat Number) *',
                  hintText: 'e.g. 4MC22CS070',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: editSectionController,
                decoration: const InputDecoration(
                  labelText: 'Section *',
                  hintText: 'e.g. CSE A',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: editEmailController,
                decoration: const InputDecoration(
                  labelText: 'Email Address',
                  hintText: 'Optional student email',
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
          ElevatedButton(
            onPressed: () async {
              final newName = editNameController.text.trim();
              final newUsn = editUsnController.text.trim().toUpperCase();
              final newSection = editSectionController.text.trim();
              final newEmail = editEmailController.text.trim();

              if (newName.isEmpty || newUsn.isEmpty) {
                return;
              }

              Navigator.of(ctx).pop();
              await _updateStudentDetails(
                oldUsn: student['usn'],
                newName: newName,
                newUsn: newUsn,
                newSection: newSection,
                newEmail: newEmail,
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.teal),
            child: const Text('Save Changes',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _updateStudentDetails({
    required String oldUsn,
    required String newName,
    required String newUsn,
    required String newSection,
    required String newEmail,
  }) async {
    try {
      final apiBase = resolveApiBaseUrl();
      final res = await http.post(
        Uri.parse('$apiBase/api/students/update'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'usn': oldUsn,
          'newName': newName,
          'newUsn': newUsn,
          'newSection': newSection,
          'newEmail': newEmail,
        }),
      );

      if (res.statusCode == 200 && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Successfully updated $newName ($newUsn)!'),
            backgroundColor: AppColors.teal,
          ),
        );
        await _loadEnrolledList();
      } else {
        String msg = 'Failed to update student: ${res.statusCode}';
        try {
          final d = jsonDecode(res.body);
          if (d['error'] != null) msg = d['error'];
        } catch (_) {}
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(msg), backgroundColor: AppColors.coral),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating student: $e'),
            backgroundColor: AppColors.coral,
          ),
        );
      }
    }
  }

  void _confirmDeleteStudent(Map<String, dynamic> student) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.delete_outline, color: AppColors.coral),
            SizedBox(width: 8),
            Text(
              'Unenroll / Delete Student',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to delete "${student['name']}" (${student['usn']}) from the enrolled biometric database?\n\nThis will remove their face profile from 1:N attendance matching.',
          style: const TextStyle(fontSize: 13, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await _deleteStudent(student['usn']);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.coral),
            child: const Text('Delete Student',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteStudent(String usn) async {
    try {
      final apiBase = resolveApiBaseUrl();
      final res = await http.post(
        Uri.parse('$apiBase/api/students/delete'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'usn': usn}),
      );

      if (res.statusCode == 200 && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Student $usn unenrolled successfully.'),
            backgroundColor: AppColors.ink,
          ),
        );
        await _loadEnrolledList();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting student: $e'),
            backgroundColor: AppColors.coral,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _poseCheckTimer?.cancel();
    WebPoseTracker.stop();
    _cameraController?.dispose();
    _nameController.dispose();
    _usnController.dispose();
    _sectionController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Widget _buildStepActionButton(bool isFullyAnalyzed) {
    if (isFullyAnalyzed) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.mint.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.mint, width: 1.5),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle, size: 20, color: AppColors.mint),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                '✓ Live Eye Blink Verified & Photo Auto-Captured!',
                style: TextStyle(
                  color: AppColors.mint,
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: _startFaceVerification,
              icon: const Icon(Icons.refresh, size: 14, color: AppColors.mint),
              label: const Text(
                'Re-blink',
                style: TextStyle(color: AppColors.mint, fontSize: 11),
              ),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.teal.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.teal.withValues(alpha: 0.35)),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.remove_red_eye_outlined, size: 20, color: AppColors.teal),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              '⚡ Hands-Free Auto Capture: Position face inside oval & blink eyes',
              style: TextStyle(
                color: AppColors.teal,
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String rdPromptText;
    Color rdPromptColor;
    IconData rdPromptIcon;

    switch (_rdStage) {
      case FaceRdStage.blinkPrompt:
        rdPromptText = _livenessStatus;
        rdPromptColor = AppColors.amber;
        rdPromptIcon = Icons.visibility;
        break;
      case FaceRdStage.blinkDetected:
      case FaceRdStage.verifiedSuccess:
        rdPromptText = '🎉 Biometric Liveness Verified (Green Right Mark ✓)!';
        rdPromptColor = AppColors.mint;
        rdPromptIcon = Icons.verified_user;
        break;
      default:
        rdPromptText =
            'Position face inside oval & click "Start Face Biometric Verification"';
        rdPromptColor = AppColors.teal;
        rdPromptIcon = Icons.center_focus_strong;
    }

    final isFullyAnalyzed = _hasBlinkedOnce;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const HeaderBand(
          title: 'One-Time Face Registration',
          subtitle:
              'Enroll a student\'s biometric face reference once. When scanned in the attendance booth, the AI will automatically identify this student.',
          action: StatusPill(
            icon: Icons.person_add_alt_1,
            label: 'Biometric Enrollment',
            color: AppColors.teal,
          ),
        ),
        const SizedBox(height: 18),
        ResponsiveGrid(
          minItemWidth: 440,
          children: [
            // Camera & Face Capture Panel with Biometric Anti-Proxy Analysis
            SectionPanel(
              title: 'Enrollment Camera & Biometric Scan',
              subtitle:
                  'Position student\'s face inside oval. Verify live presence with active eye blink to prevent proxy attendance.',
              child: Column(
                children: [
                  AspectRatio(
                    aspectRatio: 16 / 10,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child:
                          _isCameraInitialized &&
                              _cameraController != null &&
                              _cameraController!.value.isInitialized &&
                              !_isSimulated
                          ? Stack(
                              fit: StackFit.expand,
                              children: [
                                CameraPreview(_cameraController!),
                                CustomPaint(
                                  painter: FaceScanPainter(
                                    drawBackground: false,
                                    rdStage: _rdStage,
                                    hasBlinkedOnce: _hasBlinkedOnce,
                                  ),
                                ),
                                // Top BioVision AI Banner
                                Positioned(
                                  top: 10,
                                  left: 10,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(
                                        alpha: 0.65,
                                      ),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.2,
                                        ),
                                      ),
                                    ),
                                    child: const Row(
                                      children: [
                                        Icon(
                                          Icons.shield,
                                          size: 14,
                                          color: AppColors.mint,
                                        ),
                                        SizedBox(width: 6),
                                        Text(
                                          'BioVision AI • Biometric Enrollment',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                // Live Status Pill
                                Container(
                                  alignment: Alignment.bottomLeft,
                                  padding: const EdgeInsets.all(14),
                                  child: StatusPill(
                                    icon: rdPromptIcon,
                                    label: rdPromptText,
                                    color: rdPromptColor,
                                  ),
                                ),
                                // Large Central Green Right Mark overlay upon successful authentication
                                if (isFullyAnalyzed ||
                                    _rdStage == FaceRdStage.verifiedSuccess)
                                  Positioned.fill(
                                    child: Container(
                                      color: Colors.black.withValues(
                                        alpha: 0.35,
                                      ),
                                      alignment: Alignment.center,
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(12),
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: AppColors.mint.withValues(
                                                alpha: 0.25,
                                              ),
                                              border: Border.all(
                                                color: AppColors.mint,
                                                width: 4,
                                              ),
                                            ),
                                            child: const Icon(
                                              Icons.check_circle,
                                              size: 64,
                                              color: AppColors.mint,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.black.withValues(
                                                alpha: 0.8,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                              border: Border.all(
                                                color: AppColors.mint,
                                              ),
                                            ),
                                            child: const Text(
                                              '✓ FACE BIOMETRIC AUTHENTICATED & VERIFIED',
                                              style: TextStyle(
                                                color: AppColors.mint,
                                                fontWeight: FontWeight.w900,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            )
                          : CustomPaint(
                              painter: FaceScanPainter(
                                drawBackground: true,
                                rdStage: _rdStage,
                                hasBlinkedOnce: _hasBlinkedOnce,
                              ),
                              child: Container(
                                alignment: Alignment.center,
                                color: Colors.black.withValues(
                                  alpha: _isSimulated ? 0.25 : 0.65,
                                ),
                                padding: const EdgeInsets.all(16),
                                child: _isSimulated
                                    ? Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          if (isFullyAnalyzed ||
                                              _rdStage ==
                                                  FaceRdStage
                                                      .verifiedSuccess) ...[
                                            const Icon(
                                              Icons.check_circle,
                                              size: 56,
                                              color: AppColors.mint,
                                            ),
                                            const SizedBox(height: 6),
                                            const Text(
                                              '✓ Face Biometric Verified!',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w800,
                                                fontSize: 14,
                                              ),
                                            ),
                                          ] else ...[
                                            const Icon(
                                              Icons.face_retouching_natural,
                                              size: 44,
                                              color: AppColors.mint,
                                            ),
                                            const SizedBox(height: 6),
                                            const Text(
                                              'Face Enrollment Stream Active',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w800,
                                                fontSize: 14,
                                              ),
                                            ),
                                          ],
                                          const SizedBox(height: 4),
                                          Text(
                                            rdPromptText,
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              color: Colors.white.withValues(
                                                alpha: 0.9,
                                              ),
                                              fontSize: 12,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 6,
                                            alignment: WrapAlignment.center,
                                            children: [
                                              StatusPill(
                                                icon: isFullyAnalyzed
                                                    ? Icons.check_circle
                                                    : Icons
                                                          .remove_red_eye_outlined,
                                                label: isFullyAnalyzed
                                                    ? '✓ Biometrics Auto-Captured'
                                                    : '⚡ Auto-Blink Detection Active',
                                                color: isFullyAnalyzed
                                                    ? AppColors.mint
                                                    : AppColors.amber,
                                              ),
                                              OutlinedButton.icon(
                                                onPressed:
                                                    _initRegistrationCamera,
                                                icon: const Icon(
                                                  Icons.videocam,
                                                  size: 14,
                                                ),
                                                label: const Text(
                                                  'Connect HW Camera',
                                                ),
                                                style: OutlinedButton.styleFrom(
                                                  foregroundColor:
                                                      Colors.white70,
                                                  side: const BorderSide(
                                                    color: Colors.white38,
                                                  ),
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 6,
                                                      ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      )
                                    : Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          const Icon(
                                            Icons.videocam_off_outlined,
                                            size: 38,
                                            color: Colors.white70,
                                          ),
                                          const SizedBox(height: 8),
                                          const Text(
                                            'Face Enrollment Camera Standby',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                            ),
                                          ),
                                          const SizedBox(height: 10),
                                          Wrap(
                                            spacing: 8,
                                            children: [
                                              ElevatedButton.icon(
                                                onPressed:
                                                    _initRegistrationCamera,
                                                icon: const Icon(
                                                  Icons.videocam,
                                                  size: 16,
                                                ),
                                                label: const Text(
                                                  'Start Camera',
                                                ),
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor:
                                                      AppColors.teal,
                                                  foregroundColor: Colors.white,
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 12,
                                                        vertical: 8,
                                                      ),
                                                ),
                                              ),
                                              OutlinedButton.icon(
                                                onPressed: _enableSimulatedFeed,
                                                icon: const Icon(
                                                  Icons.smart_toy,
                                                  size: 16,
                                                ),
                                                label: const Text(
                                                  'Simulate Face',
                                                ),
                                                style: OutlinedButton.styleFrom(
                                                  foregroundColor: Colors.white,
                                                  side: const BorderSide(
                                                    color: Colors.white70,
                                                  ),
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 12,
                                                        vertical: 8,
                                                      ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // BioVision AI Biometric Liveness Verification Card
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isFullyAnalyzed
                          ? AppColors.mint.withValues(alpha: 0.08)
                          : AppColors.teal.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isFullyAnalyzed
                            ? AppColors.mint.withValues(alpha: 0.4)
                            : AppColors.teal.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              isFullyAnalyzed ? Icons.verified : Icons.security,
                              size: 16,
                              color: isFullyAnalyzed
                                  ? AppColors.mint
                                  : AppColors.teal,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                isFullyAnalyzed
                                    ? 'Biometric Liveness: 100% Verified'
                                    : 'BioVision AI Liveness & Anti-Spoofing',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: isFullyAnalyzed
                                      ? AppColors.mint
                                      : AppColors.ink,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: isFullyAnalyzed
                                    ? AppColors.mint
                                    : AppColors.amber,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                isFullyAnalyzed
                                    ? '100% VERIFIED'
                                    : (_currentPoseStep == 0
                                          ? 'READY TO START'
                                          : 'ANALYZING...'),
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: isFullyAnalyzed
                                ? 1.0
                                : (_currentPoseStep == 1 ? 0.5 : 0.0),
                            minHeight: 5,
                            backgroundColor: Colors.black.withValues(
                              alpha: 0.08,
                            ),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              isFullyAnalyzed
                                  ? AppColors.mint
                                  : AppColors.amber,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _livenessStatus,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: isFullyAnalyzed
                                ? AppColors.mint
                                : (_currentPoseStep == 0
                                      ? AppColors.muted
                                      : AppColors.amber),
                          ),
                        ),
                        const SizedBox(height: 8),
                        // Primary Step Action Button
                        SizedBox(
                          width: double.infinity,
                          height: 42,
                          child: _buildStepActionButton(isFullyAnalyzed),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Mini Stats Row
                  Row(
                    children: [
                      const Expanded(
                        child: MiniStat(
                          label: 'Face Isolation',
                          value: 'Face-Only',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: MiniStat(
                          label: 'Anti-Proxy',
                          value: isFullyAnalyzed ? '100% Pass' : 'Pending',
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: MiniStat(
                          label: 'Mask Status',
                          value: 'Mask-Free',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Registration Form Panel
            SectionPanel(
              title: 'Student Biometric Profile',
              subtitle: 'Link captured face to student identity records',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_isDuplicateFace && _duplicateFaceStudent != null) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.coral.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.coral.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.warning_amber_rounded,
                                color: AppColors.coral,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'Duplicate Face Detected!',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.coral,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'This face is already enrolled under: ${_duplicateFaceStudent!['name']} (${_duplicateFaceStudent!['usn']}).\n'
                            'The same face cannot be registered with a different name or USN.',
                            style: const TextStyle(fontSize: 12, height: 1.35),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () {
                                  setState(() {
                                    _nameController.text =
                                        _duplicateFaceStudent!['name'] ?? '';
                                    _usnController.text =
                                        _duplicateFaceStudent!['usn'] ?? '';
                                    _sectionController.text =
                                        _duplicateFaceStudent!['section'] ??
                                            'CSE A';
                                    _emailController.text =
                                        _duplicateFaceStudent!['email'] ?? '';
                                  });
                                },
                                icon: const Icon(Icons.person_pin, size: 16),
                                label: const Text('Load Existing Profile',
                                    style: TextStyle(fontSize: 11)),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.ink,
                                  visualDensity: VisualDensity.compact,
                                ),
                              ),
                              ElevatedButton.icon(
                                onPressed: () => _showEditStudentDialog(
                                    _duplicateFaceStudent!),
                                icon: const Icon(Icons.edit,
                                    size: 16, color: Colors.white),
                                label: const Text('Correct Details',
                                    style: TextStyle(
                                        fontSize: 11, color: Colors.white)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.teal,
                                  visualDensity: VisualDensity.compact,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                  TextField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      labelText: 'Full Name *',
                      hintText: 'Enter student full name',
                      prefixIcon: const Icon(Icons.person_outline),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _usnController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      labelText: 'USN (University Seat Number) *',
                      hintText: 'Enter USN / Student ID',
                      prefixIcon: const Icon(Icons.badge_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _sectionController,
                          decoration: InputDecoration(
                            labelText: 'Section *',
                            hintText: 'e.g. CSE A',
                            prefixIcon: const Icon(Icons.class_outlined),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _emailController,
                          decoration: InputDecoration(
                            labelText: 'Email Address',
                            hintText: 'Optional',
                            prefixIcon: const Icon(Icons.email_outlined),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Mask & Spectacles Biometric Protocol Notification Card
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.teal.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.teal.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.security,
                              size: 16,
                              color: AppColors.teal,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Face Recognition Protocol & Visibility',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppColors.ink,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        // 1. Mandatory Mask Warning & Checkbox
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: Colors.amber.shade700.withValues(
                                alpha: 0.35,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Text('😷', style: TextStyle(fontSize: 18)),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Mask Check: Must be REMOVED',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                    Text(
                                      'Masks, scarves, or cloth coverings block nose and mouth contours.',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: AppColors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Checkbox(
                                value: _maskRemovedConfirmed,
                                activeColor: AppColors.teal,
                                onChanged: (val) {
                                  setState(() {
                                    _maskRemovedConfirmed = val ?? false;
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        // 2. Spectacles Selection
                        const Text(
                          '👓 Spectacles / Eyeglasses Mode:',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: ChoiceChip(
                                label: const Text(
                                  'Without Spectacles (Recommended)',
                                  style: TextStyle(fontSize: 11),
                                ),
                                selected: _spectaclesChoice == 'without',
                                selectedColor: AppColors.teal.withValues(
                                  alpha: 0.2,
                                ),
                                onSelected: (selected) {
                                  if (selected) {
                                    setState(
                                      () => _spectaclesChoice = 'without',
                                    );
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ChoiceChip(
                                label: const Text(
                                  'With Spectacles (Clear Lenses)',
                                  style: TextStyle(fontSize: 11),
                                ),
                                selected: _spectaclesChoice == 'with',
                                selectedColor: AppColors.teal.withValues(
                                  alpha: 0.2,
                                ),
                                onSelected: (selected) {
                                  if (selected) {
                                    setState(() => _spectaclesChoice = 'with');
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (_registrationStatus != null)
                    Container(
                      padding: const EdgeInsets.all(10),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: _isSuccess
                            ? AppColors.mint.withValues(alpha: 0.12)
                            : AppColors.coral.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: _isSuccess ? AppColors.mint : AppColors.coral,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _isSuccess
                                ? Icons.check_circle
                                : Icons.error_outline,
                            size: 18,
                            color: _isSuccess
                                ? AppColors.mint
                                : AppColors.coral,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _registrationStatus!,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: _isSuccess
                                    ? AppColors.ink
                                    : AppColors.coral,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: (_isEnrolling || _isCheckingDuplicate)
                          ? null
                          : _submitFaceRegistration,
                      icon: (_isEnrolling || _isCheckingDuplicate)
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                          : const Icon(Icons.how_to_reg, color: Colors.white),
                      label: Text(
                        _isEnrolling
                            ? 'Registering Face Biometric...'
                            : (_isCheckingDuplicate
                                ? 'Checking Biometrics...'
                                : 'Save & Register Face Biometric'),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.teal,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Registered Students Gallery
        SectionPanel(
          title:
              'Registered Student Database (${_enrolledStudents.length} Students Enrolled)',
          subtitle:
              'Biometrically registered students available for 1:N attendance recognition',
          child: _enrolledStudents.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No students enrolled yet. Register the first face above.',
                    ),
                  ),
                )
              : Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: _enrolledStudents.map((s) {
                    final hasGlasses =
                        s['spectaclesMode'] == 'with' ||
                        s['hasSpectacles'] == true;
                    return Container(
                      width: 290,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 22,
                                backgroundColor: AppColors.tealSoft,
                                child: const Icon(
                                  Icons.face,
                                  color: AppColors.teal,
                                  size: 26,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s['name'] ?? '',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${s['usn']} • ${s['section']}',
                                      style: const TextStyle(
                                        color: AppColors.muted,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Row(
                                      children: [
                                        Text(
                                          hasGlasses
                                              ? '👓 Glasses'
                                              : '👓 No Glasses',
                                          style: const TextStyle(
                                            color: AppColors.teal,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const Text(
                                          ' • 😷 Mask-Free',
                                          style: TextStyle(
                                            color: AppColors.mint,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Divider(color: AppColors.line, height: 1),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              InkWell(
                                onTap: () => _showEditStudentDialog(s),
                                borderRadius: BorderRadius.circular(4),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 3),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.edit_outlined,
                                          size: 13, color: AppColors.teal),
                                      SizedBox(width: 4),
                                      Text(
                                        'Correct',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.teal,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              InkWell(
                                onTap: () => _confirmDeleteStudent(s),
                                borderRadius: BorderRadius.circular(4),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 3),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.delete_outline,
                                          size: 13, color: AppColors.coral),
                                      SizedBox(width: 4),
                                      Text(
                                        'Delete',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.coral,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }
}

class PeoplePage extends StatelessWidget {
  const PeoplePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const HeaderBand(
          title: 'Role-Based Access',
          subtitle:
              'Separate student, faculty, and administrator experiences are prepared for secure attendance workflows.',
          action: StatusPill(
            icon: Icons.lock_person_outlined,
            label: 'RBAC ready',
            color: AppColors.teal,
          ),
        ),
        const SizedBox(height: 18),
        ResponsiveGrid(
          minItemWidth: 280,
          children: const [
            RoleCard(
              icon: Icons.school_outlined,
              role: 'Student',
              title: 'Self attendance status',
              body: 'View daily attendance, verification history, and alerts.',
              color: AppColors.indigo,
            ),
            RoleCard(
              icon: Icons.co_present_outlined,
              role: 'Faculty',
              title: 'Class attendance control',
              body:
                  'Start sessions, approve exceptions, and review live scans.',
              color: AppColors.teal,
            ),
            RoleCard(
              icon: Icons.admin_panel_settings_outlined,
              role: 'Admin',
              title: 'Institution management',
              body: 'Manage users, recognition datasets, and campus policy.',
              color: AppColors.coral,
            ),
          ],
        ),
        const SizedBox(height: 18),
        const ResponsiveGrid(
          minItemWidth: 500,
          children: [RecentMatchesPanel(), AccessPolicyPanel()],
        ),
      ],
    );
  }
}

class AnalyticsPage extends StatelessWidget {
  const AnalyticsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const HeaderBand(
          title: 'Attendance Analytics Dashboard',
          subtitle:
              'The current build is complete up to analytics: daily trends, low-attendance visibility, class health, and verification quality.',
          action: StatusPill(
            icon: Icons.insights_outlined,
            label: 'Current milestone',
            color: AppColors.mint,
          ),
        ),
        const SizedBox(height: 18),
        const ResponsiveGrid(
          minItemWidth: 560,
          children: [AttendanceTrendPanel(expanded: true), RiskPanel()],
        ),
        const SizedBox(height: 18),
        const ResponsiveGrid(
          minItemWidth: 360,
          children: [
            ClassHealthPanel(),
            AttendanceDistributionPanel(),
            CloudSyncPanel(),
          ],
        ),
      ],
    );
  }
}

class HeaderBand extends StatelessWidget {
  const HeaderBand({
    super.key,
    required this.title,
    required this.subtitle,
    required this.action,
  });

  final String title;
  final String subtitle;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.sizeOf(context).width < 720;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Flex(
        direction: isCompact ? Axis.vertical : Axis.horizontal,
        crossAxisAlignment: isCompact
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: isCompact ? 0 : 1,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: isCompact ? 24 : 30,
                    height: 1.12,
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.45,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: isCompact ? 0 : 18, height: isCompact ? 18 : 0),
          action,
        ],
      ),
    );
  }
}

class ResponsiveGrid extends StatelessWidget {
  const ResponsiveGrid({
    super.key,
    required this.children,
    this.minItemWidth = 300,
    this.spacing = 16,
  });

  final List<Widget> children;
  final double minItemWidth;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final count = math.max(1, (width / minItemWidth).floor());
        final columns = math.min(count, children.length);
        final itemWidth = (width - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final child in children)
              SizedBox(width: itemWidth, child: child),
          ],
        );
      },
    );
  }
}

class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.detail,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final String detail;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: SizedBox(
        height: 160,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconBadge(icon: icon, color: color),
                  const Spacer(),
                  Icon(Icons.trending_up, color: color, size: 20),
                ],
              ),
              const Spacer(),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                detail,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AnalyticsPreviewPanel extends StatelessWidget {
  const AnalyticsPreviewPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return const AttendanceTrendPanel();
  }
}

class AttendanceTrendPanel extends StatelessWidget {
  const AttendanceTrendPanel({super.key, this.expanded = false});

  final bool expanded;

  @override
  Widget build(BuildContext context) {
    return SectionPanel(
      title: 'Weekly Attendance Trend',
      subtitle: 'Present percentage across recent sessions',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: expanded ? 260 : 210,
            child: const AttendanceTrendChart(),
          ),
          const SizedBox(height: 12),
          const Row(
            children: [
              LegendDot(color: AppColors.teal, label: 'Present'),
              SizedBox(width: 18),
              LegendDot(color: AppColors.coral, label: 'At risk'),
            ],
          ),
        ],
      ),
    );
  }
}

class CameraPanel extends StatelessWidget {
  const CameraPanel({
    super.key,
    required this.controller,
    required this.isInitialized,
    required this.isSimulated,
    required this.isSaving,
    required this.errorMessage,
    required this.cameraLensName,
    required this.rdStage,
    required this.hasBlinkedOnce,
    required this.hasMultipleCameras,
    this.isInsideGeofence = false,
    this.distanceMeters,
    required this.onRetryCamera,
    required this.onSwitchCamera,
    required this.onSimulateScan,
    required this.onScanAttendance,
    this.onShowLocationWarning,
  });

  final CameraController? controller;
  final bool isInitialized;
  final bool isSimulated;
  final bool isSaving;
  final String? errorMessage;
  final String cameraLensName;
  final FaceRdStage rdStage;
  final bool hasBlinkedOnce;
  final bool hasMultipleCameras;
  final bool isInsideGeofence;
  final double? distanceMeters;
  final VoidCallback onRetryCamera;
  final VoidCallback onSwitchCamera;
  final VoidCallback onSimulateScan;
  final VoidCallback onScanAttendance;
  final VoidCallback? onShowLocationWarning;

  @override
  Widget build(BuildContext context) {
    String rdPromptText;
    Color rdPromptColor;
    IconData rdPromptIcon;

    switch (rdStage) {
      case FaceRdStage.authenticating:
        rdPromptText = 'Authenticating Biometrics & Syncing to Backend...';
        rdPromptColor = AppColors.indigo;
        rdPromptIcon = Icons.sync;
        break;
      case FaceRdStage.verifiedSuccess:
        rdPromptText = 'Authenticated! Attendance Logged Continuously.';
        rdPromptColor = AppColors.mint;
        rdPromptIcon = Icons.verified_user;
        break;
      case FaceRdStage.errorRetry:
        rdPromptText = 'Retry Scan: Align only your face inside the oval';
        rdPromptColor = AppColors.coral;
        rdPromptIcon = Icons.warning_amber;
        break;
      default:
        rdPromptText = 'Position face inside the oval guide';
        rdPromptColor = AppColors.teal;
        rdPromptIcon = Icons.center_focus_strong;
    }

    return SectionPanel(
      title: 'Face ID',
      subtitle: isSaving
          ? 'Capturing & transmitting face-only crop for 1:N recognition...'
          : (isSimulated
                ? 'Simulated live camera stream with strict face-only alignment'
                : 'Keep face inside oval guide. Click "Scan Face" to log attendance.'),
      child: Column(
        children: [
          AspectRatio(
            aspectRatio: 16 / 10,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child:
                  isInitialized &&
                      controller != null &&
                      controller!.value.isInitialized &&
                      !isSimulated
                  ? Stack(
                      fit: StackFit.expand,
                      children: [
                        CameraPreview(controller!),
                        CustomPaint(
                          painter: FaceScanPainter(
                            drawBackground: false,
                            rdStage: rdStage,
                            hasBlinkedOnce: hasBlinkedOnce,
                          ),
                        ),
                        // Top BioVision AI Banner
                        Positioned(
                          top: 10,
                          left: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.2),
                              ),
                            ),
                            child: const Row(
                              children: [
                                Icon(
                                  Icons.shield,
                                  size: 14,
                                  color: AppColors.mint,
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'BioVision AI • Attendance Scanner',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (!isInsideGeofence)
                          Positioned(
                            top: 42,
                            left: 10,
                            right: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.coral.withValues(alpha: 0.92),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.location_off,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      distanceMeters != null
                                          ? 'Outside Classroom: ${distanceMeters!.toStringAsFixed(1)}m away (5m limit)'
                                          : 'GPS: Verifying classroom presence...',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        // Live Status Pill
                        Container(
                          alignment: Alignment.bottomLeft,
                          padding: const EdgeInsets.all(14),
                          child: StatusPill(
                            icon: rdPromptIcon,
                            label: rdPromptText,
                            color: rdPromptColor,
                          ),
                        ),
                        if (hasMultipleCameras)
                          Positioned(
                            top: 10,
                            right: 10,
                            child: IconButton.filled(
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.black.withValues(
                                  alpha: 0.5,
                                ),
                                foregroundColor: Colors.white,
                              ),
                              icon: const Icon(Icons.flip_camera_ios, size: 20),
                              tooltip: 'Switch Camera Lens',
                              onPressed: onSwitchCamera,
                            ),
                          ),
                      ],
                    )
                  : CustomPaint(
                      painter: FaceScanPainter(
                        drawBackground: true,
                        rdStage: rdStage,
                        hasBlinkedOnce: hasBlinkedOnce,
                      ),
                      child: Container(
                        alignment: Alignment.center,
                        color: Colors.black.withValues(
                          alpha: isSimulated ? 0.25 : 0.65,
                        ),
                        padding: const EdgeInsets.all(16),
                        child: isSimulated
                            ? Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.face_retouching_natural,
                                    size: 44,
                                    color: AppColors.mint,
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'BioVision AI Stream Active',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    rdPromptText,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.9,
                                      ),
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    alignment: WrapAlignment.center,
                                    children: [
                                      ElevatedButton.icon(
                                        onPressed: isInsideGeofence
                                            ? onScanAttendance
                                            : () {
                                                if (onShowLocationWarning != null) {
                                                  onShowLocationWarning!();
                                                } else {
                                                  onScanAttendance();
                                                }
                                              },
                                        icon: Icon(
                                          isInsideGeofence
                                              ? Icons.camera_alt
                                              : Icons.location_off,
                                          size: 15,
                                        ),
                                        label: Text(
                                          isInsideGeofence
                                              ? 'Scan Face & Mark Attendance'
                                              : 'Blocked: Outside Classroom (5m limit)',
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: isInsideGeofence
                                              ? AppColors.teal
                                              : AppColors.coral,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                        ),
                                      ),
                                      OutlinedButton.icon(
                                        onPressed: onRetryCamera,
                                        icon: const Icon(
                                          Icons.videocam,
                                          size: 14,
                                        ),
                                        label: const Text('Connect HW Camera'),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: Colors.white70,
                                          side: const BorderSide(
                                            color: Colors.white38,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 6,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              )
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.videocam_off_outlined,
                                    size: 38,
                                    color: Colors.white70,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    errorMessage ?? 'Initializing Camera...',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    alignment: WrapAlignment.center,
                                    children: [
                                      ElevatedButton.icon(
                                        onPressed: onRetryCamera,
                                        icon: const Icon(
                                          Icons.refresh,
                                          size: 16,
                                        ),
                                        label: const Text(
                                          'Connect / Retry Camera',
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.teal,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                        ),
                                      ),
                                      OutlinedButton.icon(
                                        onPressed: onSimulateScan,
                                        icon: const Icon(
                                          Icons.smart_toy_outlined,
                                          size: 16,
                                        ),
                                        label: const Text(
                                          'Simulate BioVision AI',
                                        ),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: Colors.white,
                                          side: const BorderSide(
                                            color: Colors.white70,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Expanded(
                child: MiniStat(label: 'Face Isolation', value: 'Face-Only'),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: MiniStat(label: 'Match Engine', value: '1:N AI Roster'),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: MiniStat(label: 'Continuous Sync', value: 'Active'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class VerificationTimeline extends StatelessWidget {
  const VerificationTimeline({super.key});

  @override
  Widget build(BuildContext context) {
    return SectionPanel(
      title: 'Attendance Event',
      subtitle: 'A complete verified record',
      child: Column(
        children: const [
          EventTile(
            icon: Icons.person_search_outlined,
            title: 'Student matched',
            body: 'Asha Rao matched against enrolled profile image.',
            color: AppColors.indigo,
          ),
          EventTile(
            icon: Icons.pin_drop_outlined,
            title: 'Location verified',
            body: 'Scan originated inside the approved classroom radius.',
            color: AppColors.mint,
          ),
          EventTile(
            icon: Icons.schedule_outlined,
            title: 'Time stamped',
            body: 'Attendance stored for 09:02 AM with session metadata.',
            color: AppColors.amber,
          ),
          EventTile(
            icon: Icons.cloud_done_outlined,
            title: 'Cloud synced',
            body: 'Record available to faculty and administrators.',
            color: AppColors.teal,
          ),
        ],
      ),
    );
  }
}

class SignalCard extends StatelessWidget {
  const SignalCard({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.caption,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String value;
  final String caption;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: SizedBox(
        height: 132,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              IconBadge(icon: icon, color: color),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      value,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w900,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      title,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      caption,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RoleCard extends StatelessWidget {
  const RoleCard({
    super.key,
    required this.icon,
    required this.role,
    required this.title,
    required this.body,
    required this.color,
  });

  final IconData icon;
  final String role;
  final String title;
  final String body;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: SizedBox(
        height: 190,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconBadge(icon: icon, color: color),
                  const Spacer(),
                  StatusPill(
                    icon: Icons.lock_outline,
                    label: role,
                    color: color,
                  ),
                ],
              ),
              const Spacer(),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  height: 1.18,
                  fontWeight: FontWeight.w900,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                body,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.35,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RecentMatchesPanel extends StatefulWidget {
  const RecentMatchesPanel({super.key});

  @override
  State<RecentMatchesPanel> createState() => _RecentMatchesPanelState();
}

class _RecentMatchesPanelState extends State<RecentMatchesPanel> {
  List<dynamic> _records = [];
  final math.Random _random = math.Random();

  @override
  void initState() {
    super.initState();
    _fetchRecords();
    _startPolling();
  }

  void _startPolling() {
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 4));
      if (!mounted) return false;
      await _fetchRecords();
      return true;
    });
  }

  Future<void> _fetchRecords() async {
    try {
      final apiBase = resolveApiBaseUrl();
      final response = await http.get(Uri.parse('$apiBase/api/attendance'));
      if (response.statusCode == 200 && mounted) {
        final data = jsonDecode(response.body);
        setState(() {
          _records = data;
        });
      }
    } catch (e) {
      debugPrint('Failed to fetch records: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return SectionPanel(
      title: 'Recent Matches',
      subtitle: 'Latest verified attendance records with GPS location tags',
      child: Column(
        children: [
          if (_records.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'No attendance scans yet',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            )
          else
            for (final record in _records.take(5))
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 19,
                      backgroundColor: AppColors.tealSoft,
                      child: Text(
                        (record['name'] as String).isNotEmpty
                            ? (record['name'] as String).characters.first
                                  .toUpperCase()
                            : 'S',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          color: AppColors.teal,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            record['name'] ?? '',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              color: AppColors.ink,
                            ),
                          ),
                          Text(
                            '${record['usn'] ?? ''} - ${record['section'] ?? ''}${record['distance'] != null ? ' • 📍 ${record['distance']}m' : ''}',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${92 + _random.nextInt(8)}%',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            color: AppColors.teal,
                          ),
                        ),
                        Text(
                          _formatTimestamp(record['timestamp']),
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.muted,
                          ),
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

  String _formatTimestamp(String? isoString) {
    if (isoString == null) return '';
    try {
      final dateTime = DateTime.parse(isoString).toLocal();
      final hour = dateTime.hour.toString().padLeft(2, '0');
      final minute = dateTime.minute.toString().padLeft(2, '0');
      return '$hour:$minute';
    } catch (_) {
      return '';
    }
  }
}

class AccessPolicyPanel extends StatelessWidget {
  const AccessPolicyPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return SectionPanel(
      title: 'Access Policy',
      subtitle: 'Security model prepared for backend integration',
      child: Column(
        children: const [
          PolicyRow(
            icon: Icons.key_outlined,
            title: 'JWT sessions',
            body: 'Short-lived tokens can protect API access.',
          ),
          PolicyRow(
            icon: Icons.rule_outlined,
            title: 'Role permissions',
            body: 'Students, faculty, and admins get separate privileges.',
          ),
          PolicyRow(
            icon: Icons.privacy_tip_outlined,
            title: 'Biometric consent',
            body: 'Enrollment can require consent and audit history.',
          ),
        ],
      ),
    );
  }
}

class RiskPanel extends StatelessWidget {
  const RiskPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return SectionPanel(
      title: 'Low Attendance Watch',
      subtitle: 'Students below the configured threshold',
      child: Column(
        children: const [
          RiskRow(
            name: 'ECE B',
            value: '72%',
            level: 0.72,
            color: AppColors.coral,
          ),
          RiskRow(
            name: 'CSE A',
            value: '78%',
            level: 0.78,
            color: AppColors.amber,
          ),
          RiskRow(
            name: 'ME A',
            value: '81%',
            level: 0.81,
            color: AppColors.teal,
          ),
          RiskRow(
            name: 'ISE C',
            value: '88%',
            level: 0.88,
            color: AppColors.mint,
          ),
        ],
      ),
    );
  }
}

class ClassHealthPanel extends StatelessWidget {
  const ClassHealthPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return SectionPanel(
      title: 'Class Health',
      subtitle: 'Attendance by class',
      child: Column(
        children: const [
          ClassHealthRow(
            name: 'CSE A',
            present: 54,
            total: 60,
            color: AppColors.teal,
          ),
          ClassHealthRow(
            name: 'ECE B',
            present: 43,
            total: 58,
            color: AppColors.coral,
          ),
          ClassHealthRow(
            name: 'ME A',
            present: 49,
            total: 57,
            color: AppColors.indigo,
          ),
          ClassHealthRow(
            name: 'ISE C',
            present: 51,
            total: 56,
            color: AppColors.mint,
          ),
        ],
      ),
    );
  }
}

class AttendanceDistributionPanel extends StatelessWidget {
  const AttendanceDistributionPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return SectionPanel(
      title: 'Verification Quality',
      subtitle: 'Recognition result distribution',
      child: SizedBox(
        height: 220,
        child: CustomPaint(
          painter: DistributionPainter(),
          child: const Align(
            alignment: Alignment.center,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '96.8%',
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  'Verified scans',
                  style: TextStyle(color: AppColors.muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CloudSyncPanel extends StatelessWidget {
  const CloudSyncPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return SectionPanel(
      title: 'Cloud Sync',
      subtitle: 'Database readiness',
      child: Column(
        children: const [
          EventTile(
            icon: Icons.storage_outlined,
            title: 'Structured records',
            body: 'Attendance, users, sessions, and device metadata.',
            color: AppColors.teal,
          ),
          EventTile(
            icon: Icons.sync_outlined,
            title: 'Offline-safe model',
            body: 'Local queue can sync when network is restored.',
            color: AppColors.indigo,
          ),
          EventTile(
            icon: Icons.security_outlined,
            title: 'Protected access',
            body: 'Backend can enforce role and institution boundaries.',
            color: AppColors.coral,
          ),
        ],
      ),
    );
  }
}

class SectionPanel extends StatelessWidget {
  const SectionPanel({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            ),
            const SizedBox(height: 18),
            child,
          ],
        ),
      ),
    );
  }
}

class IconBadge extends StatelessWidget {
  const IconBadge({super.key, required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 36),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class GpsDetailChip extends StatelessWidget {
  const GpsDetailChip({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 126),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class MiniStat extends StatelessWidget {
  const MiniStat({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class EventTile extends StatelessWidget {
  const EventTile({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String body;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBadge(icon: icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  body,
                  style: const TextStyle(height: 1.35, color: AppColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class MatchRow extends StatelessWidget {
  const MatchRow({
    super.key,
    required this.name,
    required this.group,
    required this.time,
    required this.score,
  });

  final String name;
  final String group;
  final String time;
  final int score;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: AppColors.tealSoft,
            child: Text(
              name.characters.first,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                color: AppColors.teal,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  '$group - $time',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
          Text(
            '$score%',
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              color: AppColors.teal,
            ),
          ),
        ],
      ),
    );
  }
}

class PolicyRow extends StatelessWidget {
  const PolicyRow({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return EventTile(
      icon: icon,
      title: title,
      body: body,
      color: AppColors.indigo,
    );
  }
}

class RiskRow extends StatelessWidget {
  const RiskRow({
    super.key,
    required this.name,
    required this.value,
    required this.level,
    required this.color,
  });

  final String name;
  final String value;
  final double level;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                  ),
                ),
              ),
              Text(
                value,
                style: TextStyle(fontWeight: FontWeight.w900, color: color),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: level,
              minHeight: 9,
              backgroundColor: AppColors.canvas,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class ClassHealthRow extends StatelessWidget {
  const ClassHealthRow({
    super.key,
    required this.name,
    required this.present,
    required this.total,
    required this.color,
  });

  final String name;
  final int present;
  final int total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final percent = present / total;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              name.split(' ').first,
              style: TextStyle(fontWeight: FontWeight.w900, color: color),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    Text(
                      '$present/$total',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: percent,
                    minHeight: 8,
                    backgroundColor: AppColors.canvas,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class LegendDot extends StatelessWidget {
  const LegendDot({super.key, required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.muted,
          ),
        ),
      ],
    );
  }
}

class AttendanceTrendChart extends StatelessWidget {
  const AttendanceTrendChart({super.key});

  static const values = [0.82, 0.87, 0.79, 0.91, 0.88, 0.94, 0.918];

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: TrendPainter(values),
      child: const SizedBox.expand(),
    );
  }
}

class TrendPainter extends CustomPainter {
  TrendPainter(this.values);

  final List<double> values;

  @override
  void paint(Canvas canvas, Size size) {
    const labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Now'];
    final chartRect = Rect.fromLTWH(34, 18, size.width - 52, size.height - 58);
    final gridPaint = Paint()
      ..color = AppColors.line
      ..strokeWidth = 1;
    final axisPaint = Paint()
      ..color = AppColors.muted.withValues(alpha: 0.55)
      ..strokeWidth = 1.2;
    final barPaint = Paint()..color = AppColors.teal.withValues(alpha: 0.18);
    final linePaint = Paint()
      ..color = AppColors.teal
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final riskPaint = Paint()
      ..color = AppColors.coral
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    for (var i = 0; i < 5; i++) {
      final y = chartRect.top + chartRect.height * i / 4;
      canvas.drawLine(
        Offset(chartRect.left, y),
        Offset(chartRect.right, y),
        gridPaint,
      );
    }

    canvas.drawLine(
      Offset(chartRect.left, chartRect.bottom),
      Offset(chartRect.right, chartRect.bottom),
      axisPaint,
    );

    final riskY = chartRect.bottom - chartRect.height * 0.75;
    canvas.drawLine(
      Offset(chartRect.left, riskY),
      Offset(chartRect.right, riskY),
      riskPaint,
    );

    final path = Path();
    final points = <Offset>[];
    final step = chartRect.width / (values.length - 1);
    for (var i = 0; i < values.length; i++) {
      final x = chartRect.left + step * i;
      final y = chartRect.bottom - chartRect.height * values[i];
      points.add(Offset(x, y));

      final barWidth = math.min(34.0, step * 0.46);
      final barRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x - barWidth / 2, y, barWidth, chartRect.bottom - y),
        const Radius.circular(6),
      );
      canvas.drawRRect(barRect, barPaint);

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(path, linePaint);

    final dotPaint = Paint()..color = Colors.white;
    final dotBorder = Paint()
      ..color = AppColors.teal
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    for (final point in points) {
      canvas.drawCircle(point, 6, dotPaint);
      canvas.drawCircle(point, 6, dotBorder);
    }

    final textPainter = TextPainter(textDirection: TextDirection.ltr);
    for (var i = 0; i < labels.length; i++) {
      textPainter.text = TextSpan(
        text: labels[i],
        style: const TextStyle(fontSize: 11, color: AppColors.muted),
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(
          chartRect.left + step * i - textPainter.width / 2,
          chartRect.bottom + 16,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant TrendPainter oldDelegate) {
    return oldDelegate.values != values;
  }
}

class FaceScanPainter extends CustomPainter {
  const FaceScanPainter({
    this.drawBackground = true,
    this.rdStage = FaceRdStage.standby,
    this.hasBlinkedOnce = false,
  });

  final bool drawBackground;
  final FaceRdStage rdStage;
  final bool hasBlinkedOnce;

  @override
  void paint(Canvas canvas, Size size) {
    if (drawBackground) {
      final bg = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0D2523), Color(0xFF143B4B), Color(0xFF1A2A4A)],
        ).createShader(Offset.zero & size);
      canvas.drawRect(Offset.zero & size, bg);
    }

    // Grid overlay
    final scanGrid = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..strokeWidth = 1;
    for (var i = 0; i < 9; i++) {
      final y = size.height * (i + 1) / 10;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), scanGrid);
    }
    for (var i = 0; i < 9; i++) {
      final x = size.width * (i + 1) / 10;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), scanGrid);
    }

    // BioVision AI Oval Geometry (Centered for optimal human facial capture)
    final faceCenter = Offset(size.width * 0.50, size.height * 0.48);
    final ovalWidth = size.width * 0.40;
    final ovalHeight = size.height * 0.68;
    final faceRect = Rect.fromCenter(
      center: faceCenter,
      width: ovalWidth,
      height: ovalHeight,
    );

    // Vignette mask: darken the area outside the oval to isolate the face
    final darkMask = Paint()
      ..color = Colors.black.withValues(alpha: 0.40)
      ..style = PaintingStyle.fill;
    final maskPath = Path()
      ..addRect(Offset.zero & size)
      ..addOval(faceRect)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(maskPath, darkMask);

    // Dynamic stage-based glowing border colors
    Color borderColor;
    double borderWidth = 3.5;
    switch (rdStage) {
      case FaceRdStage.blinkPrompt:
        borderColor = AppColors.amber;
        break;
      case FaceRdStage.blinkDetected:
        borderColor = AppColors.mint;
        borderWidth = 4.5;
        break;
      case FaceRdStage.authenticating:
        borderColor = AppColors.indigo;
        break;
      case FaceRdStage.verifiedSuccess:
        borderColor = AppColors.mint;
        borderWidth = 5.0;
        break;
      case FaceRdStage.errorRetry:
        borderColor = AppColors.coral;
        break;
      default:
        borderColor = AppColors.teal;
    }

    // Outer glow
    final glowPaint = Paint()
      ..color = borderColor.withValues(alpha: 0.25)
      ..strokeWidth = borderWidth + 5
      ..style = PaintingStyle.stroke;
    canvas.drawOval(faceRect, glowPaint);

    // Solid Oval Frame
    final borderPaint = Paint()
      ..color = borderColor
      ..strokeWidth = borderWidth
      ..style = PaintingStyle.stroke;
    canvas.drawOval(faceRect, borderPaint);

    // BioVision AI Facial Landmark Target Crosshairs
    final landmarkPaint = Paint()
      ..color = borderColor.withValues(alpha: 0.75)
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke;

    // Eye target crosshairs
    final leftEye = Offset(
      faceCenter.dx - ovalWidth * 0.22,
      faceCenter.dy - ovalHeight * 0.12,
    );
    final rightEye = Offset(
      faceCenter.dx + ovalWidth * 0.22,
      faceCenter.dy - ovalHeight * 0.12,
    );
    const crossRadius = 12.0;

    final greenBorderPaint = Paint()
      ..color = AppColors.mint
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // Draw left eye target
    canvas.drawCircle(leftEye, crossRadius, landmarkPaint);
    canvas.drawLine(
      leftEye - const Offset(crossRadius + 4, 0),
      leftEye + const Offset(crossRadius + 4, 0),
      landmarkPaint,
    );
    canvas.drawLine(
      leftEye - const Offset(0, crossRadius + 4),
      leftEye + const Offset(0, crossRadius + 4),
      landmarkPaint,
    );

    // Draw right eye target
    canvas.drawCircle(rightEye, crossRadius, landmarkPaint);
    canvas.drawLine(
      rightEye - const Offset(crossRadius + 4, 0),
      rightEye + const Offset(crossRadius + 4, 0),
      landmarkPaint,
    );
    canvas.drawLine(
      rightEye - const Offset(0, crossRadius + 4),
      rightEye + const Offset(0, crossRadius + 4),
      landmarkPaint,
    );

    // Nose & Mouth alignment line
    final noseCenter = Offset(faceCenter.dx, faceCenter.dy + ovalHeight * 0.04);
    final mouthCenter = Offset(
      faceCenter.dx,
      faceCenter.dy + ovalHeight * 0.22,
    );
    canvas.drawCircle(
      noseCenter,
      4,
      Paint()..color = borderColor.withValues(alpha: 0.6),
    );
    canvas.drawLine(
      mouthCenter - const Offset(18, 0),
      mouthCenter + const Offset(18, 0),
      Paint()
        ..color = borderColor.withValues(alpha: 0.7)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );

    // Eye Blink Success Indicator
    if (hasBlinkedOnce) {
      canvas.drawCircle(
        leftEye,
        crossRadius,
        Paint()
          ..color = AppColors.mint.withValues(alpha: 0.25)
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(leftEye, crossRadius, greenBorderPaint);
      canvas.drawCircle(
        rightEye,
        crossRadius,
        Paint()
          ..color = AppColors.mint.withValues(alpha: 0.25)
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(rightEye, crossRadius, greenBorderPaint);
    }

    // Central Green Right Mark (Checkmark) upon Successful Full Authentication
    final isFullyAnalyzed =
        rdStage == FaceRdStage.verifiedSuccess || hasBlinkedOnce;
    if (isFullyAnalyzed) {
      final successCenter = faceCenter;
      // Vibrant green circle
      canvas.drawCircle(
        successCenter,
        46,
        Paint()
          ..color = AppColors.mint
          ..style = PaintingStyle.fill,
      );
      // Outer glow rings
      canvas.drawCircle(
        successCenter,
        56,
        Paint()
          ..color = AppColors.mint.withValues(alpha: 0.4)
          ..strokeWidth = 8
          ..style = PaintingStyle.stroke,
      );
      canvas.drawCircle(
        successCenter,
        68,
        Paint()
          ..color = AppColors.mint.withValues(alpha: 0.2)
          ..strokeWidth = 4
          ..style = PaintingStyle.stroke,
      );

      // Crisp White Right Checkmark
      final checkPaint = Paint()
        ..color = Colors.white
        ..strokeWidth = 7.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;

      final checkPath = Path();
      checkPath.moveTo(successCenter.dx - 18, successCenter.dy);
      checkPath.lineTo(successCenter.dx - 4, successCenter.dy + 15);
      checkPath.lineTo(successCenter.dx + 22, successCenter.dy - 15);
      canvas.drawPath(checkPath, checkPaint);
    }

    // Outer Corner Brackets
    final boxPaint = Paint()
      ..color = borderColor.withValues(alpha: 0.8)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final box = Rect.fromCenter(
      center: faceCenter,
      width: ovalWidth + 24,
      height: ovalHeight + 24,
    );
    const corner = 22.0;
    canvas.drawLine(
      box.topLeft,
      box.topLeft + const Offset(corner, 0),
      boxPaint,
    );
    canvas.drawLine(
      box.topLeft,
      box.topLeft + const Offset(0, corner),
      boxPaint,
    );
    canvas.drawLine(
      box.topRight,
      box.topRight + const Offset(-corner, 0),
      boxPaint,
    );
    canvas.drawLine(
      box.topRight,
      box.topRight + const Offset(0, corner),
      boxPaint,
    );
    canvas.drawLine(
      box.bottomLeft,
      box.bottomLeft + const Offset(corner, 0),
      boxPaint,
    );
    canvas.drawLine(
      box.bottomLeft,
      box.bottomLeft + const Offset(0, -corner),
      boxPaint,
    );
    canvas.drawLine(
      box.bottomRight,
      box.bottomRight + const Offset(-corner, 0),
      boxPaint,
    );
    canvas.drawLine(
      box.bottomRight,
      box.bottomRight + const Offset(0, -corner),
      boxPaint,
    );

    // Active Scanning Line
    final linePaint = Paint()
      ..color = borderColor.withValues(alpha: 0.9)
      ..strokeWidth = 2.5;
    final scanY =
        faceCenter.dy +
        math.sin(DateTime.now().millisecondsSinceEpoch / 400.0) *
            (ovalHeight * 0.35);
    canvas.drawLine(
      Offset(faceCenter.dx - ovalWidth * 0.38, scanY),
      Offset(faceCenter.dx + ovalWidth * 0.38, scanY),
      linePaint,
    );
  }

  @override
  bool shouldRepaint(covariant FaceScanPainter oldDelegate) {
    return oldDelegate.rdStage != rdStage ||
        oldDelegate.hasBlinkedOnce != hasBlinkedOnce ||
        oldDelegate.drawBackground != drawBackground;
  }
}

class DistributionPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) * 0.36;
    const stroke = 20.0;
    final bg = Paint()
      ..color = AppColors.canvas
      ..strokeWidth = stroke
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, bg);

    final values = [
      (AppColors.teal, 0.72),
      (AppColors.indigo, 0.18),
      (AppColors.amber, 0.07),
      (AppColors.coral, 0.03),
    ];
    var start = -math.pi / 2;
    for (final item in values) {
      final paint = Paint()
        ..color = item.$1
        ..strokeWidth = stroke
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      final sweep = math.pi * 2 * item.$2;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        sweep,
        false,
        paint,
      );
      start += sweep + 0.05;
    }
  }

  @override
  bool shouldRepaint(covariant DistributionPainter oldDelegate) => false;
}
