import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_fiel/main.dart';
import 'package:flutter_application_fiel/models/incident.dart';
import 'package:flutter_application_fiel/models/user.dart';
import 'package:flutter_application_fiel/screens/main_shell.dart';

void main() {
  test('Firestore-loaded incident timelines accept follow-up entries', () {
    final incident = IncidentReport.fromJson({
      'id': 'report-1',
      'status': 'pending',
    });

    incident.timeline.add(
      const TimelineStep(
        stepNumber: 1,
        title: 'Follow-Up Added',
        timestamp: 'Just now',
        description: 'Inspection completed.',
        actor: 'Test User',
        isCompleted: true,
      ),
    );

    expect(incident.timeline, hasLength(1));
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('App opens Sign In with empty fields and no autofill',
      (WidgetTester tester) async {
    await tester.pumpWidget(const CampusCareApp());
    await tester.pumpAndSettle();

    expect(find.text('Sign In to CampusCare'), findsOneWidget);
    var fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
    expect(fields, hasLength(2));
    expect(fields.every((field) => field.controller?.text.isEmpty ?? true), isTrue);
    expect(fields.every((field) => field.autofillHints?.isEmpty ?? true), isTrue);

    await tester.tap(find.text('Sign Up').first);
    await tester.pumpAndSettle();

    fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
    expect(fields, hasLength(3));
    expect(fields.every((field) => field.controller?.text.isEmpty ?? true), isTrue);
    expect(fields.every((field) => field.autofillHints?.isEmpty ?? true), isTrue);
  });

  testWidgets('Switching authentication mode clears all entered values',
      (WidgetTester tester) async {
    await tester.pumpWidget(const CampusCareApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign Up').first);
    await tester.pumpAndSettle();

    final fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
    await tester.enterText(find.byType(TextField).at(0), 'New User');
    await tester.enterText(find.byType(TextField).at(1), 'new.user@example.com');
    await tester.enterText(find.byType(TextField).at(2), 'not-a-saved-password');
    await tester.ensureVisible(find.text('Sign In').first);
    await tester.tap(find.text('Sign In').first);
    await tester.pumpAndSettle();

    expect(fields.every((field) => field.controller?.text.isEmpty ?? true), isTrue);
  });

  testWidgets('User navigation excludes technician tasks',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MainShell(
          user: _user(UserRole.student),
          onSignOut: () {},
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Dashboard'), findsWidgets);
    expect(find.text('Report'), findsWidgets);
    expect(find.text('Profile'), findsWidgets);
    expect(find.text('Tasks'), findsNothing);
  });

  testWidgets('Technician navigation excludes user-only pages',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MainShell(
          user: _user(UserRole.technician),
          onSignOut: () {},
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Tasks'), findsWidgets);
    expect(find.text('Profile'), findsWidgets);
    expect(find.text('Dashboard'), findsNothing);
    expect(find.text('Report'), findsNothing);
  });
}

AppUser _user(UserRole role) => AppUser(
      id: 'test-uid',
      name: 'Test User',
      email: 'test@example.com',
      role: role,
      department: 'CICT',
      token: '',
      createdAt: DateTime(2026),
    );
