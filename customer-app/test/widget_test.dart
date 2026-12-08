import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustadplace_customer/screens/active_job_screen.dart';
import 'package:ustadplace_customer/theme/ustad_theme.dart';

void main() {
  testWidgets('Customer active job safety screen renders 4-digit PIN', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: UstadTheme.daylight(),
        home: const ActiveJobScreen(
          jobId: 'job-test-1',
          workerId: 'wrk-test-1',
          agreedPkr: 1200,
          startPin: '4829',
        ),
      ),
    );
    expect(find.text('4829'), findsOneWidget);
    expect(find.text('4-DIGIT ARRIVAL START PIN'), findsOneWidget);
  });
}
