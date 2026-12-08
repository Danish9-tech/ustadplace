import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustadplace_pro/screens/pro_active_job_screen.dart';

void main() {
  testWidgets('Pro active job screen renders idle prompt when unassigned', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ProActiveJobScreen(),
        ),
      ),
    );
    expect(
      find.textContaining('No active job assigned right now'),
      findsOneWidget,
    );
  });
}
