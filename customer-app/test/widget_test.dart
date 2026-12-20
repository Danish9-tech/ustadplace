import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustadplace_customer/screens/active_job_screen.dart';
import 'package:ustadplace_customer/screens/customer_auth_screen.dart';
import 'package:ustadplace_customer/screens/radar_home_screen.dart';
import 'package:ustadplace_customer/services/supabase_service.dart';
import 'package:ustadplace_customer/theme/ustad_theme.dart';

void main() {
  testWidgets('Customer active job screen renders confirmed quote & direct pay',
      (tester) async {
    tester.view.physicalSize = const Size(480, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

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
    expect(find.text('CONFIRMED QUOTATION TOTAL'), findsOneWidget);
    expect(find.text('PKR 1200'), findsOneWidget);
    expect(find.text('Direct Payment Method & Status'), findsOneWidget);
  });

  testWidgets('CustomerAuthScreen renders Yango-style Phone and Email signup',
      (tester) async {
    tester.view.physicalSize = const Size(480, 960);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: UstadTheme.daylight(),
        home: CustomerAuthScreen(onAuthenticated: () {}),
      ),
    );
    expect(find.text('ENTER YOUR PHONE NUMBER'), findsOneWidget);
    expect(find.text('Phone (+92)'), findsOneWidget);
    expect(find.text('Email & Password'), findsOneWidget);

    await tester.tap(find.text('Email & Password'));
    await tester.pump();
    expect(find.text('CREATE CUSTOMER ACCOUNT'), findsOneWidget);
    expect(find.text('Create Customer Account'), findsOneWidget);
  });

  testWidgets('RadarHomeScreen renders 5-screen Home with 3x2 grid and GPS bar',
      (tester) async {
    tester.view.physicalSize = const Size(480, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    CustomerSupabaseService.instance.enterDemoSandbox();
    await tester.pumpWidget(
      MaterialApp(
        theme: UstadTheme.daylight(),
        home: RadarHomeScreen(
          isUrdu: false,
          isDark: false,
          onToggleLanguage: () {},
          onToggleTheme: () {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('UstadPlace'), findsOneWidget);
    expect(find.text('What needs fixing today?'), findsOneWidget);
    expect(find.text('What needs fixing? Describe or speak'), findsOneWidget);
    expect(find.text('Choose a service'), findsOneWidget);
    expect(find.text('Online near you'), findsOneWidget);
  });
}
