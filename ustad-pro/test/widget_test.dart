import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustadplace_pro/screens/pro_active_job_screen.dart';
import 'package:ustadplace_pro/screens/pro_splash_and_auth.dart';
import 'package:ustadplace_pro/theme/pro_theme.dart';

void main() {
  testWidgets('Pro active job screen renders idle prompt when unassigned', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ProTheme.light(),
        home: const Scaffold(
          body: ProActiveJobScreen(),
        ),
      ),
    );
    expect(
      find.textContaining('No active job assigned right now'),
      findsOneWidget,
    );
  });

  testWidgets('Pro auth screen displays universal phone OTP & email login without demo sandbox', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ProTheme.light(),
        home: ProAuthScreen(onAuthenticated: () {}),
      ),
    );
    expect(find.text('Sign in with your registered phone'), findsOneWidget);
    expect(find.text('Phone (+92)'), findsOneWidget);
    expect(find.text('Email & Password'), findsOneWidget);
    expect(find.text('Explore Live Demo Sandbox'), findsNothing);
  });
}
