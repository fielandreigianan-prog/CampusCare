import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../models/app_notification.dart';
import '../models/email_message.dart';
import '../models/incident.dart';
import '../models/user.dart';

class FirestoreService {
  static final FirestoreService _instance = FirestoreService._internal();
  factory FirestoreService() => _instance;
  FirestoreService._internal();

  /// Optional test overrides so end-to-end flows can be tested without live Firebase.
  @visibleForTesting
  Future<void> Function(IncidentReport incident)? testSaveIncidentHandler;

  @visibleForTesting
  Future<void> Function(
    IncidentReport incident,
    String updatedBy, {
    String? assignedTechName,
    String? resolutionNotes,
  })? testUpdateIncidentHandler;

  @visibleForTesting
  Future<void> Function({
    required AppNotification notification,
    required AppUser reporter,
    required bool isConfirmed,
    String? feedback,
  })? testRespondToResolutionHandler;

  /// Check whether Firebase app is successfully initialized
  bool get isFirebaseAvailable {
    try {
      return Firebase.apps.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  FirebaseFirestore? get _db {
    if (!isFirebaseAvailable) return null;
    try {
      return FirebaseFirestore.instance;
    } catch (_) {
      return null;
    }
  }

  // -------------------------------------------------------------
  // USER PROFILES
  // -------------------------------------------------------------

  /// Saves or updates user profile in Cloud Firestore
  Future<void> saveUserProfile(AppUser user) async {
    final db = _db;
    if (db == null) throw Exception('Database is unavailable. Please try again later.');
    await db.collection('users').doc(user.id).set(
          user.toJson(),
          SetOptions(merge: true),
        );
  }

  /// Fetches user profile from Cloud Firestore by userId
  Future<AppUser?> getUserProfile(String userId) async {
    final db = _db;
    if (db == null) throw Exception('Database is unavailable. Please try again later.');
    final doc = await db.collection('users').doc(userId).get();
    if (doc.exists && doc.data() != null) {
      return AppUser.fromJson(doc.data()!);
    }
    return null;
  }

  // -------------------------------------------------------------
  // INCIDENTS / WORK ORDERS
  // -------------------------------------------------------------

  /// Saves a new incident report to Firestore
  Future<void> saveIncident(IncidentReport incident) async {
    if (testSaveIncidentHandler != null) {
      await testSaveIncidentHandler!(incident);
      return;
    }

    final db = _db;
    if (db == null) throw Exception('Database is unavailable. Please try again later.');
    await db.collection('incidents').doc(incident.id).set(
      {
        'id': incident.id,
        'title': incident.title,
        'description': incident.description,
        'location': incident.location,
        'floor': incident.floor,
        'room': incident.room,
        'fixture': incident.fixture,
        'category': incident.category,
        'status': incident.status.name,
        'urgency': incident.urgency.name,
        'reportedBy': incident.reportedBy,
        'reporterId': incident.reporterId,
        'reporterRole': incident.reporterRole,
        'isMyReport': incident.isMyReport,
        'isAnonymous': incident.isAnonymous,
        'assignedTech': incident.assignedTech,
        'assignedTechId': incident.assignedTechId,
        'timeAgo': incident.timeAgo,
        'createdTime': incident.createdTime,
        'partsUsed': incident.partsUsed,
        'equipmentTag': incident.equipmentTag,
        'hardwareModel': incident.hardwareModel,
        'imageUrl': incident.imageUrl,
        'verificationStatus': incident.verificationStatus,
        'resolutionNotes': incident.resolutionNotes,
        'reporterFeedback': incident.reporterFeedback,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Stream<List<IncidentReport>>? streamUserIncidents(String userId) {
    final db = _db;
    if (db == null) return null;
    return db
        .collection('incidents')
        .where('reporterId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((document) => IncidentReport.fromJson(document.data()))
          .toList();
      list.sort(_compareIncidentsNewestFirst);
      return list;
    });
  }

  /// Streams real facility reports visible to a technician:
  /// - Reports assigned specifically to this technician
  /// - Unassigned open reports waiting for pickup
  Stream<List<IncidentReport>>? streamTechnicianTasks(String technicianId) {
    final db = _db;
    if (db == null) return null;
    return db.collection('incidents').snapshots().map((snapshot) {
      final list = snapshot.docs
          .map((document) => IncidentReport.fromJson(document.data()))
          .where((incident) =>
              incident.assignedTechId == technicianId ||
              incident.assignedTechId.isEmpty)
          .toList();
      list.sort(_compareIncidentsNewestFirst);
      return list;
    });
  }

  int _compareIncidentsNewestFirst(IncidentReport a, IncidentReport b) {
    final da = a.createdDateTime;
    final db = b.createdDateTime;
    if (da != null && db != null) {
      return db.compareTo(da);
    }
    return b.id.compareTo(a.id);
  }

  Future<void> updateIncident(
    IncidentReport incident,
    String updatedBy, {
    String? assignedTechName,
    String? resolutionNotes,
  }) async {
    if (testUpdateIncidentHandler != null) {
      await testUpdateIncidentHandler!(
        incident,
        updatedBy,
        assignedTechName: assignedTechName,
        resolutionNotes: resolutionNotes,
      );
      return;
    }

    final db = _db;
    if (db == null) throw Exception('Database is unavailable. Please try again later.');

    final techId = incident.assignedTechId.isNotEmpty
        ? incident.assignedTechId
        : updatedBy;
    final techName = (assignedTechName != null && assignedTechName.isNotEmpty)
        ? assignedTechName
        : incident.assignedTech;

    final isResolved = incident.status == IncidentStatus.resolved;
    final nextVerificationStatus = isResolved
        ? (incident.verificationStatus == 'confirmed'
            ? 'confirmed'
            : 'awaitingConfirmation')
        : (incident.verificationStatus == 'needsFollowUp'
            ? 'needsFollowUp'
            : 'none');

    final updateData = <String, dynamic>{
      'status': incident.status.name,
      'partsUsed': incident.partsUsed,
      'assignedTechId': techId,
      'assignedTech': techName,
      'verificationStatus': nextVerificationStatus,
      'updatedBy': updatedBy,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (resolutionNotes != null && resolutionNotes.trim().isNotEmpty) {
      updateData['resolutionNotes'] = resolutionNotes.trim();
    }
    if (isResolved) {
      updateData['resolvedAt'] = FieldValue.serverTimestamp();
    }

    await db.collection('incidents').doc(incident.id).update(updateData);

    // Notify ONLY the original reporter when the technician marks it Resolved
    if (isResolved &&
        incident.reporterId.isNotEmpty &&
        nextVerificationStatus == 'awaitingConfirmation') {
      await _createTargetedNotification(
        db: db,
        recipientId: incident.reporterId,
        incidentId: incident.id,
        incidentTitle: incident.title,
        location: incident.location,
        senderId: updatedBy,
        senderName: techName.isNotEmpty ? techName : 'Technician Staff',
        type: 'report_resolved',
        title: 'Report #${incident.id} Marked as Resolved',
        message:
            '${techName.isNotEmpty ? techName : 'Technician Staff'} has marked "${incident.title}" as resolved. Please confirm whether the issue has actually been fixed.',
        actionStatus: 'pending',
      );
    }
  }

  // -------------------------------------------------------------
  // TARGETED USER & TECHNICIAN NOTIFICATIONS
  // -------------------------------------------------------------

  Stream<List<AppNotification>>? streamUserNotifications(String userId) {
    final db = _db;
    if (db == null) return null;
    return db
        .collection('notifications')
        .where('recipientId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => AppNotification.fromJson(doc.data()))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<void> markNotificationRead(String notificationId) async {
    final db = _db;
    if (db == null) return;
    await db
        .collection('notifications')
        .doc(notificationId)
        .update({'isRead': true});
  }

  Future<void> respondToResolution({
    required AppNotification notification,
    required AppUser reporter,
    required bool isConfirmed,
    String? feedback,
  }) async {
    if (testRespondToResolutionHandler != null) {
      await testRespondToResolutionHandler!(
        notification: notification,
        reporter: reporter,
        isConfirmed: isConfirmed,
        feedback: feedback,
      );
      return;
    }

    final db = _db;
    if (db == null) throw Exception('Database is unavailable. Please try again later.');

    final incidentRef = db.collection('incidents').doc(notification.incidentId);
    final incidentSnap = await incidentRef.get();
    final incidentData = incidentSnap.data();
    final assignedTechId =
        (incidentData?['assignedTechId'] as String? ?? '').isNotEmpty
            ? incidentData!['assignedTechId'] as String
            : notification.senderId;

    await incidentRef.update({
      'status': isConfirmed
          ? IncidentStatus.resolved.name
          : (assignedTechId.isNotEmpty
              ? IncidentStatus.inProgress.name
              : IncidentStatus.pending.name),
      'verificationStatus': isConfirmed ? 'confirmed' : 'needsFollowUp',
      if (feedback != null && feedback.trim().isNotEmpty)
        'reporterFeedback': feedback.trim(),
      'updatedBy': reporter.id,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await db.collection('notifications').doc(notification.id).update({
      'actionStatus': isConfirmed ? 'confirmed' : 'not_fixed',
      'isRead': true,
    });

    // Notify the assigned technician ONLY
    if (assignedTechId.isNotEmpty) {
      if (isConfirmed) {
        await _createTargetedNotification(
          db: db,
          recipientId: assignedTechId,
          incidentId: notification.incidentId,
          incidentTitle: notification.incidentTitle,
          location: notification.location,
          senderId: reporter.id,
          senderName: reporter.name,
          type: 'report_confirmed',
          title: 'Resolution Confirmed: #${notification.incidentId}',
          message:
              '${reporter.name} confirmed that "${notification.incidentTitle}" has been fixed.',
          actionStatus: 'confirmed',
        );
      } else {
        await _createTargetedNotification(
          db: db,
          recipientId: assignedTechId,
          incidentId: notification.incidentId,
          incidentTitle: notification.incidentTitle,
          location: notification.location,
          senderId: reporter.id,
          senderName: reporter.name,
          type: 'follow_up_requested',
          title: 'Follow-Up Required: #${notification.incidentId}',
          message:
              '${reporter.name} reported that "${notification.incidentTitle}" is still not fixed and needs follow-up.${(feedback != null && feedback.trim().isNotEmpty) ? ' Note: ${feedback.trim()}' : ''}',
          actionStatus: 'none',
        );
      }
    }
  }

  Future<void> _createTargetedNotification({
    required FirebaseFirestore db,
    required String recipientId,
    required String incidentId,
    required String incidentTitle,
    required String location,
    required String senderId,
    required String senderName,
    required String type,
    required String title,
    required String message,
    required String actionStatus,
  }) async {
    final docRef = db.collection('notifications').doc();
    await docRef.set({
      'id': docRef.id,
      'recipientId': recipientId,
      'incidentId': incidentId,
      'incidentTitle': incidentTitle,
      'location': location,
      'senderId': senderId,
      'senderName': senderName,
      'type': type,
      'title': title,
      'message': message,
      'actionStatus': actionStatus,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // -------------------------------------------------------------
  // EMAILS / NOTIFICATIONS
  // -------------------------------------------------------------

  /// Saves an email message to Firestore
  Future<void> saveEmail(EmailMessage email) async {
    final db = _db;
    if (db == null) return;
    try {
      await db.collection('emails').doc(email.id).set(
        email.toJson(),
        SetOptions(merge: true),
      );
    } catch (e) {
      debugPrint('Firestore saveEmail notice: $e');
    }
  }

  /// Syncs seed emails if Firestore emails collection is empty
  Future<void> syncSeedEmails(List<EmailMessage> defaultEmails) async {
    final db = _db;
    if (db == null) return;
    try {
      final snapshot = await db.collection('emails').limit(1).get();
      if (snapshot.docs.isEmpty) {
        final batch = db.batch();
        for (final email in defaultEmails) {
          final docRef = db.collection('emails').doc(email.id);
          batch.set(docRef, email.toJson());
        }
        await batch.commit();
      }
    } catch (e) {
      debugPrint('Firestore syncSeedEmails notice: $e');
    }
  }
}
