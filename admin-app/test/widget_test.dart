import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustadplace_admin/screens/admin_auth_screen.dart';
import 'package:ustadplace_admin/screens/admin_fleet_and_jobs.dart';
import 'package:ustadplace_admin/screens/admin_operations_tabs.dart';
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
      'AdminShellScreen & Command Center render 1:1 dark Operations Console UI',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 3600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(() => AdminThemeController.instance.setDark(false));

    AdminSupabaseService.instance.enterDemoSandbox();
    await tester.pumpWidget(
      MaterialApp(
        theme: AdminTheme.light(),
        home: AdminShellScreen(onSignedOut: () {}),
      ),
    );

    // Dark sidebar groups & 1:1 items
    expect(find.text('WORK QUEUES'), findsOneWidget);
    expect(find.text('Command Center'), findsNWidgets(2));
    expect(find.text('KYC Review'), findsOneWidget);
    expect(find.text('Payment Approvals'), findsOneWidget);
    expect(find.text('Support & SOS'), findsOneWidget);
    expect(find.text('Review Moderation'), findsOneWidget);
    expect(find.text('Live Dispatch'), findsOneWidget);
    expect(find.text('Zones & Trades'), findsOneWidget);
    expect(find.text('Pass Ledger'), findsOneWidget);
    expect(find.text('Revenue'), findsOneWidget);
    expect(find.text('Broadcasts'), findsOneWidget);
    expect(find.text('Admins & Roles'), findsOneWidget);
    expect(find.text('Audit Log'), findsOneWidget);
    expect(find.text('Ctrl+K'), findsOneWidget);

    // Top-bar utility icons (bell, contrast toggle, sidebar collapse)
    expect(find.byIcon(Icons.notifications_none), findsOneWidget);
    expect(find.byIcon(Icons.dark_mode_outlined), findsOneWidget);
    expect(find.byIcon(Icons.menu_open_rounded), findsOneWidget);

    // Command Center triage, 6 KPIs, map, 30D GMV toggle, charts, dispatch & sync feeds
    expect(find.text('USTADPLACE OPERATIONS CONSOLE'), findsOneWidget);
    expect(find.text('NEEDS MY ACTION NOW'), findsOneWidget);
    expect(find.text('KYC Verification Pending'), findsOneWidget);
    expect(find.text('Open Jobs With No Bids (>10m)'), findsOneWidget);
    expect(find.text('Verified Ustads'), findsOneWidget);
    expect(find.text('Open Jobs'), findsOneWidget);
    expect(find.text('Active Jobs'), findsOneWidget);
    expect(find.text('Completed GMV'), findsOneWidget);
    expect(find.text('Pass Revenue'), findsOneWidget);
    expect(find.text('Live Field Map — Online Technicians & Open Jobs'), findsOneWidget);
    expect(find.text('Google Map'), findsOneWidget);
    expect(find.text('Satellite'), findsOneWidget);
    expect(find.text('Radar'), findsOneWidget);
    expect(find.text('Active Areas'), findsOneWidget);
    expect(find.text('GMV by Day (30d)'), findsOneWidget);
    expect(find.text('7D'), findsOneWidget);
    expect(find.text('30D'), findsOneWidget);
    expect(find.text('90D'), findsOneWidget);
    expect(find.text('ALL'), findsOneWidget);
    expect(find.text('Jobs by Status'), findsOneWidget);
    expect(find.text('Jobs by Trade'), findsOneWidget);
    expect(find.text('Live Dispatch Feed'), findsOneWidget);
    expect(find.text('Save filter'), findsOneWidget);
    expect(find.text('Export CSV'), findsOneWidget);
    expect(find.text('Operations checklist'), findsOneWidget);
    expect(find.text('Live App Duty & Field Sync'), findsOneWidget);
    expect(find.text('Recent Admin Audit Log'), findsOneWidget);
    expect(find.text('Full Audit Log →'), findsOneWidget);

    // Light mode default + toggle to Dark mode and back
    expect(AdminThemeController.instance.isDark, isFalse);
    await tester.tap(find.byIcon(Icons.dark_mode_outlined));
    await tester.pump();
    expect(AdminThemeController.instance.isDark, isTrue);
    expect(find.byIcon(Icons.light_mode_outlined), findsOneWidget);
    await tester.tap(find.byIcon(Icons.light_mode_outlined));
    await tester.pump();
    expect(AdminThemeController.instance.isDark, isFalse);

    // Toggle Active Areas -> All Areas on Live Field Map
    await tester.tap(find.text('Active Areas'));
    await tester.pump();
    expect(find.text('All Areas'), findsOneWidget);

    // Collapse sidebar to icon rail
    await tester.tap(find.byIcon(Icons.menu_open_rounded));
    await tester.pump();
    expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
    expect(find.text('Command Center'), findsOneWidget);
  });

  testWidgets('Operations screens render Revenue, Zones, and Audit Log in demo mode',
      (tester) async {
    AdminSupabaseService.instance.enterDemoSandbox();
    await tester.pumpWidget(
      MaterialApp(
        theme: AdminTheme.light(),
        home: const Scaffold(body: AdminRevenueTab()),
      ),
    );
    expect(find.text('Revenue & Unit Economics'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: AdminTheme.light(),
        home: const Scaffold(body: AdminAuditLogTab()),
      ),
    );
    expect(find.text('Admin Audit Log'), findsOneWidget);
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
