import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../models/email_message.dart';
import '../models/incident.dart';
import '../models/user.dart';

class FirestoreService {
  static final FirestoreService _instance = FirestoreService._internal();
  factory FirestoreService() => _instance;
  FirestoreService._internal();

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
        .map((snapshot) => snapshot.docs
            .map((document) => IncidentReport.fromJson(document.data()))
            .toList());
  }

  Stream<List<IncidentReport>>? streamTechnicianTasks(String technicianId) {
    final db = _db;
    if (db == null) return null;
    return db
        .collection('incidents')
        .where('assignedTechId', isEqualTo: technicianId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((document) => IncidentReport.fromJson(document.data()))
            .toList());
  }

  Future<void> updateIncident(IncidentReport incident, String updatedBy) async {
    final db = _db;
    if (db == null) throw Exception('Database is unavailable. Please try again later.');
    await db.collection('incidents').doc(incident.id).update({
      'status': incident.status.name,
      'partsUsed': incident.partsUsed,
      'updatedBy': updatedBy,
      'updatedAt': FieldValue.serverTimestamp(),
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
