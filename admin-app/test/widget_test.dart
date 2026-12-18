import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustadplace_admin/screens/admin_auth_screen.dart';
import 'package:ustadplace_admin/screens/admin_fleet_and_jobs.dart';
import 'package:ustadplace_admin/screens/admin_overview_and_controls.dart';
import 'package:ustadplace_admin/screens/admin_shell_screen.dart';
import 'package:ustadplace_admin/services/admin_supabase_service.dart';
import 'package:ustadplace_admin/theme/admin_theme.dart';

void main() {
  testWidgets(
      'AdminAuthScreen renders login fields and Explore Live Admin Demo CTA',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AdminTheme.light(),
        home: AdminAuthScreen(onAuthenticated: () {}),
      ),
    );
    expect(find.text('UstadPlace Admin'), findsOneWidget);
    expect(find.text('Sign In to Admin Command'), findsOneWidget);
    expect(find.text('Explore Live Admin Demo'), findsOneWidget);
  });

  testWidgets(
      'AdminShellScreen & Command Center render dark sidebar, triage cards, map, charts, and dispatch feed',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    AdminSupabaseService.instance.enterDemoSandbox();
    await tester.pumpWidget(
      MaterialApp(
        theme: AdminTheme.light(),
        home: AdminShellScreen(onSignedOut: () {}),
      ),
    );
    await tester.pump();

    // Dark sidebar groups & items
    expect(find.text('Operations Console'), findsOneWidget);
    expect(find.text('WORK QUEUES'), findsOneWidget);
    expect(find.text('Command Center'), findsNWidgets(2));
    expect(find.text('KYC Review'), findsOneWidget);
    expect(find.text('Pass Approvals'), findsOneWidget);

    // Command Center triage, KPIs, map, charts, feed
    expect(find.text('USTADPLACE OPERATIONS CONSOLE'), findsOneWidget);
    expect(find.text('NEEDS MY ACTION NOW'), findsOneWidget);
    expect(find.text('KYC Verification Pending'), findsOneWidget);
    expect(find.text('Open Jobs With No Bids >10m'), findsOneWidget);
    expect(find.text('Verified Ustads'), findsOneWidget);
    expect(find.text('Pass Revenue'), findsOneWidget);
    expect(find.text('Live Field Map'), findsOneWidget);
    expect(find.text('GMV by Day (7d)'), findsOneWidget);
    expect(find.text('Jobs by Status'), findsOneWidget);
    expect(find.text('Jobs by Trade'), findsOneWidget);
    expect(find.text('Live Dispatch Feed'), findsOneWidget);
    expect(find.text('Export CSV'), findsOneWidget);
    expect(find.text('Operations checklist'), findsOneWidget);
  });

  testWidgets('AdminControlsTab renders Global App Switches in demo mode',
      (tester) async {
    AdminSupabaseService.instance.enterDemoSandbox();
    await tester.pumpWidget(
      MaterialApp(
        theme: AdminTheme.light(),
        home: Scaffold(
          body: AdminControlsTab(onSignedOut: () {}),
        ),
      ),
    );
    expect(find.text('Global App Switches'), findsOneWidget);
    expect(find.text('10s Auto-Dispatch Ring'), findsOneWidget);
    expect(find.text('Require CNIC KYC to Bid'), findsOneWidget);
  });

  testWidgets('AdminTechniciansTab renders technician roster in demo mode',
      (tester) async {
    AdminSupabaseService.instance.enterDemoSandbox();
    await tester.pumpWidget(
      MaterialApp(
        theme: AdminTheme.light(),
        home: const Scaffold(
          body: AdminTechniciansTab(initialSegment: 0),
        ),
      ),
    );
    expect(find.text('Ansar Ahmed'), findsOneWidget);
    expect(find.text('Kamran Plumber'), findsOneWidget);
  });

  testWidgets(
      'AdminCustomersTab renders customers only and excludes technicians',
      (tester) async {
    AdminSupabaseService.instance.enterDemoSandbox();
    await tester.pumpWidget(
      MaterialApp(
        theme: AdminTheme.light(),
        home: const Scaffold(
          body: AdminCustomersTab(initialSegment: 0),
        ),
      ),
    );
    expect(find.text('Bilal Raza'), findsOneWidget);
    expect(find.text('Ansar Ahmed'), findsNothing);
  });

  testWidgets('AdminPassesTab renders pending payment request in demo mode',
      (tester) async {
    AdminSupabaseService.instance.enterDemoSandbox();
    await tester.pumpWidget(
      MaterialApp(
        theme: AdminTheme.light(),
        home: const Scaffold(
          body: AdminPassesTab(initialSegment: 0),
        ),
      ),
    );
    expect(find.text('Ref: TID-88492014'), findsOneWidget);
  });

  testWidgets('AdminReviewsSosTab renders SOS tickets in demo mode',
      (tester) async {
    AdminSupabaseService.instance.enterDemoSandbox();
    await tester.pumpWidget(
      MaterialApp(
        theme: AdminTheme.light(),
        home: const Scaffold(
          body: AdminReviewsSosTab(initialSegment: 1),
        ),
      ),
    );
    expect(find.text('Confirm ETA before technician arrives'), findsOneWidget);
  });
}
