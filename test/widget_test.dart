import 'package:attendance_analytics/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders attendance analytics dashboard', (tester) async {
    await tester.pumpWidget(const AttendanceAnalyticsApp());

    expect(find.text('Automated Attendance System'), findsOneWidget);
    expect(find.text('Weekly Attendance Trend'), findsOneWidget);
    expect(find.text('Built Scope'), findsNothing);
    expect(find.text('Recognition Pipeline'), findsNothing);
    expect(find.text('Recommended Stack'), findsNothing);
  });
}
