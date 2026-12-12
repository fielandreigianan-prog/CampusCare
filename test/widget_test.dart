import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_fiel/main.dart';
import 'package:flutter_application_fiel/models/app_notification.dart';
import 'package:flutter_application_fiel/models/incident.dart';
import 'package:flutter_application_fiel/models/user.dart';
import 'package:flutter_application_fiel/screens/main_shell.dart';
import 'package:flutter_application_fiel/services/auth_service.dart';
import 'package:flutter_application_fiel/services/firestore_service.dart';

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

  testWidgets(
      'Technician Staff can register, log in, and land on Technician Dashboard',
      (WidgetTester tester) async {
    final Map<String, ({AppUser user, String password})> mockUsersDb = {};
    final authService = AuthService();

    authService.testSignUpHandler = ({
      required String name,
      required String email,
      required String password,
      required UserRole role,
      String? studentOrEmployeeId,
      String? department,
    }) async {
      final user = AppUser(
        id: 'tech-${mockUsersDb.length + 1}',
        name: name,
        email: email,
        studentOrEmployeeId: studentOrEmployeeId,
        role: role,
        department: department ?? 'CICT Physical Plant & Maintenance',
        token: '',
        createdAt: DateTime(2026, 12, 5),
      );
      mockUsersDb[email] = (user: user, password: password);
      return user;
    };

    authService.testSignInHandler = ({
      required String email,
      required String password,
    }) async {
      final entry = mockUsersDb[email];
      if (entry == null || entry.password != password) {
        throw Exception('Invalid email or password.');
      }
      return entry.user;
    };

    addTearDown(() async {
      authService.testSignUpHandler = null;
      authService.testSignInHandler = null;
      await authService.signOut();
    });

    await tester.pumpWidget(const CampusCareApp());
    await tester.pumpAndSettle();

    // Use the "Sign Up as Technician Staff" option from Sign In
    await tester.ensureVisible(find.text('Sign Up as Technician Staff'));
    await tester.tap(find.text('Sign Up as Technician Staff'));
    await tester.pumpAndSettle();

    // Appropriate Technician Staff registration form is displayed
    expect(find.text('Staff / Technician ID'), findsOneWidget);
    expect(find.text('Maintenance Unit / Trade'), findsOneWidget);
    expect(find.text('Sign Up as Technician Staff'), findsOneWidget);

    // TextFields: 0 = Full Name, 1 = Staff/Tech ID, 2 = Email, 3 = Password
    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(4));
    await tester.enterText(fields.at(0), 'Engr. Marco Reyes');
    await tester.enterText(fields.at(1), 'EMP-CICT-2026');
    await tester.enterText(fields.at(2), 'marco.reyes@catsu.edu.ph');
    await tester.enterText(fields.at(3), 'TechPass123!');

    await tester.ensureVisible(find.text('Sign Up as Technician Staff'));
    await tester.tap(find.text('Sign Up as Technician Staff'));
    await tester.pumpAndSettle();

    // Verify user saved in DB with technician role and employee ID
    final savedRecord = mockUsersDb['marco.reyes@catsu.edu.ph'];
    expect(savedRecord, isNotNull);
    expect(savedRecord!.user.role, UserRole.technician);
    expect(savedRecord.user.studentOrEmployeeId, 'EMP-CICT-2026');

    // Automatically navigated to Technician Dashboard showing technician identity
    expect(find.text('Technician Tasks'), findsOneWidget);
    expect(find.text('Engr. Marco Reyes'), findsOneWidget);
    expect(find.text('Dashboard'), findsNothing);

    // Log out and sign back in with the newly registered technician credentials
    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Mag-sign Out (Sign Out)'));
    await tester.tap(find.text('Mag-sign Out (Sign Out)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm Sign Out').last);
    await tester.pumpAndSettle();

    // Back at Sign In
    expect(find.text('Sign In to CampusCare'), findsOneWidget);
    final signInFields = find.byType(TextField);
    await tester.enterText(signInFields.at(0), 'marco.reyes@catsu.edu.ph');
    await tester.enterText(signInFields.at(1), 'TechPass123!');
    await tester.ensureVisible(find.text('Sign In to CampusCare'));
    await tester.tap(find.text('Sign In to CampusCare'));
    await tester.pumpAndSettle();

    // Automatically redirected back to Technician Dashboard
    expect(find.text('Technician Tasks'), findsOneWidget);
    expect(find.text('Engr. Marco Reyes'), findsOneWidget);
    expect(find.text('Tasks'), findsWidgets);
    expect(find.text('Dashboard'), findsNothing);
  });

  test('Admin self-registration remains restricted in AuthService', () async {
    await expectLater(
      () => AuthService().signUp(
        name: 'Blocked Admin',
        emailOrId: 'admin@catsu.edu.ph',
        password: 'Password123!',
        role: UserRole.admin,
      ),
      throwsA(
        isA<Exception>().having(
          (e) => e.toString(),
          'message',
          contains('Administrator accounts must be provisioned'),
        ),
      ),
    );
  });

  testWidgets('Technician dashboard shows empty state when no real reports exist',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MainShell(
          user: _user(UserRole.technician),
          incidentsStream: Stream.value(const <IncidentReport>[]),
          notificationsStream: Stream.value(const <AppNotification>[]),
          onSignOut: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No assigned tasks yet.'), findsOneWidget);
    expect(find.textContaining('Call Faculty'), findsNothing);
    expect(find.text('0'), findsWidgets);
  });

  testWidgets(
      'End-to-end report flow: User submits -> Technician starts & resolves -> Only original reporter notified -> Still Not Fixed & Confirm Resolved',
      (WidgetTester tester) async {
    final reporter = AppUser(
      id: 'uid-student-1',
      name: 'Juan Student',
      email: 'juan@catsu.edu.ph',
      role: UserRole.student,
      department: 'CICT',
      token: '',
      createdAt: DateTime(2026, 12, 12),
    );
    final otherUser = AppUser(
      id: 'uid-student-2',
      name: 'Other User',
      email: 'other@catsu.edu.ph',
      role: UserRole.student,
      department: 'CICT',
      token: '',
      createdAt: DateTime(2026, 12, 12),
    );
    final technician = AppUser(
      id: 'uid-tech-1',
      name: 'Engr. Marco Reyes',
      email: 'marco.reyes@catsu.edu.ph',
      role: UserRole.technician,
      department: 'CICT Physical Plant & Maintenance',
      token: '',
      createdAt: DateTime(2026, 12, 12),
    );

    final List<IncidentReport> dbIncidents = [];
    final List<AppNotification> dbNotifications = [];
    final incidentsController = StreamController<List<IncidentReport>>.broadcast();
    final notificationsController =
        StreamController<List<AppNotification>>.broadcast();

    void emitAll() {
      incidentsController.add(List<IncidentReport>.from(dbIncidents));
      notificationsController.add(List<AppNotification>.from(dbNotifications));
    }

    final firestore = FirestoreService();
    firestore.testSaveIncidentHandler = (incident) async {
      dbIncidents.removeWhere((i) => i.id == incident.id);
      dbIncidents.add(incident);
      emitAll();
    };
    firestore.testUpdateIncidentHandler = (
      incident,
      updatedBy, {
      String? assignedTechName,
      String? resolutionNotes,
    }) async {
      final idx = dbIncidents.indexWhere((i) => i.id == incident.id);
      if (idx != -1) {
        dbIncidents[idx] = incident;
      }
      if (incident.status == IncidentStatus.resolved &&
          incident.reporterId.isNotEmpty) {
        dbNotifications.insert(
          0,
          AppNotification(
            id: 'notif-${dbNotifications.length + 1}',
            recipientId: incident.reporterId,
            incidentId: incident.id,
            incidentTitle: incident.title,
            location: incident.location,
            senderId: updatedBy,
            senderName: assignedTechName ?? 'Technician Staff',
            type: 'report_resolved',
            title: 'Report #${incident.id} Marked as Resolved',
            message:
                '${assignedTechName ?? 'Technician Staff'} has marked "${incident.title}" as resolved. Please confirm whether the issue has actually been fixed.',
            actionStatus: 'pending',
            isRead: false,
            createdAt: DateTime(2026, 12, 12, 12, 30),
          ),
        );
      }
      emitAll();
    };
    firestore.testRespondToResolutionHandler = ({
      required AppNotification notification,
      required AppUser reporter,
      required bool isConfirmed,
      String? feedback,
    }) async {
      final idx = dbIncidents.indexWhere((i) => i.id == notification.incidentId);
      if (idx != -1) {
        final inc = dbIncidents[idx];
        inc.status =
            isConfirmed ? IncidentStatus.resolved : IncidentStatus.inProgress;
        inc.verificationStatus =
            isConfirmed ? 'confirmed' : 'needsFollowUp';
        inc.reporterFeedback = feedback;
      }
      final nIdx = dbNotifications.indexWhere((n) => n.id == notification.id);
      if (nIdx != -1) {
        dbNotifications[nIdx] = AppNotification(
          id: notification.id,
          recipientId: notification.recipientId,
          incidentId: notification.incidentId,
          incidentTitle: notification.incidentTitle,
          location: notification.location,
          senderId: notification.senderId,
          senderName: notification.senderName,
          type: notification.type,
          title: notification.title,
          message: notification.message,
          actionStatus: isConfirmed ? 'confirmed' : 'not_fixed',
          isRead: true,
          createdAt: notification.createdAt,
        );
      }
      if (!isConfirmed) {
        dbNotifications.insert(
          0,
          AppNotification(
            id: 'notif-${dbNotifications.length + 1}',
            recipientId: notification.senderId,
            incidentId: notification.incidentId,
            incidentTitle: notification.incidentTitle,
            location: notification.location,
            senderId: reporter.id,
            senderName: reporter.name,
            type: 'follow_up_requested',
            title: 'Follow-Up Required: #${notification.incidentId}',
            message:
                '${reporter.name} reported that "${notification.incidentTitle}" is still not fixed and needs follow-up.',
            actionStatus: 'none',
            isRead: false,
            createdAt: DateTime(2026, 12, 12, 12, 35),
          ),
        );
      }
      emitAll();
    };

    addTearDown(() async {
      firestore.testSaveIncidentHandler = null;
      firestore.testUpdateIncidentHandler = null;
      firestore.testRespondToResolutionHandler = null;
      await incidentsController.close();
      await notificationsController.close();
    });

    // 1. User opens dashboard & submits a real report
    await tester.pumpWidget(
      MaterialApp(
        home: MainShell(
          user: reporter,
          incidentsStream: incidentsController.stream
              .map((all) => all.where((i) => i.reporterId == reporter.id).toList()),
          notificationsStream: notificationsController.stream
              .map((all) => all.where((n) => n.recipientId == reporter.id).toList()),
          onSignOut: () {},
        ),
      ),
    );
    emitAll();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Report').last);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'CICT Room 302');
    await tester.enterText(
      find.byType(TextField).at(2),
      'Ceiling projector flickers during afternoon classes.',
    );
    await tester.ensureVisible(find.text('Submit Facility Ticket'));
    await tester.tap(find.text('Submit Facility Ticket'));
    await tester.pumpAndSettle();

    expect(dbIncidents, hasLength(1));
    expect(dbIncidents.first.reporterId, reporter.id);
    expect(dbIncidents.first.status, IncidentStatus.pending);

    await tester.tap(find.text('Return to Dashboard'));
    await tester.pumpAndSettle();

    // 2. Technician logs in & sees the real report on Technician Dashboard
    await tester.pumpWidget(
      MaterialApp(
        home: MainShell(
          user: technician,
          incidentsStream: incidentsController.stream.map((all) => all
              .where((i) =>
                  i.assignedTechId == technician.id || i.assignedTechId.isEmpty)
              .toList()),
          notificationsStream: notificationsController.stream.map((all) =>
              all.where((n) => n.recipientId == technician.id).toList()),
          onSignOut: () {},
        ),
      ),
    );
    emitAll();
    await tester.pumpAndSettle();

    expect(find.text('CICT 2nd Floor • CICT Room 302'), findsOneWidget);
    expect(
      find.text('Ceiling projector flickers during afternoon classes.'),
      findsOneWidget,
    );
    expect(find.textContaining('Call Faculty'), findsNothing);

    // 3. Technician starts the task (Pending -> In Progress)
    await tester.ensureVisible(find.text('Start Task'));
    await tester.tap(find.text('Start Task'));
    await tester.pumpAndSettle();

    expect(dbIncidents.first.status, IncidentStatus.inProgress);
    expect(dbIncidents.first.assignedTechId, technician.id);

    // 4. Technician marks the report as Resolved
    await tester.ensureVisible(find.text('Mark as Resolved'));
    await tester.tap(find.text('Mark as Resolved'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm Resolved'));
    await tester.pumpAndSettle();

    expect(dbIncidents.first.status, IncidentStatus.resolved);
    expect(dbIncidents.first.verificationStatus, 'awaitingConfirmation');

    // Only original reporter gets notified (NOT other users)
    expect(
      dbNotifications.where((n) => n.recipientId == reporter.id),
      hasLength(1),
    );
    expect(
      dbNotifications.where((n) => n.recipientId == otherUser.id),
      isEmpty,
    );

    // 5. Log in as unrelated user -> zero notifications
    await tester.pumpWidget(
      MaterialApp(
        home: MainShell(
          user: otherUser,
          incidentsStream: incidentsController.stream
              .map((all) => all.where((i) => i.reporterId == otherUser.id).toList()),
          notificationsStream: notificationsController.stream
              .map((all) => all.where((n) => n.recipientId == otherUser.id).toList()),
          onSignOut: () {},
        ),
      ),
    );
    emitAll();
    await tester.pumpAndSettle();
    expect(find.text('Report Notifications'), findsNothing);
    expect(find.text('Confirm Resolved'), findsNothing);

    // 6. Log back in as original reporter -> sees notification & clicks Still Not Fixed
    await tester.pumpWidget(
      MaterialApp(
        home: MainShell(
          user: reporter,
          incidentsStream: incidentsController.stream
              .map((all) => all.where((i) => i.reporterId == reporter.id).toList()),
          notificationsStream: notificationsController.stream
              .map((all) => all.where((n) => n.recipientId == reporter.id).toList()),
          onSignOut: () {},
        ),
      ),
    );
    emitAll();
    await tester.pumpAndSettle();

    expect(find.text('Report Notifications'), findsOneWidget);
    expect(find.text('Confirm Resolved'), findsOneWidget);
    expect(find.text('Still Not Fixed'), findsOneWidget);

    await tester.ensureVisible(find.text('Still Not Fixed'));
    await tester.tap(find.text('Still Not Fixed'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send Follow-Up'));
    await tester.pumpAndSettle();

    expect(dbIncidents.first.status, IncidentStatus.inProgress);
    expect(dbIncidents.first.verificationStatus, 'needsFollowUp');
    expect(find.text('Follow-Up Needed'), findsOneWidget);
    expect(
      dbNotifications.where(
        (n) =>
            n.recipientId == technician.id && n.type == 'follow_up_requested',
      ),
      hasLength(1),
    );

    // 7. Technician marks resolved again, reporter clicks Confirm Resolved
    await tester.pumpWidget(
      MaterialApp(
        home: MainShell(
          user: technician,
          incidentsStream: incidentsController.stream.map((all) => all
              .where((i) =>
                  i.assignedTechId == technician.id || i.assignedTechId.isEmpty)
              .toList()),
          notificationsStream: notificationsController.stream.map((all) =>
              all.where((n) => n.recipientId == technician.id).toList()),
          onSignOut: () {},
        ),
      ),
    );
    emitAll();
    await tester.pumpAndSettle();

    expect(find.text('Follow-Up Needed'), findsOneWidget);
    await tester.ensureVisible(find.text('Mark as Resolved'));
    await tester.tap(find.text('Mark as Resolved'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm Resolved'));
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      MaterialApp(
        home: MainShell(
          user: reporter,
          incidentsStream: incidentsController.stream
              .map((all) => all.where((i) => i.reporterId == reporter.id).toList()),
          notificationsStream: notificationsController.stream
              .map((all) => all.where((n) => n.recipientId == reporter.id).toList()),
          onSignOut: () {},
        ),
      ),
    );
    emitAll();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Confirm Resolved'));
    await tester.tap(find.text('Confirm Resolved'));
    await tester.pumpAndSettle();

    expect(dbIncidents.first.status, IncidentStatus.resolved);
    expect(dbIncidents.first.verificationStatus, 'confirmed');
    expect(find.text('Verified Resolved'), findsOneWidget);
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
